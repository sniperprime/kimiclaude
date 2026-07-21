# kimiclaude installer for Windows (PowerShell).
# Usage:
#   irm https://raw.githubusercontent.com/YOUR_USERNAME/kimiclaude/main/install.ps1 | iex

$ErrorActionPreference = 'Stop'

$Repo = 'https://raw.githubusercontent.com/YOUR_USERNAME/kimiclaude/main'
$Dest = Join-Path $env:LOCALAPPDATA 'Programs\kimiclaude'

New-Item -ItemType Directory -Force -Path $Dest | Out-Null

Write-Host "Installing kimiclaude to $Dest ..."
$LocalSource = Join-Path $PSScriptRoot 'kimiclaude.ps1'
if ($PSScriptRoot -and (Test-Path $LocalSource)) {
  Copy-Item -Path $LocalSource -Destination (Join-Path $Dest 'kimiclaude.ps1') -Force
} else {
  Invoke-WebRequest -UseBasicParsing "$Repo/kimiclaude.ps1" -OutFile (Join-Path $Dest 'kimiclaude.ps1')
}

# A .cmd shim so `kimiclaude` works from cmd.exe and PowerShell alike.
$shim = @'
@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0kimiclaude.ps1" %*
'@
Set-Content -Path (Join-Path $Dest 'kimiclaude.cmd') -Value $shim -Encoding ASCII

# Put the install dir on the user PATH if it isn't already.
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $userPath) { $userPath = '' }
if ($userPath -notlike "*$Dest*") {
  $newPath = if ($userPath) { "$userPath;$Dest" } else { $Dest }
  [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
  $env:Path = "$env:Path;$Dest"
  Write-Host "Added $Dest to your user PATH."
  Write-Host 'Open a NEW terminal for it to take effect.'
}

Write-Host 'Installed. Run: kimiclaude'
