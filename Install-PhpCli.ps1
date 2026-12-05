[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\PhpCli')
)

$ErrorActionPreference = 'Stop'
$PhpVersionBranch = '8.4'
$RedisVersion = '6.3.0'
$PhpDir = Join-Path $InstallDir 'php'
$TempDir = Join-Path ([System.IO.Path]::GetTempPath()) ("php-cli-install-" + [guid]::NewGuid().ToString('N'))

function Get-VerifiedDownload {
    param(
        [Parameter(Mandatory = $true)][string]$Uri,
        [Parameter(Mandatory = $true)][string]$Destination,
        [Parameter(Mandatory = $true)][string]$Sha256
    )

    Invoke-WebRequest -Uri $Uri -OutFile $Destination
    $actualHash = (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash
    if ($actualHash -ne $Sha256) {
        throw "SHA-256 tidak cocok untuk unduhan $Uri."
    }
}

if (-not $IsWindows -and $env:OS -ne 'Windows_NT') {
    throw 'Skrip ini hanya dapat dijalankan di Windows PowerShell atau PowerShell 7 pada Windows.'
}

if ([Environment]::Is64BitOperatingSystem -eq $false) {
    throw 'Paket PHP ini memerlukan Windows 64-bit.'
}

New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

try {
    $releaseIndex = Invoke-RestMethod -Uri 'https://windows.php.net/downloads/releases/releases.json'
    $phpRelease = $releaseIndex.$PhpVersionBranch
    if (-not $phpRelease) {
        throw "Rilis PHP $PhpVersionBranch tidak ditemukan pada indeks resmi."
    }

    $phpArchive = $phpRelease.'nts-vs17-x64'.zip
    if (-not $phpArchive.path -or -not $phpArchive.sha256) {
        throw "Paket PHP $PhpVersionBranch NTS VS17 x64 tidak tersedia."
    }

    $phpZip = Join-Path $TempDir $phpArchive.path
    $phpUrl = "https://windows.php.net/downloads/releases/$($phpArchive.path)"
    Write-Host "Mengunduh PHP $($phpRelease.version) CLI x64 NTS..."
    Get-VerifiedDownload -Uri $phpUrl -Destination $phpZip -Sha256 $phpArchive.sha256

    $redisFileName = "php_redis-$RedisVersion-$PhpVersionBranch-nts-vs17-x64.zip"
    $redisZip = Join-Path $TempDir $redisFileName
    $redisUrl = "https://windows.php.net/downloads/pecl/releases/redis/$RedisVersion/$redisFileName"
    Write-Host "Mengunduh ekstensi PHP Redis $RedisVersion..."
    Invoke-WebRequest -Uri $redisUrl -OutFile $redisZip

    $stagePhp = Join-Path $TempDir 'php'
    $stageRedis = Join-Path $TempDir 'redis'
    Expand-Archive -LiteralPath $phpZip -DestinationPath $stagePhp
    Expand-Archive -LiteralPath $redisZip -DestinationPath $stageRedis

    $redisDll = Get-ChildItem -LiteralPath $stageRedis -Filter 'php_redis.dll' -Recurse |
        Select-Object -First 1
    if (-not $redisDll) {
        throw 'Arsip ekstensi Redis tidak berisi php_redis.dll.'
    }
    Copy-Item -LiteralPath $redisDll.FullName -Destination (Join-Path $stagePhp 'ext\php_redis.dll')

    $phpIni = @'
; PHP CLI configuration managed by Install-PhpCli.ps1
extension_dir="ext"
date.timezone=Asia/Jakarta
memory_limit=512M
max_execution_time=120
post_max_size=64M
upload_max_filesize=64M

extension=bcmath
extension=curl
extension=exif
extension=fileinfo
extension=gd
extension=gettext
extension=intl
extension=mbstring
extension=mysqli
extension=openssl
extension=pdo_mysql
extension=pdo_sqlite
extension=soap
extension=sockets
extension=sodium
extension=sqlite3
extension=zip
extension=redis

zend_extension=opcache
opcache.enable_cli=1
'@
    Set-Content -LiteralPath (Join-Path $stagePhp 'php.ini') -Value $phpIni -Encoding ASCII

    if (-not (Test-Path -LiteralPath $InstallDir)) {
        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
    }
    if (-not (Test-Path -LiteralPath $PhpDir)) {
        New-Item -ItemType Directory -Path $PhpDir -Force | Out-Null
    }
    Copy-Item -Path (Join-Path $stagePhp '*') -Destination $PhpDir -Recurse -Force

    $composerInstaller = Join-Path $TempDir 'composer-setup.php'
    $composerSignature = (Invoke-RestMethod -Uri 'https://composer.github.io/installer.sig').Trim()
    Invoke-WebRequest -Uri 'https://getcomposer.org/installer' -OutFile $composerInstaller
    $actualComposerSignature = (Get-FileHash -LiteralPath $composerInstaller -Algorithm SHA384).Hash.ToLowerInvariant()
    if ($actualComposerSignature -ne $composerSignature.ToLowerInvariant()) {
        throw 'SHA-384 installer Composer tidak cocok; instalasi Composer dibatalkan.'
    }

    Write-Host 'Memasang Composer...'
    & (Join-Path $PhpDir 'php.exe') $composerInstaller "--install-dir=$InstallDir" '--filename=composer.phar'
    if ($LASTEXITCODE -ne 0) {
        throw "Pemasang Composer gagal dengan kode keluar $LASTEXITCODE."
    }

    $composerBatch = @'
@echo off
"%~dp0php\php.exe" "%~dp0composer.phar" %*
'@
    Set-Content -LiteralPath (Join-Path $InstallDir 'composer.bat') -Value $composerBatch -Encoding ASCII

    & (Join-Path $PhpDir 'php.exe') -v
    & (Join-Path $PhpDir 'php.exe') -m
    if ($LASTEXITCODE -ne 0) {
        throw 'Pemeriksaan PHP gagal setelah instalasi.'
    }

    & (Join-Path $PhpDir 'php.exe') -r 'if (!extension_loaded("redis")) { fwrite(STDERR, "Ekstensi Redis tidak aktif.\n"); exit(1); }'
    if ($LASTEXITCODE -ne 0) {
        throw 'Ekstensi Redis gagal dimuat.'
    }

    & (Join-Path $InstallDir 'composer.bat') --version
    if ($LASTEXITCODE -ne 0) {
        throw 'Pemeriksaan Composer gagal setelah instalasi.'
    }

    & (Join-Path $PSScriptRoot 'setup-path.ps1') -InstallDir $InstallDir
    Write-Host ''
    Write-Host 'Instalasi selesai. Buka terminal PowerShell baru, lalu jalankan:'
    Write-Host '  php -v'
    Write-Host '  php -m'
    Write-Host '  composer --version'
}
finally {
    if (Test-Path -LiteralPath $TempDir) {
        Remove-Item -LiteralPath $TempDir -Recurse -Force
    }
}
