<p align="center"><img src="logo.svg" width="120" alt="Chrome Any-Codec Player logo"></p>

# Chrome Any-Codec Player

**যেকোনো codec-এর ভিডিও ফাইল সরাসরি Chrome-এ চালাও — custom MX/VLC-style player-এ।**
Play ANY local video file in Chrome — HEVC, AV1, XVID, VP9, MKV, AVI, MOV, TS, E-AC3/AC3/DTS audio — with a custom player (not Chrome's native controls).
**Windows 10/11 • Linux • macOS • Android (Termux)** — v1.1.0

## 🚀 এক লাইনে install (সব platform)

| Platform | Terminal-এ এই এক লাইন দাও |
|---|---|
| **Windows 10** (PowerShell) | `irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 \| iex` |
| **Windows 11** (PowerShell) | `irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 \| iex` |
| **Linux** (bash) | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh \| bash` |
| **macOS** (Terminal) | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh \| bash` |
| **Android (Termux)** | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh \| bash` |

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

**Windows-এ কিছুই install করতে হবে না** — Python না, Node না। Windows 10/11-এর built-in PowerShell 5.1 দিয়েই চলে, প্রথমবার portable FFmpeg নিজে download হয় (~80 MB, একবারই) আর Desktop-এ **Any-Codec Player** shortcut তৈরি হয়। Linux/macOS/Termux-এ engine হলো `player.py` (python3 + FFmpeg, installer নিজে বসিয়ে দেয়) — player-এর look আর feature সব platform-এ একই।

## 🗑 Uninstall (সব platform)

সবচেয়ে সহজ: যেকোনো platform-এই শুধু লিখো **`player uninstall`** — কী কী delete হবে দেখিয়ে confirmation চাইবে (default No)। তোমার ভিডিও কখনো delete হবে না; শুধু player-এর নিজের ফোল্ডার, shortcut/`player` command আর PATH entry যাবে।

অথবা platform অনুযায়ী এক লাইন:

| Platform | Uninstall এক লাইন |
|---|---|
| **Windows 10** (PowerShell) | `irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 \| iex` |
| **Windows 11** (PowerShell) | `irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 \| iex` |
| **Linux** (bash) | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh \| bash` |
| **macOS** (Terminal) | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh \| bash` |
| **Android (Termux)** | `curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh \| bash` |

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
