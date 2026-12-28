param(
    [string]$PgBin = 'C:\Program Files\PostgreSQL\18\bin',
    [string]$Server = '127.0.0.1',
    [int]$Port = 5432
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$secretDir = Join-Path $root '.local'
$secretFile = Join-Path $secretDir 'directory-password'
$previous = $env:ADLI_DIRECTORY_PASSWORD
try {
    $null = New-Item -ItemType Directory -Force $secretDir
    if (Test-Path -LiteralPath $secretFile) {
        $env:ADLI_DIRECTORY_PASSWORD = [IO.File]::ReadAllText($secretFile).Trim()
    } elseif (!$previous) {
        $env:ADLI_DIRECTORY_PASSWORD = [Guid]::NewGuid().ToString('N') + [Guid]::NewGuid().ToString('N')
    }
    $psql = Join-Path $PgBin 'psql.exe'
    & $psql -X -h $Server -p $Port -U postgres -d adli_delil -f (Join-Path $root 'sql/04_giris.sql')
    if ($LASTEXITCODE) { throw 'PostgreSQL kurulumu tamamlanamadi.' }
    $oldPgPassword = $env:PGPASSWORD
    try {
        $env:PGPASSWORD = $env:ADLI_DIRECTORY_PASSWORD
        & $psql -X -w -h $Server -p $Port -U adli_giris -d adli_delil -c "SELECT count(*) FROM adli.personel_hesabi('')"
        if ($LASTEXITCODE) { throw 'Mevcut kurulumdaki ADLI_DIRECTORY_PASSWORD degeri gerekiyor.' }
    } finally { $env:PGPASSWORD = $oldPgPassword }
    [IO.File]::WriteAllText($secretFile,$env:ADLI_DIRECTORY_PASSWORD)
} finally { $env:ADLI_DIRECTORY_PASSWORD = $previous }
