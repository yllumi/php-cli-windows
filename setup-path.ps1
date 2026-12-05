[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\PhpCli')
)

$ErrorActionPreference = 'Stop'
$PhpDir = Join-Path $InstallDir 'php'

if (-not (Test-Path -LiteralPath (Join-Path $PhpDir 'php.exe'))) {
    throw "php.exe tidak ditemukan di '$PhpDir'. Jalankan Install-PhpCli.ps1 terlebih dahulu."
}
if (-not (Test-Path -LiteralPath (Join-Path $InstallDir 'composer.bat'))) {
    throw "composer.bat tidak ditemukan di '$InstallDir'. Jalankan Install-PhpCli.ps1 terlebih dahulu."
}

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$pathEntries = @()
if ($userPath) {
    $pathEntries = @($userPath -split ';' | Where-Object { $_ -and $_.Trim() })
}

foreach ($directory in @($PhpDir, $InstallDir)) {
    $alreadyPresent = $false
    foreach ($entry in $pathEntries) {
        if ([string]::Equals($entry.TrimEnd('\'), $directory.TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) {
            $alreadyPresent = $true
            break
        }
    }
    if (-not $alreadyPresent) {
        $pathEntries += $directory
    }
}

[Environment]::SetEnvironmentVariable('Path', ($pathEntries -join ';'), 'User')
Write-Host 'PATH pengguna Windows telah diperbarui:'
Write-Host "  $PhpDir"
Write-Host "  $InstallDir"
Write-Host 'Perubahan berlaku untuk terminal PowerShell yang baru dibuka.'
