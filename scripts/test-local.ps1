param(
    [string]$PgBin = 'C:\Program Files\PostgreSQL\18\bin',
    [string]$Maven = 'mvn',
    [int]$Port = 54681
)
$ErrorActionPreference='Stop'
function Run([string]$exe, [string[]]$arguments) {
    & $exe @arguments
    if ($LASTEXITCODE -ne 0) { throw "$exe başarısız ($LASTEXITCODE)" }
}
$root=(Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$dir=Join-Path ([IO.Path]::GetTempPath()) ('adli-test-'+[Guid]::NewGuid().ToString('N'))
$null=New-Item -ItemType Directory -Path $dir
$started=$false
$saved=@{}
foreach ($key in 'PGPASSWORD','PGCLIENTENCODING','ADLI_DB_URL','ADLI_TEST_PASSWORD','ADLI_DIRECTORY_PASSWORD') { $saved[$key]=[Environment]::GetEnvironmentVariable($key) }
Push-Location $root
try {
    $env:PGPASSWORD=[guid]::NewGuid().ToString('N')
    $secretFile=Join-Path $dir 'initial-password'
    [IO.File]::WriteAllText($secretFile,$env:PGPASSWORD)
    Run "$PgBin\initdb.exe" @('-D',"$dir\data",'-U','postgres',"--pwfile=$secretFile",'-A','scram-sha-256','-E','UTF8','--locale=C')
    Remove-Item -LiteralPath $secretFile
    Run "$PgBin\pg_ctl.exe" @('-D',"$dir\data",'-l',"$dir\server.log",'-o',"-h 127.0.0.1 -p $Port",'-w','start')
    $started=$true
    $env:PGCLIENTENCODING='UTF8'
    $argsPg=@('-X','-v','ON_ERROR_STOP=1','-h','127.0.0.1','-p',"$Port",'-U','postgres')
    Run "$PgBin\psql.exe" ($argsPg+@('-d','postgres','-f','sql/00_database.sql'))
    $env:ADLI_DIRECTORY_PASSWORD=[guid]::NewGuid().ToString('N')
    foreach($file in '01_schema','02_api','03_demo','04_giris','test'){
        Run "$PgBin\psql.exe" ($argsPg+@('-d','adli_delil','-f',"sql/$file.sql"))
    }
    $env:ADLI_TEST_PASSWORD=[guid]::NewGuid().ToString('N')
    foreach($account in 'yonetici','ayse','emre'){
        "ALTER ROLE adli_u_$account PASSWORD '$env:ADLI_TEST_PASSWORD';" | & "$PgBin\psql.exe" @argsPg -d adli_delil
        if($LASTEXITCODE){throw 'Test hesabı hazırlanamadı.'}
    }
    $env:ADLI_DB_URL="jdbc:postgresql://127.0.0.1:$Port/adli_delil"
    Run $Maven @('-B','test')
} finally {
    if($started){ Run "$PgBin\pg_ctl.exe" @('-D',"$dir\data",'-m','fast','-w','stop') }
    foreach($key in $saved.Keys){[Environment]::SetEnvironmentVariable($key,$saved[$key])}
    Pop-Location
    $resolved=(Resolve-Path -LiteralPath $dir).Path
    if(([IO.Path]::GetDirectoryName($resolved) -eq [IO.Path]::GetTempPath().TrimEnd('\')) -and ([IO.Path]::GetFileName($resolved) -match '^adli-test-[a-f0-9]{32}$')){
        Remove-Item -LiteralPath $resolved -Recurse -Force
    }
}
