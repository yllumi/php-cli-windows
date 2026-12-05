[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Name,

    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\PhpCli')
)

$ErrorActionPreference = 'Stop'
$PhpDir = Join-Path $InstallDir 'php'
$PhpExe = Join-Path $PhpDir 'php.exe'
$PhpIniPath = Join-Path $PhpDir 'php.ini'

$extensionName = $Name.Trim() -replace '\.dll$', '' -replace '^php_', ''
$extensionName = $extensionName.ToLowerInvariant()
if ($extensionName -notmatch '^[a-z0-9_]+$') {
    throw "Nama ekstensi tidak valid: '$Name'. Gunakan nama seperti curl atau php_curl.dll."
}

$extensionDll = Join-Path (Join-Path $PhpDir 'ext') "php_$extensionName.dll"
if (-not (Test-Path -LiteralPath $PhpExe)) {
    throw "php.exe tidak ditemukan di '$PhpDir'. Jalankan Install-PhpCli.ps1 terlebih dahulu."
}
if (-not (Test-Path -LiteralPath $PhpIniPath)) {
    throw "php.ini tidak ditemukan di '$PhpIniPath'."
}
if (-not (Test-Path -LiteralPath $extensionDll)) {
    throw "DLL ekstensi '$extensionDll' tidak tersedia. Sediakan build Windows x64 NTS VS17 yang cocok dengan PHP ini, lalu jalankan perintah lagi."
}

$directiveType = if ($extensionName -eq 'opcache') { 'zend_extension' } else { 'extension' }
$directive = "$directiveType=$extensionName"
$originalIni = Get-Content -LiteralPath $PhpIniPath -Raw
$isConfigured = $false
foreach ($line in ($originalIni -split '\r?\n')) {
    if ($line -match '^\s*(?!;)\s*(?:zend_)?extension\s*=\s*"?([^";]+)"?') {
        $configuredName = [System.IO.Path]::GetFileNameWithoutExtension($Matches[1].Trim())
        $configuredName = $configuredName -replace '^php_', ''
        if ($configuredName -ieq $extensionName) {
            $isConfigured = $true
            break
        }
    }
}

if (-not $isConfigured) {
    try {
        Add-Content -LiteralPath $PhpIniPath -Value "`r`n$directive" -Encoding ASCII
        Write-Host "Menambahkan '$directive' ke php.ini."
    }
    catch {
        throw "Gagal memperbarui '$PhpIniPath': $($_.Exception.Message)"
    }
}
else {
    Write-Host "Ekstensi '$extensionName' sudah tercantum di php.ini."
}

$checkName = if ($extensionName -eq 'opcache') { 'Zend OPcache' } else { $extensionName }
$checkCode = 'if (!extension_loaded("' + $checkName + '")) { exit(1); }'
& $PhpExe -r $checkCode
if ($LASTEXITCODE -ne 0) {
    if (-not $isConfigured) {
        Set-Content -LiteralPath $PhpIniPath -Value $originalIni -Encoding ASCII
    }
    throw "PHP tidak berhasil memuat ekstensi '$extensionName'. Periksa kecocokan DLL dan dependensinya."
}

Write-Host "Ekstensi '$extensionName' aktif. Verifikasi dengan: php --ri $extensionName"
