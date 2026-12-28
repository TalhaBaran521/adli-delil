param([switch]$Prepare)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$base = Join-Path $env:LOCALAPPDATA 'AdliDelilData'
$state = Join-Path $base 'veriler'
$pg = Join-Path $root 'pgsql\bin'
$env:PGCLIENTENCODING = 'UTF8'
$env:PGHOST = '127.0.0.1'
$env:PGUSER = 'postgres'
function Invoke-DatabaseTool([string]$name, [string[]]$toolArgs) {
    & (Join-Path $pg "$name.exe") @toolArgs
    if ($LASTEXITCODE -ne 0) { throw "$name çalıştırılamadı (kod $LASTEXITCODE). Veri klasörü: $base" }
}
function Start-LocalDatabase([string]$folder) {
    $listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
    $listener.Start()
    try { $env:PGPORT = $listener.LocalEndpoint.Port.ToString() } finally { $listener.Stop() }
    Invoke-DatabaseTool pg_ctl @('-D', "$folder\db", '-l', "$folder\postgres.log", '-o', "-h 127.0.0.1 -p $env:PGPORT", '-w', 'start')
}
function Stop-LocalDatabase([string]$folder) {
    Invoke-DatabaseTool pg_ctl @('-D', "$folder\db", '-m', 'fast', '-w', 'stop')
}
New-Item -ItemType Directory -Force $base | Out-Null
try { $lock = [IO.File]::Open("$base\app.lock",'OpenOrCreate','ReadWrite','None') }
catch { throw 'Uygulama zaten açık olabilir. Önce açık pencereyi kapatın.' }
try {
    if (!(Test-Path $state)) {
        $stage = Join-Path $base ('kurulum-' + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory $stage | Out-Null
        $env:PGPASSWORD = [guid]::NewGuid().ToString('N')
        $pwfile = Join-Path $stage 'init-password'
        [IO.File]::WriteAllText($pwfile,$env:PGPASSWORD)
        try {
            Invoke-DatabaseTool initdb @('-D', "$stage\db", '-U', 'postgres', '--locale=C','-E','UTF8','-A','scram-sha-256',"--pwfile=$pwfile")
        } finally { Remove-Item -LiteralPath $pwfile }
        Start-LocalDatabase $stage
        try {
            $env:ADLI_DIRECTORY_PASSWORD = [guid]::NewGuid().ToString('N')
            [IO.File]::WriteAllText("$stage\directory-password",$env:ADLI_DIRECTORY_PASSWORD)
            Invoke-DatabaseTool psql @('-X','-w','-d','postgres','-f',"$root\sql\00_database.sql")
            foreach ($file in '01_schema','02_api','03_demo','04_giris','personeller') {
                Invoke-DatabaseTool psql @('-X','-w','-d','adli_delil','-f',"$root\sql\$file.sql")
            }
        } finally { Stop-LocalDatabase $stage }
        [IO.Directory]::Move($stage,$state)
    }
    if (!$Prepare) {
        & "$pg\pg_ctl.exe" -D "$state\db" status | Out-Null
        if ($LASTEXITCODE -eq 0) { $env:PGPORT = (Get-Content "$state\db\postmaster.pid")[3] }
        else { Start-LocalDatabase $state }
        try {
            Remove-Item Env:PGPASSWORD -ErrorAction SilentlyContinue
            $env:ADLI_DIRECTORY_PASSWORD = [IO.File]::ReadAllText("$state\directory-password")
            $env:ADLI_DB_URL = "jdbc:postgresql://127.0.0.1:$env:PGPORT/adli_delil"
            & "$root\runtime\bin\java.exe" --module-path "$root\fx" --add-modules javafx.controls -cp "$root\app\*" tr.edu.gazi.adli.Main
            if ($LASTEXITCODE -ne 0) { throw 'Java uygulaması başlatılamadı.' }
        } finally { Stop-LocalDatabase $state }
    }
} finally { $lock.Dispose() }
