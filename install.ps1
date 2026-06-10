# cortix installer for Windows (PowerShell).
#
#   irm https://raw.githubusercontent.com/JunaCodeBase/cortix/main/install.ps1 | iex
#
# Environment overrides:
#   $env:VERSION             install a specific tag (default: latest release)
#   $env:CORTIX_INSTALL_DIR  install location (default: %LOCALAPPDATA%\cortix\bin)
$ErrorActionPreference = 'Stop'

$repo = 'JunaCodeBase/cortix'
$binary = 'cortix'

# Detect architecture.
$arch = 'amd64'
if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { $arch = 'arm64' }

# Resolve version (latest release tag if not pinned).
$version = $env:VERSION
if (-not $version) {
    $version = (Invoke-RestMethod "https://api.github.com/repos/$repo/releases/latest").tag_name
}
if (-not $version) { throw "could not determine latest version — has a release been published?" }

$archive = "${binary}_windows_${arch}.zip"
$url = "https://github.com/$repo/releases/download/$version/$archive"

$installDir = $env:CORTIX_INSTALL_DIR
if (-not $installDir) { $installDir = Join-Path $env:LOCALAPPDATA 'cortix\bin' }
New-Item -ItemType Directory -Force -Path $installDir | Out-Null

Write-Host "Installing cortix $version (windows/$arch)..."

$zip = Join-Path ([System.IO.Path]::GetTempPath()) "$archive"
Invoke-WebRequest -Uri $url -OutFile $zip
Expand-Archive -Path $zip -DestinationPath $installDir -Force
Remove-Item $zip -Force -ErrorAction SilentlyContinue

# Add install dir to the user PATH if missing.
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($userPath -notlike "*$installDir*") {
    [Environment]::SetEnvironmentVariable('Path', "$userPath;$installDir", 'User')
    Write-Host "Added $installDir to your PATH — restart your terminal for it to take effect."
}

Write-Host "Installed to $installDir\$binary.exe"
& "$installDir\$binary.exe" version
