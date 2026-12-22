# Chrome Any-Codec Player - uninstaller for Windows 10/11
# Usage (PowerShell):  irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 | iex
#    or:  player uninstall
# Removes ONLY the player's own install folder, Desktop shortcut, the
# 'player' shim and the USER PATH entry the installer added.
# Your videos are never touched. No admin rights needed.
$ErrorActionPreference = 'Continue'

$base = Join-Path $env:LOCALAPPDATA 'AnyCodecPlayer'
$binDir = Join-Path $base 'bin'
$desktop = [Environment]::GetFolderPath('Desktop')
$lnk = $null
if ($desktop) { $lnk = Join-Path $desktop 'Any-Codec Player.lnk' }

Write-Host ''
Write-Host '  Chrome Any-Codec Player uninstall (Windows)' -ForegroundColor Cyan
Write-Host ''
Write-Host '  These will be deleted:'
if (Test-Path -LiteralPath $base) { Write-Host ('    - ' + $base + '  (app + downloaded FFmpeg + player command)') }
if ($lnk -and (Test-Path -LiteralPath $lnk)) { Write-Host ('    - ' + $lnk + '  (Desktop shortcut)') }
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$pathParts = @()
if ($userPath) { $pathParts = @($userPath -split ';' | Where-Object { $_ -ne '' }) }
$hasPathEntry = $false
foreach ($p in $pathParts) { if ($p.TrimEnd('\') -ieq $binDir.TrimEnd('\')) { $hasPathEntry = $true } }
if ($hasPathEntry) { Write-Host ('    - USER PATH entry: ' + $binDir) }
Write-Host '  Your videos and other files will NOT be touched.'
Write-Host ''

# Is the player server running right now?
try {
    $tcp = New-Object System.Net.Sockets.TcpClient
    $iar = $tcp.BeginConnect('127.0.0.1', 8765, $null, $null)
    if ($iar.AsyncWaitHandle.WaitOne(700) -and $tcp.Connected) {
        Write-Host '  !!  Player seems to be RUNNING (port 8765). Close its black window first.' -ForegroundColor Yellow
        Write-Host ''
    }
    $tcp.Close()
} catch { }

if (-not (Test-Path -LiteralPath $base) -and -not ($lnk -and (Test-Path -LiteralPath $lnk))) {
    Write-Host '  Nothing to uninstall - player is not installed here.'
    return
}

$ans = Read-Host '  Delete the above? [y/N]'
if ($ans -notmatch '^(y|yes)$') {
    Write-Host '  Cancelled - nothing deleted.'
    return
}

if ($lnk -and (Test-Path -LiteralPath $lnk)) {
    Remove-Item -LiteralPath $lnk -Force -ErrorAction SilentlyContinue
    Write-Host '  OK  Desktop shortcut removed'
}
if ($hasPathEntry) {
    $kept = @($pathParts | Where-Object { $_.TrimEnd('\') -ine $binDir.TrimEnd('\') })
    [Environment]::SetEnvironmentVariable('Path', ($kept -join ';'), 'User')
    Write-Host '  OK  USER PATH entry removed'
}
if (Test-Path -LiteralPath $base) {
    # Safety: only ever delete our own known install dir.
    $expected = Join-Path $env:LOCALAPPDATA 'AnyCodecPlayer'
    if ($base -ieq $expected) {
        Remove-Item -LiteralPath $base -Recurse -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $base) {
            # Files may be locked by a running player: delete after a short delay.
            Start-Process -FilePath 'cmd.exe' -ArgumentList ('/c timeout /t 3 /nobreak >nul & rmdir /s /q "' + $base + '"') -WindowStyle Hidden
            Write-Host '  OK  App folder will be deleted in a few seconds (close the player window if open)'
        } else {
            Write-Host '  OK  App folder deleted'
        }
    }
}
Write-Host '  OK  Uninstalled. Open a new PowerShell window - the player command is gone.'
