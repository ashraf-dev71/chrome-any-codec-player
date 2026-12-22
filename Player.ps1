<#
  Chrome Any-Codec Player - Windows 10/11, built-in PowerShell 5.1
  No Python, no Node, nothing to install.
  Fully offline after first run: binds 127.0.0.1 only, no telemetry,
  no update checks, player.html has zero external requests.
  The ONLY internet use is the first-run portable FFmpeg download.
#>
param(
    [string]$File = '',
    [int]$Port = 8765,
    [string]$Token = '',
    [switch]$NoBrowser
)

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot
if (-not $Root) { $Root = (Get-Location).Path }
$IsWin = ($env:OS -eq 'Windows_NT')
$Version = '1.2.0'

function Write-Step($msg) { Write-Host ('  ' + $msg) -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host ('  OK  ' + $msg) -ForegroundColor Green }
function Write-Warn2($msg){ Write-Host ('  !!  ' + $msg) -ForegroundColor Yellow }

Write-Host ''
Write-Host '  ============================================' -ForegroundColor DarkYellow
Write-Host '   Chrome Any-Codec Player v1.2.0' -ForegroundColor White
Write-Host '   Any codec video -> Chrome, custom player' -ForegroundColor Gray
Write-Host '  ============================================' -ForegroundColor DarkYellow
Write-Host ''

# ---------- 'player uninstall' ----------
if ($File -eq 'uninstall') {
    $un = Join-Path $Root 'uninstall.ps1'
    if (Test-Path -LiteralPath $un) {
        & $un
    } else {
        Write-Warn2 'uninstall.ps1 missing. Use the one-line uninstaller from the README.'
    }
    exit 0
}

# ---------- Find FFmpeg (portable folder first, then PATH) ----------
function Find-Tool($name) {
    $exe = $name
    if ($IsWin) { $exe = $name + '.exe' }
    $local = Join-Path $Root 'ffmpeg'
    if (Test-Path $local) {
        $hit = Get-ChildItem -Path $local -Recurse -Filter $exe -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($hit) { return $hit.FullName }
    }
    $cmd = Get-Command $name -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    return $null
}

$Ffmpeg  = Find-Tool 'ffmpeg'
$Ffprobe = Find-Tool 'ffprobe'
# ffprobe is optional (probe falls back to parsing `ffmpeg -i`), so the
# Windows install keeps ONLY ffmpeg.exe - half the disk size.
if ($env:ANYCODEC_NO_FFPROBE -eq '1') { $Ffprobe = $null }

if ((-not $Ffmpeg) -and $IsWin) {
    # Smallest full-codec download: essentials .7z is ~37 MB (the .zip is ~119 MB).
    # Windows 10/11 ships tar.exe (bsdtar) which extracts .7z; zip is the fallback.
    # After extract we keep ONLY ffmpeg.exe (no ffplay/ffprobe/docs).
    Write-Step 'FFmpeg not found. First run only: downloading portable FFmpeg (~37 MB)...'
    Write-Step 'Internet needed this one time. After this, fully offline.'
    $ffDir = Join-Path $Root 'ffmpeg'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        $oldProgress = $ProgressPreference
        $ProgressPreference = 'SilentlyContinue'
        $done = $false
        $tar = Join-Path $env:SystemRoot 'System32\tar.exe'
        if (Test-Path -LiteralPath $tar) {
            try {
                $arc = Join-Path $Root 'ffmpeg-download.7z'
                Invoke-WebRequest -Uri 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.7z' -OutFile $arc -UseBasicParsing
                Write-Step 'Download done. Extracting ffmpeg only...'
                if (-not (Test-Path -LiteralPath $ffDir)) { New-Item -ItemType Directory -Path $ffDir -Force | Out-Null }
                & $tar -xf $arc -C $ffDir --strip-components 2 '*/bin/ffmpeg.exe' 2>$null
                Remove-Item $arc -Force -ErrorAction SilentlyContinue
                if (Test-Path -LiteralPath (Join-Path $ffDir 'ffmpeg.exe')) { $done = $true }
            } catch { $done = $false }
        }
        if (-not $done) {
            Write-Step 'Trying zip fallback (bigger download)...'
            $zip = Join-Path $Root 'ffmpeg-download.zip'
            Invoke-WebRequest -Uri 'https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip' -OutFile $zip -UseBasicParsing
            Expand-Archive -Path $zip -DestinationPath $ffDir -Force
            Remove-Item $zip -Force -ErrorAction SilentlyContinue
            # prune everything except ffmpeg.exe
            Get-ChildItem -Path $ffDir -Recurse -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -ne 'ffmpeg.exe' } |
                Remove-Item -Force -ErrorAction SilentlyContinue
            Get-ChildItem -Path $ffDir -Recurse -Directory -ErrorAction SilentlyContinue |
                Sort-Object { $_.FullName.Length } -Descending |
                Where-Object { @(Get-ChildItem -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue).Count -eq 0 } |
                Remove-Item -Force -ErrorAction SilentlyContinue
        }
        $ProgressPreference = $oldProgress
        $Ffmpeg  = Find-Tool 'ffmpeg'
        $Ffprobe = Find-Tool 'ffprobe'
    } catch {
        Write-Warn2 ('FFmpeg download failed: ' + $_.Exception.Message)
    }
}
# Prune leftovers from older installs (ffplay/ffprobe/docs never used;
# dropping ffprobe.exe alone saves ~110 MB, probing uses ffmpeg itself).
if ($IsWin) {
    try {
        $ffDir2 = Join-Path $Root 'ffmpeg'
        if (Test-Path -LiteralPath $ffDir2) {
            Get-ChildItem -Path $ffDir2 -Recurse -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -in @('ffplay.exe','ffprobe.exe') } |
                Remove-Item -Force -ErrorAction SilentlyContinue
        }
    } catch { }
}

if ($Ffmpeg) {
    Write-Ok 'FFmpeg ready (any codec supported)'
} else {
    Write-Warn2 'FFmpeg NOT available: only Chrome-safe files (H.264 MP4 / VP9 WebM) will play.'
    Write-Warn2 'Connect internet once and run Start.bat again - FFmpeg downloads itself.'
    $Ffmpeg = $null; $Ffprobe = $null
}

# ---------- Encoder: try AMD hardware (h264_amf), else libx264 ----------
$Encoder = 'libx264'
if ($Ffmpeg) {
    try {
        $encList = & $Ffmpeg -hide_banner -encoders 2>$null | Out-String
        if ($encList -match 'h264_amf') {
            & $Ffmpeg -hide_banner -loglevel error -f lavfi -i 'testsrc=duration=0.1:size=128x72:rate=1' -frames:v 1 -c:v h264_amf -f null - 2>$null
            if ($LASTEXITCODE -eq 0) { $Encoder = 'h264_amf' }
        }
    } catch { }
    if ($Encoder -eq 'h264_amf') { Write-Ok 'AMD hardware encoder (h264_amf) - light on CPU' }
    else { Write-Ok 'Software encoder libx264 ultrafast (720p cap for old PC)' }
}

# ---------- logo.ico self-create (so text-only copies still get the icon) ----------
try {
    $icoPath = Join-Path $Root 'logo.ico'
    if (-not (Test-Path -LiteralPath $icoPath)) {
        $icoB64 = @'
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
'@
        [System.IO.File]::WriteAllBytes($icoPath, [Convert]::FromBase64String(($icoB64 -replace '\s','')))
    }
} catch { }

# ---------- 'player' command shim + USER PATH (Windows, no admin) ----------
function Get-UpdatedPath($current, $binDir) {
    if (-not $current) { return $binDir }
    $parts = @($current -split ';' | Where-Object { $_ -ne '' })
    foreach ($p in $parts) {
        if ($p.TrimEnd('\') -ieq $binDir.TrimEnd('\')) { return $current }
    }
    return ($current.TrimEnd(';') + ';' + $binDir)
}
if ($IsWin) {
    try {
        $binDir = Join-Path $env:LOCALAPPDATA 'AnyCodecPlayer\bin'
        if (-not (Test-Path -LiteralPath $binDir)) {
            New-Item -ItemType Directory -Path $binDir -Force | Out-Null
        }
        $shim = Join-Path $binDir 'player.cmd'
        $shimContent = "@echo off`r`ncall `"" + (Join-Path $Root 'Start.bat') + "`" %*`r`n"
        $existing = ''
        if (Test-Path -LiteralPath $shim) { $existing = Get-Content -LiteralPath $shim -Raw -ErrorAction SilentlyContinue }
        if ($existing -ne $shimContent) {
            Set-Content -LiteralPath $shim -Value $shimContent -Encoding ASCII -NoNewline
        }
        $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
        $newPath = Get-UpdatedPath $userPath $binDir
        if ($newPath -ne $userPath) {
            [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
            Write-Ok 'Command installed: open a NEW PowerShell window and just type: player'
            Write-Step '(This window will not know it yet - new window needed, one time only.)'
        } else {
            Write-Ok 'Command ready: type "player" in PowerShell (or click the desktop shortcut)'
        }
        if ($env:Path -notlike ('*' + $binDir + '*')) { $env:Path = $env:Path + ';' + $binDir }
    } catch {
        Write-Warn2 'player command could not be installed (Start.bat / desktop shortcut still work).'
    }
}

# ---------- Desktop shortcut (Windows, first run; failure never breaks startup) ----------
if ($IsWin) {
    try {
        $desktop = [Environment]::GetFolderPath('Desktop')
        $lnkPath = Join-Path $desktop 'Any-Codec Player.lnk'
        if ($desktop -and -not (Test-Path -LiteralPath $lnkPath)) {
            $shell = New-Object -ComObject WScript.Shell
            $lnk = $shell.CreateShortcut($lnkPath)
            $lnk.TargetPath = Join-Path $Root 'Start.bat'
            $lnk.WorkingDirectory = $Root
            $ico = Join-Path $Root 'logo.ico'
            if (Test-Path -LiteralPath $ico) { $lnk.IconLocation = $ico }
            $lnk.Description = 'Chrome Any-Codec Player - any codec video in Chrome'
            $lnk.Save()
            Write-Ok 'Desktop shortcut created: Any-Codec Player (next time just click it)'
        }
    } catch {
        Write-Warn2 'Desktop shortcut could not be created (player still works via Start.bat).'
    }
}

# ---------- Token + port ----------
if (-not $Token) { $Token = [guid]::NewGuid().ToString('N').Substring(0, 24) }

$listener = $null
$boundPort = $null
for ($p = $Port; $p -lt ($Port + 25); $p++) {
    try {
        $l = New-Object System.Net.HttpListener
        $l.Prefixes.Add('http://127.0.0.1:' + $p + '/')
        $l.Start()
        $listener = $l; $boundPort = $p; break
    } catch { }
}
if (-not $listener) {
    Write-Warn2 'Could not start local server (ports busy). Close other copies and retry.'
    Read-Host 'Press Enter to exit'
    exit 1
}

$openFile = ''
if ($File -and (Test-Path -LiteralPath $File)) {
    $openFile = (Resolve-Path -LiteralPath $File).Path
}

$config = [hashtable]::Synchronized(@{
    Token       = $Token
    Root        = $Root
    Port        = $boundPort
    Version     = $Version
    Ffmpeg      = $Ffmpeg
    Ffprobe     = $Ffprobe
    Encoder     = $Encoder
    OpenFile    = $openFile
    IsWin       = $IsWin
    ProbeCache  = [hashtable]::Synchronized(@{})
    ProbeOrder  = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    SubCache    = [hashtable]::Synchronized(@{})
    SubOrder    = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    PrewarmBusy = $false
    PrewarmPs   = $null
    PrewarmRs   = $null
    Iss         = $null
    CurrentProc = $null
    Lock        = New-Object object
})

$url = 'http://127.0.0.1:' + $boundPort + '/?token=' + $Token
Write-Ok ('Server running (this PC only): ' + $url)
Write-Step 'Keep this window open while watching. Close it / Ctrl+C to stop.'
Write-Host ''

# ---------- Open Chrome ----------
if (-not $NoBrowser) {
    $opened = $false
    if ($IsWin) {
        $chromePaths = @(
            (Join-Path $env:ProgramFiles 'Google\Chrome\Application\chrome.exe'),
            (Join-Path ${env:ProgramFiles(x86)} 'Google\Chrome\Application\chrome.exe'),
            (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
        )
        foreach ($cp in $chromePaths) {
            if ($cp -and (Test-Path $cp)) {
                try {
                    Start-Process -FilePath $cp -ArgumentList ('--app=' + $url)
                    $opened = $true; break
                } catch { }
            }
        }
        if (-not $opened) {
            try { Start-Process $url; $opened = $true } catch { }
        }
    } else {
        $chromeCmd = Get-Command 'google-chrome' -ErrorAction SilentlyContinue
        if (-not $chromeCmd) { $chromeCmd = Get-Command 'chromium' -ErrorAction SilentlyContinue }
        if ($chromeCmd) {
            try { Start-Process -FilePath $chromeCmd.Source -ArgumentList ('--app=' + $url); $opened = $true } catch { }
        }
    }
    if ($opened) { Write-Ok 'Chrome opened' }
    else { Write-Warn2 ('Open this in Chrome yourself: ' + $url) }
}

# ---------- Request handler (runs in runspace pool, PS 5.1 safe) ----------
# Handler functions are loaded ONCE into the runspace pool's initial
# session state (see pool creation below); each request then runs a
# one-line script instead of re-parsing ~600 lines per request, which
# was a large slice of click latency on low-end PCs.
$HandlerCode = @'
function Invoke-AcpRequest($ctx, $cfg) {
$VideoExts = @('.mp4','.m4v','.mkv','.avi','.mov','.webm','.ts','.m2ts','.wmv','.flv','.3gp','.mpg','.mpeg','.ogv','.vob','.rmvb','.divx','.f4v','.mp3','.m4a','.aac','.flac','.ogg','.oga','.opus','.wav','.wma','.mka')

function Send-Bytes($res, $bytes, $contentType, $status) {
    try {
        $res.StatusCode = $status
        $res.ContentType = $contentType
        $res.ContentLength64 = $bytes.Length
        $res.OutputStream.Write($bytes, 0, $bytes.Length)
    } catch { }
    try { $res.Close() } catch { }
}
function Send-Json($res, $obj, $status) {
    $json = $obj | ConvertTo-Json -Depth 8 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    Send-Bytes $res $bytes 'application/json; charset=utf-8' $status
}
function Quote-Arg($s) {
    if ($null -eq $s) { return '""' }
    return '"' + ($s -replace '"', '\"') + '"'
}
function Kill-Current($cfg) {
    [System.Threading.Monitor]::Enter($cfg.Lock)
    try {
        $p = $cfg.CurrentProc
        $cfg.CurrentProc = $null
    } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
    if ($p) {
        try { if (-not $p.HasExited) { $p.Kill() } } catch { }
        try { $p.Dispose() } catch { }
    }
}
function Set-Current($cfg, $proc) {
    [System.Threading.Monitor]::Enter($cfg.Lock)
    try { $cfg.CurrentProc = $proc } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
}
function Set-ProbeCache($cfg, $key, $result) {
    [System.Threading.Monitor]::Enter($cfg.Lock)
    try {
        if (-not $cfg.ProbeCache.ContainsKey($key)) { [void]$cfg.ProbeOrder.Add($key) }
        $cfg.ProbeCache[$key] = $result
        while ($cfg.ProbeOrder.Count -gt 256) {
            $old = $cfg.ProbeOrder[0]
            $cfg.ProbeOrder.RemoveAt(0)
            $cfg.ProbeCache.Remove($old)
        }
    } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
}
function Start-Prewarm($cfg, $paths) {
    if (-not $cfg.Ffmpeg -or -not $cfg.Iss -or $paths.Count -eq 0) { return }
    [System.Threading.Monitor]::Enter($cfg.Lock)
    try {
        if ($cfg.PrewarmBusy) { return }
        $cfg.PrewarmBusy = $true
        if ($cfg.PrewarmPs) { try { $cfg.PrewarmPs.Dispose() } catch { }; $cfg.PrewarmPs = $null }
        if ($cfg.PrewarmRs) { try { $cfg.PrewarmRs.Dispose() } catch { }; $cfg.PrewarmRs = $null }
    } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
    try {
        $first = @($paths | Select-Object -First 48)
        $rs = [runspacefactory]::CreateRunspace($cfg.Iss)
        $rs.Open()
        $ps = [powershell]::Create()
        $ps.Runspace = $rs
        [void]$ps.AddScript('Invoke-AcpRequest $args[0] $args[1]').AddArgument(@{ prewarm = $first }).AddArgument($cfg)
        $cfg.PrewarmRs = $rs
        $cfg.PrewarmPs = $ps
        [void]$ps.BeginInvoke()
    } catch {
        [System.Threading.Monitor]::Enter($cfg.Lock)
        try { $cfg.PrewarmBusy = $false } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
    }
}
function Get-Probe($cfg, $path, $low) {
    $item = Get-Item -LiteralPath $path -ErrorAction SilentlyContinue
    if (-not $item) { return $null }
    $key = $path + '|' + $item.Length + '|' + $item.LastWriteTimeUtc.Ticks
    if ($cfg.ProbeCache.ContainsKey($key)) { return $cfg.ProbeCache[$key] }

    $ext = [System.IO.Path]::GetExtension($path).TrimStart('.').ToLower()
    $result = @{
        path = $path; name = $item.Name; ext = $ext; size = $item.Length
        duration = 0; video = $null; audio = @(); subtitles = @(); externalSubs = @()
        mode = 'unsupported'; audioOnly = $false; ffmpeg = [bool]$cfg.Ffmpeg
    }
    # external subtitles next to the file
    $dir = [System.IO.Path]::GetDirectoryName($path)
    $base = [System.IO.Path]::GetFileNameWithoutExtension($path)
    foreach ($se in @('.srt', '.vtt')) {
        $cand = Join-Path $dir ($base + $se)
        if (Test-Path -LiteralPath $cand) {
            $result.externalSubs += @{ name = ($base + $se); path = $cand }
        }
        # also name.lang.srt style
        $hits = Get-ChildItem -LiteralPath $dir -Filter ($base + '.*' + $se) -ErrorAction SilentlyContinue
        foreach ($h in $hits) {
            $result.externalSubs += @{ name = $h.Name; path = $h.FullName }
        }
    }
    if (-not $cfg.Ffmpeg) {
        # No FFmpeg at all: guess direct only for likely Chrome-safe extensions
        if ($ext -in @('mp4','m4v','webm','mp3','m4a','aac','flac','ogg','oga','opus','wav')) { $result.mode = 'direct' }
        Set-ProbeCache $cfg $key $result
        return $result
    }
    if ($cfg.Ffprobe) {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $cfg.Ffprobe
        # Only the fields we use: ~40% faster than -show_streams.
        $psi.Arguments = '-v error -show_entries stream=index,codec_type,codec_name,width,height,pix_fmt,avg_frame_rate,channels,duration:stream_tags=language,title:format=duration -of json ' + (Quote-Arg $path)
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        if ($low) { try { $proc.PriorityClass = 'BelowNormal' } catch { } }
        $out = $proc.StandardOutput.ReadToEnd()
        $proc.WaitForExit()
        if (-not $out) { Set-ProbeCache $cfg $key $result; return $result }
        try { $j = $out | ConvertFrom-Json } catch { Set-ProbeCache $cfg $key $result; return $result }
    } else {
        # No ffprobe (Windows keeps only ffmpeg.exe): parse `ffmpeg -i` stderr
        # into the same shape ffprobe JSON would have given us.
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $cfg.Ffmpeg
        $psi.Arguments = '-hide_banner -i ' + (Quote-Arg $path)
        $psi.UseShellExecute = $false
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.CreateNoWindow = $true
        $proc = [System.Diagnostics.Process]::Start($psi)
        if ($low) { try { $proc.PriorityClass = 'BelowNormal' } catch { } }
        $errText = $proc.StandardError.ReadToEnd()
        $proc.WaitForExit()
        $dur = 0
        if ($errText -match 'Duration:\s*(\d+):(\d+):([\d.]+)') {
            $dur = [int]$Matches[1] * 3600 + [int]$Matches[2] * 60 + [double]$Matches[3]
        }
        $chanMap = @{ mono = 1; stereo = 2; '2.1' = 3; '3.0' = 3; '4.0' = 4; '5.0' = 5; '5.1' = 6; '5.1(side)' = 6; '7.1' = 8 }
        $streamList = @(); $current = $null
        foreach ($line in ($errText -split "`r?`n")) {
            if ($line -match '^\s*Stream #\d+:(\d+)(?:\[[^\]]*\])?(?:\(([a-zA-Z-]+)\))?(?:\[[^\]]*\])?:\s*(Video|Audio|Subtitle|Data):\s*(.*)$') {
                $idx = [int]$Matches[1]; $lang = [string]$Matches[2]
                $ctype = $Matches[3].ToLower(); $rest = $Matches[4]
                $codec = ($rest -split '[\s,(]')[0]
                $current = @{ index = $idx; codec_type = $ctype; codec_name = $codec
                              tags = @{ language = $lang; title = '' } }
                if ($ctype -eq 'video') {
                    if ($rest -match '\(attached pic\)') { $current = $null; continue }
                    if ($rest -match ',\s*([a-z0-9]+)(?:\(|,)') { $current.pix_fmt = $Matches[1] } else { $current.pix_fmt = '' }
                    if ($rest -match '(?<![0-9a-fA-Fx])(\d{2,5})x(\d{2,5})(?![0-9])') {
                        $current.width = [int]$Matches[1]; $current.height = [int]$Matches[2]
                    } else { $current.width = 0; $current.height = 0 }
                    if ($rest -match '([\d.]+)\s*fps') { $current.avg_frame_rate = ($Matches[1] + '/1') }
                } elseif ($ctype -eq 'audio') {
                    $current.channels = 0
                    if ($rest -match 'Hz,\s*([^,]+),') {
                        $ck = $Matches[1].Trim()
                        if ($chanMap.ContainsKey($ck)) { $current.channels = $chanMap[$ck] }
                    }
                }
                $streamList += $current
            } elseif ($current -and $line -match '^\s*title\s*:\s*(.+)$') {
                $current.tags.title = $Matches[1].Trim()
            }
        }
        $j = @{ format = @{ duration = [string]$dur }; streams = $streamList }
    }
    if ($j.format -and $j.format.duration) { $result.duration = [double]$j.format.duration }
    $audioList = @(); $subList = @()
    foreach ($s in @($j.streams)) {
        $lang = ''; $title = ''
        if ($s.tags) {
            if ($s.tags.language) { $lang = [string]$s.tags.language }
            if ($s.tags.title) { $title = [string]$s.tags.title }
        }
        if ($s.codec_type -eq 'video' -and -not $result.video) {
            $fps = 0
            if ($s.avg_frame_rate -and $s.avg_frame_rate -match '^(\d+)/(\d+)$' -and [int]$Matches[2] -ne 0) {
                $fps = [math]::Round([int]$Matches[1] / [int]$Matches[2], 2)
            }
            $result.video = @{
                codec = [string]$s.codec_name; width = [int]$s.width; height = [int]$s.height
                fps = $fps; pixFmt = [string]$s.pix_fmt
            }
            if ($result.duration -eq 0 -and $s.duration) { $result.duration = [double]$s.duration }
        } elseif ($s.codec_type -eq 'audio') {
            $audioList += @{
                index = $audioList.Count; streamIndex = [int]$s.index
                codec = [string]$s.codec_name; channels = [int]$s.channels
                lang = $lang; title = $title
            }
        } elseif ($s.codec_type -eq 'subtitle') {
            $codec = [string]$s.codec_name
            $isImage = $codec -in @('hdmv_pgs_subtitle','dvd_subtitle','dvb_subtitle','xsub')
            $subList += @{
                index = [int]$s.index; codec = $codec; lang = $lang; title = $title; image = $isImage
            }
        }
    }
    $result.audio = $audioList
    $result.subtitles = $subList
    # mode decision
    $vc = ''; if ($result.video) { $vc = $result.video.codec }
    $pix = ''; if ($result.video) { $pix = $result.video.pixFmt }
    # Chrome decodes 8-bit 4:2:0 only: Hi10P/Hi444/RGB must transcode.
    $pixOk = ($pix -in @('yuv420p','yuvj420p','nv12',''))
    $ac = ''; if ($audioList.Count -gt 0) { $ac = $audioList[0].codec }
    $audioOk = ($audioList.Count -eq 0) -or ($ac -in @('aac','mp3'))
    if (($ext -in @('mp4','m4v','mov')) -and $vc -eq 'h264' -and $pixOk -and $audioOk) {
        $result.mode = 'direct'
    } elseif ($ext -eq 'webm' -and ($vc -in @('vp8','vp9','av1')) -and $pixOk -and (($audioList.Count -eq 0) -or ($ac -in @('opus','vorbis')))) {
        $result.mode = 'direct'
    } elseif ($vc -eq 'h264' -and $pixOk) {
        $result.mode = 'remux'
    } elseif ($vc) {
        $result.mode = 'transcode'
    } elseif ($audioList.Count -gt 0) {
        # Audio-only file (song): no video stream is NOT unsupported.
        $result.audioOnly = $true
        if (($ext -eq 'mp3' -and $ac -eq 'mp3') -or
            (($ext -in @('m4a','mp4','m4v','mov','aac')) -and ($ac -in @('aac','mp3'))) -or
            (($ext -in @('ogg','oga')) -and ($ac -in @('opus','vorbis','flac'))) -or
            ($ext -eq 'opus' -and $ac -eq 'opus') -or
            ($ext -eq 'flac' -and $ac -eq 'flac') -or
            ($ext -eq 'wav' -and $ac.StartsWith('pcm_'))) {
            $result.mode = 'direct'
        } else {
            # e.g. WMA / AC3 / DTS song: stream as AAC in fragmented MP4.
            $result.mode = 'transcode'
        }
    }
    Set-ProbeCache $cfg $key $result
    return $result
}
function Start-FfmpegPipe($cfg, $res, $argString) {
    Kill-Current $cfg
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $cfg.Ffmpeg
    $psi.Arguments = $argString
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    $proc = [System.Diagnostics.Process]::Start($psi)
    Set-Current $cfg $proc
    # drain stderr async so ffmpeg never blocks on a full pipe
    $proc.BeginErrorReadLine()
    try {
        $res.StatusCode = 200
        $res.ContentType = 'video/mp4'
        $res.SendChunked = $true
        $res.Headers.Add('Cache-Control', 'no-store')
        try { $res.OutputStream.Flush() } catch { }
        $buf = New-Object byte[] 65536
        $stream = $proc.StandardOutput.BaseStream
        while ($true) {
            $n = $stream.Read($buf, 0, $buf.Length)
            if ($n -le 0) { break }
            $res.OutputStream.Write($buf, 0, $n)
            $res.OutputStream.Flush()
        }
    } catch {
        # client disconnected / seeked: kill ffmpeg, no orphan transcode
        try { if (-not $proc.HasExited) { $proc.Kill() } } catch { }
    }
    try { if (-not $proc.HasExited) { $proc.WaitForExit(3000) | Out-Null } } catch { }
    try { if (-not $proc.HasExited) { $proc.Kill() } } catch { }
    try { $res.Close() } catch { }
}

if ($ctx -eq 'warmup') {
    # Exercise the probe path once per runspace so first click does not
    # pay function-body compile + first ffmpeg spawn in this runspace.
    try { [void](Get-Probe $cfg (Join-Path $cfg.Root 'player.html') $true) } catch { }
    return
}
if ($ctx -is [hashtable] -and $ctx.ContainsKey('prewarm')) {
    # Background probe pre-warm: sequential, low priority, pauses while
    # a stream is playing so it never competes with playback start.
    try {
        foreach ($p in $ctx.prewarm) {
            while ($cfg.CurrentProc -and -not $cfg.CurrentProc.HasExited) {
                Start-Sleep -Milliseconds 500
            }
            try { [void](Get-Probe $cfg $p $true) } catch { }
        }
    } finally {
        [System.Threading.Monitor]::Enter($cfg.Lock)
        try { $cfg.PrewarmBusy = $false } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
    }
    return
}
try {
    $req = $ctx.Request
    $res = $ctx.Response
    $pathOnly = $req.Url.AbsolutePath
    $q = $req.QueryString

    if ($pathOnly -eq '/' -or $pathOnly -eq '/index.html') {
        $htmlPath = Join-Path $cfg.Root 'player.html'
        if (Test-Path -LiteralPath $htmlPath) {
            $bytes = [System.IO.File]::ReadAllBytes($htmlPath)
            Send-Bytes $res $bytes 'text/html; charset=utf-8' 200
        } else {
            Send-Json $res @{ error = 'player.html missing next to Player.ps1' } 500
        }
        return
    }
    if ($pathOnly -eq '/favicon.ico' -or $pathOnly -eq '/logo.svg') {
        $logoPath = Join-Path $cfg.Root 'logo.svg'
        if (Test-Path -LiteralPath $logoPath) {
            Send-Bytes $res ([System.IO.File]::ReadAllBytes($logoPath)) 'image/svg+xml' 200
        } else { Send-Json $res @{ error = 'not found' } 404 }
        return
    }
    if ($q['token'] -ne $cfg.Token) {
        Send-Json $res @{ error = 'bad token' } 403
        return
    }

    if ($pathOnly -eq '/api/info') {
        $homeDir = $env:USERPROFILE
        if (-not $homeDir) { $homeDir = $env:HOME }
        $quick = @()
        foreach ($pair in @(@('Videos','Videos'), @('Downloads','Downloads'), @('Desktop','Desktop'))) {
            $p = Join-Path $homeDir $pair[1]
            if (Test-Path -LiteralPath $p) { $quick += @{ name = $pair[0]; path = $p } }
        }
        $drives = @()
        if ($cfg.IsWin) {
            foreach ($d in [System.IO.DriveInfo]::GetDrives()) {
                if ($d.IsReady) { $drives += @{ name = $d.Name.TrimEnd('\'); path = $d.Name } }
            }
        } else {
            $drives += @{ name = '/'; path = '/' }
        }
        $def = $homeDir
        $vid = Join-Path $homeDir 'Videos'
        if (Test-Path -LiteralPath $vid) { $def = $vid }
        Send-Json $res @{
            version = $cfg.Version; port = $cfg.Port; ffmpeg = [bool]$cfg.Ffmpeg
            encoder = $cfg.Encoder; quick = $quick; drives = $drives
            defaultFolder = $def; openFile = $cfg.OpenFile
        } 200
        return
    }

    if ($pathOnly -eq '/api/list') {
        $dir = $q['path']
        if (-not $dir) {
            $homeDir = $env:USERPROFILE; if (-not $homeDir) { $homeDir = $env:HOME }
            $dir = Join-Path $homeDir 'Videos'
            if (-not (Test-Path -LiteralPath $dir)) { $dir = $homeDir }
        }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
            Send-Json $res @{ error = ('Folder not found: ' + $dir) } 404
            return
        }
        $dirFull = (Resolve-Path -LiteralPath $dir).Path
        $parent = ''
        $parentInfo = [System.IO.Directory]::GetParent($dirFull)
        if ($parentInfo) { $parent = $parentInfo.FullName }
        $folders = @(); $files = @()
        try {
            foreach ($d in (Get-ChildItem -LiteralPath $dirFull -Directory -ErrorAction SilentlyContinue | Sort-Object Name)) {
                $folders += @{ name = $d.Name; path = $d.FullName }
            }
            foreach ($f in (Get-ChildItem -LiteralPath $dirFull -File -ErrorAction SilentlyContinue | Sort-Object Name)) {
                if ($VideoExts -contains $f.Extension.ToLower()) {
                    $files += @{ name = $f.Name; path = $f.FullName; size = $f.Length; ext = $f.Extension.TrimStart('.').ToLower() }
                    if ($files.Count -ge 2000) { break }
                }
            }
        } catch { }
        Send-Json $res @{ path = $dirFull; parent = $parent; folders = $folders; files = $files } 200
        Start-Prewarm $cfg @($files | ForEach-Object { $_.path })
        return
    }

    if ($pathOnly -eq '/api/probe') {
        $file = $q['path']
        if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            Send-Json $res @{ error = 'File not found' } 404
            return
        }
        $probe = Get-Probe $cfg $file $false
        if (-not $probe) { Send-Json $res @{ error = 'Probe failed' } 500; return }
        Send-Json $res $probe 200
        return
    }

    if ($pathOnly -eq '/api/subtitle') {
        $file = $q['path']; $track = $q['track']; $extFile = $q['file']
        $t = 0.0; [double]::TryParse($q['t'], [ref]$t) | Out-Null
        if ($t -lt 0) { $t = 0 }
        $src = $null; $mapArg = ''
        if ($extFile) {
            if (-not (Test-Path -LiteralPath $extFile -PathType Leaf)) {
                Send-Json $res @{ error = 'Subtitle file not found' } 404; return
            }
            $src = $extFile
            if (-not $cfg.Ffmpeg) {
                # serve raw (srt will not render in Chrome, vtt will)
                $bytes = [System.IO.File]::ReadAllBytes($extFile)
                Send-Bytes $res $bytes 'text/vtt; charset=utf-8' 200
                return
            }
        } else {
            if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
                Send-Json $res @{ error = 'File not found' } 404; return
            }
            if (-not $cfg.Ffmpeg) { Send-Json $res @{ error = 'FFmpeg needed for embedded subtitles' } 501; return }
            $src = $file
            $mapArg = ' -map 0:' + [int]$track
        }
        # Get full VTT, then shift cues by seek offset in PowerShell.
        # (ffmpeg -ss does not reliably drop/shift subtitle cues.)
        # Cached unshifted so seeks never re-scan the whole file, and
        # BelowNormal so it cannot starve the stream starting beside it.
        $srcItem = Get-Item -LiteralPath $src -ErrorAction SilentlyContinue
        $subKey = ''
        if ($srcItem) { $subKey = $src + '|' + $mapArg + '|' + $srcItem.Length + '|' + $srcItem.LastWriteTimeUtc.Ticks }
        $vtt = $null
        if ($subKey -and $cfg.SubCache.ContainsKey($subKey)) { $vtt = $cfg.SubCache[$subKey] }
        if ($null -eq $vtt) {
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = $cfg.Ffmpeg
            $psi.Arguments = '-hide_banner -loglevel error -nostdin -i ' + (Quote-Arg $src) + $mapArg + ' -f webvtt pipe:1'
            $psi.UseShellExecute = $false
            $psi.RedirectStandardOutput = $true
            $psi.RedirectStandardError = $true
            $psi.CreateNoWindow = $true
            $proc = [System.Diagnostics.Process]::Start($psi)
            try { $proc.PriorityClass = 'BelowNormal' } catch { }
            $proc.BeginErrorReadLine()
            $vtt = $proc.StandardOutput.ReadToEnd()
            $proc.WaitForExit()
            if ($subKey -and $vtt) {
                [System.Threading.Monitor]::Enter($cfg.Lock)
                try {
                    if (-not $cfg.SubCache.ContainsKey($subKey)) { [void]$cfg.SubOrder.Add($subKey) }
                    $cfg.SubCache[$subKey] = $vtt
                    while ($cfg.SubOrder.Count -gt 32) {
                        $oldSub = $cfg.SubOrder[0]
                        $cfg.SubOrder.RemoveAt(0)
                        $cfg.SubCache.Remove($oldSub)
                    }
                } finally { [System.Threading.Monitor]::Exit($cfg.Lock) }
            }
        }
        if ($t -gt 0 -and $vtt) {
            $inv = [System.Globalization.CultureInfo]::InvariantCulture
            $outLines = New-Object System.Collections.ArrayList
            [void]$outLines.Add('WEBVTT')
            [void]$outLines.Add('')
            $blocks = $vtt -split '(?:\r?\n){2,}' 
            foreach ($block in $blocks) {
                $lines = @($block -split '\r?\n' | Where-Object { $_ -ne '' })
                if ($lines.Count -lt 2) { continue }
                $timeIdx = -1
                for ($i = 0; $i -lt $lines.Count; $i++) {
                    if ($lines[$i] -match '-->') { $timeIdx = $i; break }
                }
                if ($timeIdx -lt 0) { continue }
                if ($lines[$timeIdx] -notmatch '(?:(\d+):)?(\d+):(\d+)[\.,](\d+)\s*-->\s*(?:(\d+):)?(\d+):(\d+)[\.,](\d+)') { continue }
                $h1 = 0; if ($Matches[1]) { $h1 = [int]$Matches[1] }
                $h2 = 0; if ($Matches[5]) { $h2 = [int]$Matches[5] }
                $start = $h1 * 3600 + [int]$Matches[2] * 60 + [int]$Matches[3] + [int]$Matches[4] / 1000.0
                $end = $h2 * 3600 + [int]$Matches[6] * 60 + [int]$Matches[7] + [int]$Matches[8] / 1000.0
                if ($end -le $t) { continue }
                $ns = [math]::Max(0, $start - $t)
                $ne = $end - $t
                $fmtT = {
                    param($v)
                    $h = [math]::Floor($v / 3600); $m = [math]::Floor(($v % 3600) / 60)
                    $s = [math]::Floor($v % 60); $ms = [math]::Floor(($v - [math]::Floor($v)) * 1000)
                    return ('{0:00}:{1:00}:{2:00}.{3:000}' -f [int]$h, [int]$m, [int]$s, [int]$ms)
                }
                [void]$outLines.Add((& $fmtT $ns) + ' --> ' + (& $fmtT $ne))
                for ($i = $timeIdx + 1; $i -lt $lines.Count; $i++) { [void]$outLines.Add($lines[$i]) }
                [void]$outLines.Add('')
            }
            $vtt = ($outLines -join "`n")
        }
        if (-not $vtt) { $vtt = "WEBVTT`n" }
        Send-Bytes $res ([System.Text.Encoding]::UTF8.GetBytes($vtt)) 'text/vtt; charset=utf-8' 200
        return
    }

    if ($pathOnly -eq '/api/stream') {
        $file = $q['path']
        if (-not $file -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
            Send-Json $res @{ error = 'File not found' } 404
            return
        }
        $t = 0.0; [double]::TryParse($q['t'], [ref]$t) | Out-Null
        if ($t -lt 0) { $t = 0 }
        $audioIdx = 0; [int]::TryParse($q['audio'], [ref]$audioIdx) | Out-Null
        if ($audioIdx -lt 0) { $audioIdx = 0 }
        $quality = $q['quality']; if (-not $quality) { $quality = 'auto' }
        $probe = Get-Probe $cfg $file $false
        $mode = 'unsupported'
        if ($probe) { $mode = $probe.mode }
        # Resume/seek past the end would make ffmpeg emit an empty stream
        # Chrome cannot start; clamp to just before the end instead.
        if ($probe -and $probe.duration -gt 2 -and $t -ge $probe.duration) { $t = $probe.duration - 1 }
        if ($quality -eq '480' -and $cfg.Ffmpeg -and $probe -and $probe.video) { $mode = 'transcode' }
        if ($mode -eq 'direct' -and $audioIdx -gt 0 -and $cfg.Ffmpeg) { $mode = 'remux' }

        if ($mode -eq 'direct') {
            Kill-Current $cfg
            $item = Get-Item -LiteralPath $file
            $len = $item.Length
            $start = 0; $end = $len - 1; $isRange = $false
            $range = $req.Headers['Range']
            if ($range -and $range -match 'bytes=(\d*)-(\d*)') {
                $isRange = $true
                if ($Matches[1] -ne '') { $start = [int64]$Matches[1] }
                if ($Matches[2] -ne '') { $end = [int64]$Matches[2] }
                if ($Matches[1] -eq '' -and $Matches[2] -ne '') {
                    $start = $len - [int64]$Matches[2]
                    if ($start -lt 0) { $start = 0 }
                    $end = $len - 1
                }
                if ($end -ge $len) { $end = $len - 1 }
                if ($start -gt $end) {
                    $res.StatusCode = 416
                    $res.Headers.Add('Content-Range', 'bytes */' + $len)
                    try { $res.Close() } catch { }
                    return
                }
            }
            $ext = [System.IO.Path]::GetExtension($file).ToLower()
            $ctype = 'video/mp4'
            if ($ext -eq '.webm') { $ctype = 'video/webm' }
            elseif ($ext -eq '.mov') { $ctype = 'video/quicktime' }
            elseif ($ext -eq '.mp3') { $ctype = 'audio/mpeg' }
            elseif ($ext -eq '.m4a') { $ctype = 'audio/mp4' }
            elseif ($ext -eq '.aac') { $ctype = 'audio/aac' }
            elseif ($ext -eq '.flac') { $ctype = 'audio/flac' }
            elseif ($ext -in @('.ogg','.oga','.opus')) { $ctype = 'audio/ogg' }
            elseif ($ext -eq '.wav') { $ctype = 'audio/wav' }
            try {
                if ($isRange) {
                    $res.StatusCode = 206
                    $res.Headers.Add('Content-Range', 'bytes ' + $start + '-' + $end + '/' + $len)
                } else { $res.StatusCode = 200 }
                $res.ContentType = $ctype
                $res.Headers.Add('Accept-Ranges', 'bytes')
                $res.ContentLength64 = ($end - $start + 1)
                $fs = [System.IO.File]::OpenRead($file)
                try {
                    [void]$fs.Seek($start, [System.IO.SeekOrigin]::Begin)
                    $buf = New-Object byte[] 131072
                    $remaining = $end - $start + 1
                    while ($remaining -gt 0) {
                        $toRead = [math]::Min($buf.Length, $remaining)
                        $n = $fs.Read($buf, 0, $toRead)
                        if ($n -le 0) { break }
                        $res.OutputStream.Write($buf, 0, $n)
                        $remaining -= $n
                    }
                } finally { $fs.Close() }
            } catch { }
            try { $res.Close() } catch { }
            return
        }

        if (-not $cfg.Ffmpeg -or $mode -eq 'unsupported') {
            Send-Json $res @{ error = 'FFmpeg needed for this codec. Run Start.bat once with internet.' } 501
            return
        }

        $tStr = $t.ToString('0.00', [System.Globalization.CultureInfo]::InvariantCulture)
        $hasAudio = ($probe -and $probe.audio -and $probe.audio.Count -gt 0)
        $hasVideo = ($probe -and $probe.video)
        $audioCodec = ''
        if ($hasAudio -and $audioIdx -lt $probe.audio.Count) { $audioCodec = $probe.audio[$audioIdx].codec }
        $args = '-hide_banner -loglevel error -nostdin -ss ' + $tStr + ' -i ' + (Quote-Arg $file)
        if ($hasVideo) { $args += ' -map 0:v:0' }
        if ($hasAudio) { $args += ' -map 0:a:' + $audioIdx }
        $args += ' -sn -dn'
        if ($mode -eq 'remux' -or -not $hasVideo) {
            # Audio-only (song) lands here too: no -map 0:v:0 to fail on,
            # copy Chrome-safe audio, else AAC in fragmented MP4.
            if ($hasVideo) { $args += ' -c:v copy' }
            if ($audioCodec -in @('aac','mp3')) { $args += ' -c:a copy' }
            elseif ($hasAudio) { $args += ' -c:a aac -b:a 160k -ac 2' }
        } else {
            $capH = 720
            if ($quality -eq '480') { $capH = 480 }
            elseif ($quality -eq 'original') { $capH = 0 }
            if ($capH -gt 0) {
                $args += ' -vf "scale=-2:''min(' + $capH + ',ih)'',fps=30"'
            } else {
                $args += ' -vf "fps=30"'
            }
            if ($cfg.Encoder -eq 'h264_amf') {
                $bv = '3000k'; $maxr = '4500k'
                if ($quality -eq '480') { $bv = '1400k'; $maxr = '2000k' }
                elseif ($quality -eq 'original') { $bv = '6000k'; $maxr = '9000k' }
                $args += ' -c:v h264_amf -quality speed -b:v ' + $bv + ' -maxrate ' + $maxr + ' -bufsize 6000k -pix_fmt yuv420p'
            } else {
                $args += ' -c:v libx264 -preset ultrafast -tune zerolatency -crf 23 -profile:v high -level 4.1 -pix_fmt yuv420p'
            }
            if ($hasAudio) { $args += ' -c:a aac -b:a 160k -ac 2' }
        }
        # 0.5s fragments + flush every packet: Chrome gets a complete
        # playable fragment roughly twice as soon as with 1s fragments.
        $args += ' -avoid_negative_ts make_zero -flush_packets 1 -movflags +frag_keyframe+empty_moov+default_base_moof -frag_duration 500000 -f mp4 pipe:1'
        Start-FfmpegPipe $cfg $res $args
        return
    }

    Send-Json $res @{ error = 'not found' } 404
} catch {
    try { Send-Json $ctx.Response @{ error = $_.Exception.Message } 500 } catch { }
}
}
'@

# Load the handler into the pool's initial session state ONCE (parsed a
# single time at startup), then warm 3 runspaces so the first clicks do
# not pay runspace creation + function compile either.
$iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
$tokens = $null; $parseErrs = $null
$ast = [System.Management.Automation.Language.Parser]::ParseInput($HandlerCode, [ref]$tokens, [ref]$parseErrs)
$fnAst = $ast.Find({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Invoke-AcpRequest' }, $false)
$fnBody = $fnAst.Body.Extent.Text
$fnBody = 'param($ctx, $cfg)' + "`n" + $fnBody.Substring(1, $fnBody.Length - 2)
$iss.Commands.Add((New-Object System.Management.Automation.Runspaces.SessionStateFunctionEntry('Invoke-AcpRequest', $fnBody)))
$config.Iss = $iss
$pool = [runspacefactory]::CreateRunspacePool(3, 8, $iss, $Host)
$pool.Open()
$warmJobs = @()
foreach ($w in 1..3) {
    $warm = [powershell]::Create()
    $warm.RunspacePool = $pool
    [void]$warm.AddScript('Invoke-AcpRequest $args[0] $args[1]').AddArgument('warmup').AddArgument($config)
    $warmJobs += @{ ps = $warm; handle = $warm.BeginInvoke() }
}
foreach ($wj in $warmJobs) {
    try { [void]$wj.ps.EndInvoke($wj.handle) } catch { }
    $wj.ps.Dispose()
}
$jobs = New-Object System.Collections.ArrayList
try {
    while ($listener.IsListening) {
        $ctx = $listener.GetContext()
        $ps = [powershell]::Create()
        $ps.RunspacePool = $pool
        [void]$ps.AddScript('Invoke-AcpRequest $args[0] $args[1]').AddArgument($ctx).AddArgument($config)
        $handle = $ps.BeginInvoke()
        [void]$jobs.Add(@{ ps = $ps; handle = $handle })
        # prune finished jobs
        for ($i = $jobs.Count - 1; $i -ge 0; $i--) {
            if ($jobs[$i].handle.IsCompleted) {
                try { $jobs[$i].ps.EndInvoke($jobs[$i].handle) } catch { }
                try { $jobs[$i].ps.Dispose() } catch { }
                $jobs.RemoveAt($i)
            }
        }
    }
} finally {
    try { $listener.Stop() } catch { }
    try { $pool.Close() } catch { }
}
