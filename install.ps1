# Chrome Any-Codec Player - one-line installer
# Usage (PowerShell):  irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 | iex
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$base = Join-Path $env:LOCALAPPDATA 'AnyCodecPlayer'
$app  = Join-Path $base 'app'
$zip  = Join-Path $base 'player.zip'
$tmp  = Join-Path $base 'extract'
$url  = 'https://github.com/ashraf-dev71/chrome-any-codec-player/archive/refs/heads/main.zip'

Write-Host ''
Write-Host '  Chrome Any-Codec Player installing...' -ForegroundColor Cyan
New-Item -ItemType Directory -Force -Path $base | Out-Null

Write-Host '  Downloading from GitHub...'
Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing

if (Test-Path $tmp) { Remove-Item $tmp -Recurse -Force }
Expand-Archive -Path $zip -DestinationPath $tmp -Force
$src = Get-ChildItem $tmp -Directory | Select-Object -First 1
if (-not $src) { throw 'Downloaded zip looks empty.' }

# Keep an existing FFmpeg download so reinstalling never re-downloads it.
$keepFfmpeg = $null
$oldFfmpeg = Join-Path $app 'ffmpeg'
if (Test-Path $oldFfmpeg) {
    $keepFfmpeg = Join-Path $base 'ffmpeg-keep'
    if (Test-Path $keepFfmpeg) { Remove-Item $keepFfmpeg -Recurse -Force }
    Move-Item $oldFfmpeg $keepFfmpeg
}
if (Test-Path $app) { Remove-Item $app -Recurse -Force }
Move-Item $src.FullName $app
if ($keepFfmpeg) { Move-Item $keepFfmpeg (Join-Path $app 'ffmpeg') }
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item $zip -Force -ErrorAction SilentlyContinue

Write-Host '  Installed. Starting player...' -ForegroundColor Green
Write-Host '  Next time: just type  player  in a new PowerShell window.'
& (Join-Path $app 'Start.bat')
