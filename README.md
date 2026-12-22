<p align="center"><img src="logo.svg" width="120" alt="Chrome Any-Codec Player logo"></p>

# Chrome Any-Codec Player

**যেকোনো codec-এর ভিডিও ফাইল সরাসরি Chrome-এ চালাও — custom MX/VLC-style player-এ।**
Play ANY local video file in Chrome — HEVC, AV1, XVID, VP9, MKV, AVI, MOV, TS, E-AC3/AC3/DTS audio — with a custom player (not Chrome's native controls).
**Windows 10/11 • Linux • macOS • Android (Termux)** — v1.1.0

## 🚀 এক লাইনে install (সব platform)

প্রতিটা command-এর পাশে copy button আছে — চাপ দিলেই copy হবে।

### Windows 10 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 | iex
```

### Windows 11 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 | iex
```

### Linux (bash)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

### macOS (Terminal)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

### Android (Termux)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

Install শেষ হলেই player নিজে চালু হয়ে Chrome খুলবে। **এরপর থেকে সব platform-এই শুধু `player` লিখলেই চলবে:**

```bash
player                  # player চালু
player "movie.mkv"      # ফাইল সরাসরি play
```

> প্রথম install-এর পর `player` command-এর জন্য **নতুন** terminal/PowerShell window খুলতে হবে (পুরনো window চিনবে না) — একবারই।
> **Termux:** প্রথমবার Android storage permission চাইবে (`termux-setup-storage`) — Allow দিলে Movies/Downloads ফোল্ডার player-এ দেখাবে। Player চলার সময় Termux window খোলা রাখো।
> **macOS:** Homebrew না থাকলে installer ঠিক কী করতে হবে বলে দেবে; Homebrew থাকলে নিজে `brew install python ffmpeg` করে নেবে।
> **Linux:** python3/ffmpeg না থাকলে installer তোমার package manager (apt/dnf/pacman/zypper/apk) দিয়ে install করবে — sudo password চাইতে পারে, লুকিয়ে কিছু হবে না।

Manual উপায়ও আছে: ZIP download করে extract করে Windows-এ `Start.bat` double-click, Linux/macOS/Termux-এ `./start.sh`।

**Windows-এ কিছুই install করতে হবে না** — Python না, Node না। Windows 10/11-এর built-in PowerShell 5.1 দিয়েই চলে, প্রথমবার portable FFmpeg নিজে download হয় (~37 MB, একবারই) আর Desktop-এ **Any-Codec Player** shortcut তৈরি হয়। Linux/macOS/Termux-এ engine হলো `player.py` (python3 + FFmpeg, installer নিজে বসিয়ে দেয়) — player-এর look আর feature সব platform-এ একই।

## 🗑 Uninstall (সব platform)

সবচেয়ে সহজ: যেকোনো platform-এই শুধু লিখো **`player uninstall`** — কী কী delete হবে দেখিয়ে confirmation চাইবে (default No)। তোমার ভিডিও কখনো delete হবে না; শুধু player-এর নিজের ফোল্ডার, shortcut/`player` command আর PATH entry যাবে।

অথবা platform অনুযায়ী এক লাইন:

### Windows 10 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 | iex
```

### Windows 11 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 | iex
```

### Linux (bash)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

### macOS (Terminal)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

### Android (Termux)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

Player চলমান থাকলে আগে ওর window বন্ধ করো (Ctrl+C), তারপর uninstall করো।

## 🔑 Permission

- **Windows:** Admin rights লাগবে না, কখনোই না। `Start.bat` শুধু ওই একবারের run-এর জন্য `-ExecutionPolicy Bypass` ব্যবহার করে (system policy বদলায় না), firewall rule লাগে না (শুধু `127.0.0.1`), লেখে শুধু player ফোল্ডারের ভিতরে + Desktop shortcut + `player` command-এর ছোট্ট shim (`%LOCALAPPDATA%\AnyCodecPlayer\bin`, USER PATH-এ যোগ হয়)।
- **Linux/macOS/Termux:** লেখে শুধু `~/.local/share/anycodec-player/` + `player` shim (`~/.local/bin/player`, Termux-এ `$PREFIX/bin/player`)। PATH-এ `~/.local/bin` না থাকলে `.bashrc`/`.zshrc`-তে এক লাইন যোগ করে, কী যোগ করলো সেটা screen-এ বলে দেয়।
- URL স্থির: `http://127.0.0.1:8765` (port ব্যস্ত থাকলে পরের খালি port নিজে নেয়)।

## 🔌 Offline / Online

- **প্রথমবার শুধু** download-এর জন্য internet লাগবে (Windows-এ FFmpeg, অন্য platform-এ player + dependency)।
- **এরপর সম্পূর্ণ offline।** Server শুধু তোমার নিজের device-এ (`127.0.0.1`) চলে, player page-এ কোনো CDN/font/external request নেই, কোনো telemetry বা update check নেই। তোমার ভিডিও কোথাও upload হয় না।

## 🎬 Features

- **Any codec:** H.264 হলে Direct (instant, no conversion), শুধু container সমস্যা হলে Remux (quality loss নেই), HEVC/AV1/XVID ইত্যাদি হলে FFmpeg দিয়ে H.264-এ Transcode করে Chrome-এ চালায়
- **Custom player (native না):** seek bar drag + time tooltip, −10s/+10s (button, double-click, arrow key), ঠিকঠাক fullscreen, PiP, lock mode
- **🎧 Audio track selection** — এক ফাইলে Hindi/English/বাংলা যত voice আছে, সিলেক্ট করা যায়
- **CC Subtitle** — embedded subtitle + ভিডিওর পাশে থাকা `.srt`/`.vtt` ফাইল
- **MX Player style:** বামে brightness slider, ডানে volume slider, মাঝখানে play/pause + prev/next, উপরে audio/CC/lock/menu
- **Quality:** Auto 720p (পুরনো PC-র জন্য হালকা) / 480p Fast / Original; hardware encoder থাকলে (AMD / Apple VideoToolbox) নিজে ব্যবহার করে
- **Speed** 0.5×–2×, **Resume** — যেখানে ছেড়েছিলে সেখান থেকে শুরু, playlist next/prev, auto-next, loop
- **Liquid Finish UI** + সবকিছুতে animation; **Lite toggle** — পুরনো PC-তে blur/animation কমিয়ে video smooth রাখে
- Keyboard: `Space` play • `←/→` seek • `↑/↓` volume • `F` fullscreen • `M` mute • `N/P` next/prev

## 🎞 কোন codec চলবে (সৎ হিসাব)

নিচেরগুলো **আসলেই test করে** দেখা (probe + play stream, output যাচাই সহ):

| Test করা ✅ | Mode |
|---|---|
| H.264 MP4, AV1 WebM, VP9+Opus WebM | Direct (instant) |
| H.264 MKV + AC3, H.264 + DTS | Remux (quality loss নেই) |
| HEVC/H.265 (8-bit + 10-bit) + E-AC3/AC3, XVID/MPEG-4 AVI, MPEG-2, WMV2+WMA, ProRes MOV | Transcode → H.264+AAC |
| Audio: AAC, MP3, AC3, E-AC3, DTS, Opus, WMA, PCM — multi-track select সহ | |
| Subtitle: embedded SRT/ASS + বাইরের `.srt`/`.vtt` | |

FFmpeg-এর decoder আছে কিন্তু আমাদের test file বানানো যায়নি, তাই **untested** বলে রাখছি: VC-1/WMV3 (decoder আছে, encoder নেই বলে sample বানানো যায়নি), H.264 Hi10P/Hi444 (এখন transcode-এ যায়, sample দিয়ে যাচাই বাকি)। সাধারণভাবে FFmpeg যা decode করতে পারে (RealVideo, FLV, TS, M2TS, VOB, RMVB ইত্যাদি container/codec) সেটাই transcode হয়ে চলার কথা — কিন্তু test না করে "চলবে" বলছি না।

**চলবে না:** DRM-protected ফাইল (কোনো player-ই পারে না), PGS/VobSub image subtitle (player "unsupported" বলবে)।

## 💾 Size (মাপা, অনুমান না)

| Platform | প্রথম download | Disk-এ থাকে |
|---|---|---|
| Windows 10/11 | FFmpeg essentials `.7z` **36.7 MB** (একবারই) | শুধু `ffmpeg.exe` **110.6 MB** — নিচে সৎ ব্যাখ্যা |
| Linux | player ~0.1 MB + system FFmpeg (shared library; desktop-এ বেশিরভাগ dependency আগেই থাকে) | player ~0.1 MB + shared lib (~31 MB core) |
| macOS | player ~0.1 MB + Homebrew FFmpeg (static build নিলে evermeet 26.6 MB zip) | player ~0.1 MB + brew package (static হলে 78 MiB) |
| Android Termux | `pkg` ffmpeg 12.1 MB + python 4.9 MB (+ dependency, আসল device-এ মাপা বাকি) | ffmpeg 37.7 MiB + python 25.9 MiB (package হিসাব) |

**Windows disk size নিয়ে সৎ কথা:** download 36.7 MB-তে নেমেছে (আগে ~119 MB zip ছিল), আর ffplay/ffprobe/docs ফেলে দিয়ে শুধু `ffmpeg.exe` রাখা হয় (আগের দুই exe মিলিয়ে ~221 MB ছিল, এখন ~111 MB)। কিন্তু full-codec FFmpeg-এর একটা exe-ই ~111 MB — সব codec রেখে এর চেয়ে ছোট official build নেই। Codec বাদ দিয়ে ছোট করা হয়নি, কারণ তাহলে "any codec" কথাটা মিথ্যা হয়ে যেত। আরও ছোট চাইলে option: (1) **UPX-packed ffmpeg.exe — মেপে দেখা 35.3 MB** download-ও disk-ও, সব codec থাকে; ঝুঁকি হলো antivirus false-positive আর প্রতিবার চালুর সময় ~110 MB RAM-এ decompress (ধীর cold start), আসল Windows-এ test ছাড়া ship করা ঠিক হবে না। (2) নিজস্ব minimal build (কিছু codec যাবে)। কোনটা চাও বললে সেভাবে করা যাবে।

## ⚠ সৎ limit

- 4K HEVC transcode পুরনো/দুর্বল CPU-তে realtime নাও হতে পারে — তখন **480p Fast** quality দাও, buffer কম হবে। 720p/1080p সাধারণ ফাইল ঠিকঠাক চলার কথা। ফোনে (Termux) বড় HEVC ফাইল transcode ভারী হতে পারে — 480p Fast সেখানে সেরা।
- PGS/VobSub **image subtitle** Chrome-এ দেখানো যায় না (player-এ "unsupported" লেখা থাকবে)। Text subtitle (SRT/ASS) চলবে।
- FFmpeg না থাকলে শুধু Chrome-safe ফাইল (H.264 MP4, VP9 WebM) চলবে — player সেটা পরিষ্কার বলে দেবে, fake করবে না।
- Termux-এ PowerShell পাওয়া যায় না (Android-এ .NET/PowerShell-এর কোনো official package নেই), তাই সেখানে Python engine চলে — feature একই।

## How it works

Windows: `Start.bat` → `Player.ps1` (built-in PowerShell 5.1). Linux/macOS/Termux: `player` → `player.py` (python3). দুটোই `127.0.0.1`-এ ছোট্ট local server চালায় random token সহ, Chrome খোলে, `player.html` serve করে। FFmpeg প্রতিটা ফাইল probe করে Direct/Remux/Transcode করে fragmented MP4 হিসেবে পাঠায়; seek বা audio track বদলালে stream ওই জায়গা থেকে আবার শুরু হয়। একবারে একটাই transcode চলে, seek/switch/close করলে সেটা kill হয়ে যায় — background-এ CPU খায় না।

Files: `Start.bat` • `Player.ps1` • `install.ps1` • `uninstall.ps1` (Windows) • `start.sh` • `player.py` • `install.sh` • `uninstall.sh` (Linux/macOS/Termux) • `player.html` • `logo.svg`

---

Made for old PCs that deserved a better player. ⚡
