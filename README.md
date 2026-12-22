<p align="center">
  <img src="logo.svg" width="140" alt="Chrome Any-Codec Player logo">
</p>

<h1 align="center">🎬 Chrome Any-Codec Player</h1>

<p align="center">
  <strong>যেকোনো codec-এর ভিডিও ফাইল সরাসরি Chrome-এ চালাও — custom MX/VLC-style player-এ।</strong><br>
  Play <em>any</em> local video file in Chrome — HEVC, AV1, XVID, VP9, MKV, AVI, MOV, TS,
  E-AC3 / AC3 / DTS audio — with a custom player, <strong>not</strong> Chrome's native controls.
</p>

<p align="center">
  <a href="#install"><img alt="Platforms: Windows 10/11, Linux, macOS, Termux" src="https://img.shields.io/badge/Platforms-Windows_10%2F11_%7C_Linux_%7C_macOS_%7C_Termux-2563eb?style=for-the-badge"></a>
  <a href="#install"><img alt="Version v1.2.0" src="https://img.shields.io/badge/Version-v1.2.0-16a34a?style=for-the-badge"></a>
  <a href="#offline"><img alt="Offline after first run" src="https://img.shields.io/badge/Offline-after_first_run-0891b2?style=for-the-badge"></a>
  <a href="#install"><img alt="Windows: no Python needed" src="https://img.shields.io/badge/Windows-No_Python_needed-f59e0b?style=for-the-badge"></a>
</p>

<p align="center">
  <a href="#install">🚀 Install</a> ·
  <a href="#features">✨ Features</a> ·
  <a href="#codecs">🎞 Codecs</a> ·
  <a href="#controls">🎮 Controls</a> ·
  <a href="#how-it-works">⚙️ How it works</a> ·
  <a href="#size">💾 Size</a> ·
  <a href="#faq">❓ FAQ</a> ·
  <a href="#uninstall">🗑 Uninstall</a>
</p>

> [!NOTE]
> **এক কথায়:** Chrome যেসব ফাইল নিজে চালাতে পারে না, সেগুলোও এখানে চলবে — ফাইল তোমার
> নিজের device-এই থাকে, কোথাও upload হয় না। প্রথমবারের পর সম্পূর্ণ **offline**।

> [!TIP]
> **v1.2.0 নতুন:** folder panel slide-hide button (`B` key), নতুন folder/file
> browser design, premium button design, ছোট গান/audio file এখন চলবে
> (আগে start-ই হতো না — bug fix), play start অনেক fast (probe pre-warm +
> ছোট fragment)।

<!--
  OPTIONAL SCREENSHOT — currently commented out on purpose.
  A screenshot file exists in the local workspace OUTSIDE this repo folder,
  so a relative image reference would NOT work from the repo as-is, and
  binary push may not be supported. This README is designed to look great
  with logo.svg alone. Only uncomment after screenshot.png is actually
  present in the repo root:

<p align="center">
  <img src="screenshot.png" width="820" alt="Chrome Any-Codec Player screenshot">
</p>
-->

---

<a id="features"></a>

## ✨ Feature highlights — কেন এটা cool?

| | Feature | কী পাবে |
|---|---|---|
| 🎞 | **Any codec** | H.264 হলে Direct (instant), শুধু container সমস্যা হলে Remux (quality loss নেই), HEVC/AV1/XVID ইত্যাদি হলে FFmpeg দিয়ে Transcode |
| 🎬 | **Custom player** | Native controls না — seek bar drag + time tooltip, −10s/+10s, ঠিকঠাক fullscreen, PiP, lock mode |
| 🎧 | **Audio track selection** | এক ফাইলে Hindi / English / বাংলা — যত voice আছে, সিলেক্ট করা যায় |
| 💬 | **CC Subtitle** | Embedded subtitle + ভিডিওর পাশে থাকা `.srt` / `.vtt` ফাইল |
| 📱 | **MX Player style** | বামে brightness slider, ডানে volume slider, মাঝখানে play/pause + prev/next, উপরে audio/CC/lock/menu |
| ⚡ | **Quality modes** | Auto 720p (পুরনো PC-র জন্য হালকা) / 480p Fast / Original; hardware encoder থাকলে (AMD / Apple VideoToolbox) নিজে ব্যবহার করে |
| ⏩ | **Speed + Resume** | 0.5×–2× speed, যেখানে ছেড়েছিলে সেখান থেকে শুরু, playlist next/prev, auto-next, loop |
| 🪶 | **Liquid Finish UI** | Premium glossy button, সবকিছুতে animation — design-টাই পুরনো PC-তে smooth চলার মতো হালকা করে বানানো, আলাদা কোনো mode লাগে না |
| 🗂 | **Slide folder panel** | Edge button / `B` key দিয়ে folder panel slide করে hide/show, video পুরো জায়গা পায়, পছন্দ মনে থাকে |
| 🎵 | **গানও চলবে** | MP3/M4A/FLAC/OGG/WAV সহ audio file list-এ দেখায়, now-playing view-তে instant play |
| ⚡ | **Fast start** | Folder খুললেই background-এ probe pre-warm, click-এ cache hit — play শুরু আগের চেয়ে অনেক দ্রুত |
| 🔌 | **Offline-first** | প্রথমবারের পর internet লাগে না, কোনো telemetry / update check নেই |

---

<a id="install"></a>

## 🚀 এক লাইনে install — সব platform

প্রতিটা command-এর পাশে copy button আছে — চাপ দিলেই copy হবে।
Install শেষ হলেই player নিজে চালু হয়ে Chrome খুলবে।

### 🪟 Windows 10 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 | iex
```

### 🪟 Windows 11 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.ps1 | iex
```

### 🐧 Linux (bash)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

### 🍎 macOS (Terminal)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

### 🤖 Android Termux

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
```

### ▶️ এরপর থেকে শুধু `player`

সব platform-এই শুধু `player` লিখলেই চলবে — ফাইলের নাম দিলে সরাসরি play হবে:

```bash
player                  # player চালু
player "movie.mkv"      # ফাইল সরাসরি play
```

> [!IMPORTANT]
> প্রথম install-এর পর `player` command-এর জন্য **নতুন** terminal/PowerShell window
> খুলতে হবে (পুরনো window চিনবে না) — একবারই।

<details>
<summary><strong>📌 Platform notes — Termux / macOS / Linux</strong></summary>

- **Termux:** প্রথমবার Android storage permission চাইবে (`termux-setup-storage`) —
  Allow দিলে Movies/Downloads ফোল্ডার player-এ দেখাবে। Player চলার সময় Termux
  window খোলা রাখো।
- **macOS:** Homebrew না থাকলে installer ঠিক কী করতে হবে বলে দেবে; Homebrew থাকলে
  নিজে `brew install python ffmpeg` করে নেবে।
- **Linux:** python3/ffmpeg না থাকলে installer তোমার package manager
  (apt/dnf/pacman/zypper/apk) দিয়ে install করবে — sudo password চাইতে পারে,
  লুকিয়ে কিছু হবে না।

</details>

<details>
<summary><strong>🛠 Manual উপায় (one-liner ছাড়া)</strong></summary>

ZIP download করে extract করে Windows-এ `Start.bat` double-click,
Linux/macOS/Termux-এ `./start.sh`।

</details>

> [!TIP]
> **Windows-এ কিছুই install করতে হবে না** — Python না, Node না। Windows 10/11-এর
> built-in PowerShell 5.1 দিয়েই চলে, প্রথমবার portable FFmpeg নিজে download হয়
> (~37 MB, একবারই) আর Desktop-এ **Any-Codec Player** shortcut তৈরি হয়।
> Linux/macOS/Termux-এ engine হলো `player.py` (python3 + FFmpeg, installer নিজে
> বসিয়ে দেয়) — player-এর look আর feature সব platform-এ একই।

---

<a id="codecs"></a>

## 🎞 কোন codec চলবে — সৎ হিসাব

### ✅ Test করা (probe + play stream, output যাচাই সহ)

| Test করা ✅ | Mode |
|---|---|
| H.264 MP4, AV1 WebM, VP9+Opus WebM | **Direct** (instant) |
| H.264 MKV + AC3, H.264 + DTS | **Remux** (quality loss নেই) |
| HEVC/H.265 (8-bit + 10-bit) + E-AC3/AC3, XVID/MPEG-4 AVI, MPEG-2, WMV2+WMA, ProRes MOV | **Transcode** → H.264+AAC |
| Audio: AAC, MP3, AC3, E-AC3, DTS, Opus, WMA, PCM — multi-track select সহ | |
| Subtitle: embedded SRT/ASS + বাইরের `.srt`/`.vtt` | |

### 🟡 FFmpeg-supported, কিন্তু untested

FFmpeg-এর decoder আছে কিন্তু আমাদের test file বানানো যায়নি, তাই **untested**
বলে রাখছি:

- **VC-1/WMV3** — decoder আছে, encoder নেই বলে sample বানানো যায়নি
- **H.264 Hi10P/Hi444** — এখন transcode-এ যায়, sample দিয়ে যাচাই বাকি

সাধারণভাবে FFmpeg যা decode করতে পারে (RealVideo, FLV, TS, M2TS, VOB, RMVB
ইত্যাদি container/codec) সেটাই transcode হয়ে চলার কথা — কিন্তু test না করে
"চলবে" বলছি না।

### ❌ চলবে না

- **DRM-protected ফাইল** — কোনো player-ই পারে না
- **PGS/VobSub image subtitle** — player "unsupported" বলবে

---

<a id="controls"></a>

## 🎮 Player controls & shortcuts

| Control | কী করে |
|---|---|
| Seek bar drag | যেকোনো জায়গায় যাও, time tooltip দেখাবে |
| −10s / +10s button | ১০ সেকেন্ড পেছনে / সামনে |
| Double-click (বাম/ডান) | −10s / +10s |
| বাম slider | Brightness |
| ডান slider | Volume |
| মাঝখানে | Play/Pause + Prev/Next |
| উপরে | Audio track 🎧 · CC subtitle 💬 · Lock 🔒 · Menu |
| Fullscreen / PiP | ঠিকঠাক fullscreen আর picture-in-picture |
| Speed | 0.5× – 2× |
| Quality | Auto 720p / 480p Fast / Original |

### ⌨️ Keyboard shortcuts

| Key | কাজ |
|---|---|
| `Space` / `K` | Play / Pause |
| `←` / `→` | Seek −10s / +10s |
| `↑` / `↓` | Volume বাড়াও / কমাও |
| `F` | Fullscreen |
| `M` | Mute |
| `N` / `P` | Next / Previous |
| `B` | Folder panel hide / show (slide) |

---

<a id="how-it-works"></a>

## ⚙️ How it works — ভিতরে কী হয়?

প্রতিটা ফাইল FFmpeg দিয়ে probe করে সবচেয়ে হালকা পথটা নেওয়া হয়:

| Mode | কখন | কী হয় |
|---|---|---|
| 🟢 **Direct** | Chrome নিজেই চালাতে পারে (যেমন H.264 MP4) | কোনো conversion ছাড়াই instant play |
| 🟡 **Remux** | Codec ঠিক আছে, শুধু container সমস্যা (যেমন H.264 MKV + AC3) | Container বদলে দেওয়া হয় — **quality loss নেই** |
| 🔴 **Transcode** | Chrome codec-টাই পারে না (HEVC, AV1, XVID…) | FFmpeg দিয়ে H.264+AAC-তে বদলে stream করা হয় |

```mermaid
flowchart LR
    A["🎬 তোমার ভিডিও ফাইল"] --> B["🔍 FFmpeg probe"]
    B --> C{"Chrome নিজে<br/>চালাতে পারে?"}
    C -- "হ্যাঁ" --> D["🟢 Direct<br/>instant, no conversion"]
    C -- "শুধু container সমস্যা" --> E["🟡 Remux<br/>quality loss নেই"]
    C -- "না" --> F["🔴 Transcode<br/>H.264 + AAC"]
    D --> G["🌐 127.0.0.1 local server<br/>fragmented MP4 stream"]
    E --> G
    F --> G
    G --> H["🎬 Chrome-এ custom player"]
```

Windows: `Start.bat` → `Player.ps1` (built-in PowerShell 5.1)।
Linux/macOS/Termux: `player` → `player.py` (python3)। দুটোই `127.0.0.1`-এ ছোট্ট
local server চালায় random token সহ, Chrome খোলে, `player.html` serve করে।
FFmpeg প্রতিটা ফাইল probe করে Direct/Remux/Transcode করে fragmented MP4 হিসেবে
পাঠায়; seek বা audio track বদলালে stream ওই জায়গা থেকে আবার শুরু হয়।
একবারে একটাই transcode চলে, seek/switch/close করলে সেটা kill হয়ে যায় —
background-এ CPU খায় না।

<details>
<summary><strong>📁 Files</strong></summary>

`Start.bat` • `Player.ps1` • `install.ps1` • `uninstall.ps1` (Windows) •
`start.sh` • `player.py` • `install.sh` • `uninstall.sh` (Linux/macOS/Termux) •
`player.html` • `logo.svg` • `logo.ico`

</details>

---

<a id="size"></a>

## 💾 Size — মাপা, অনুমান না

| Platform | প্রথম download | Disk-এ থাকে |
|---|---|---|
| 🪟 Windows 10/11 | FFmpeg essentials `.7z` **36.7 MB** (একবারই) | শুধু `ffmpeg.exe` **110.6 MB** — নিচে সৎ ব্যাখ্যা |
| 🐧 Linux | player ~0.1 MB + system FFmpeg (shared library; desktop-এ বেশিরভাগ dependency আগেই থাকে) | player ~0.1 MB + shared lib (~31 MB core) |
| 🍎 macOS | player ~0.1 MB + Homebrew FFmpeg (static build নিলে evermeet 26.6 MB zip) | player ~0.1 MB + brew package (static হলে 78 MiB) |
| 🤖 Android Termux | `pkg` ffmpeg 12.1 MB + python 4.9 MB (+ dependency, আসল device-এ মাপা বাকি) | ffmpeg 37.7 MiB + python 25.9 MiB (package হিসাব) |

<details>
<summary><strong>🪟 Windows disk size নিয়ে সৎ কথা</strong></summary>

Download **36.7 MB**-তে নেমেছে (আগে ~119 MB zip ছিল), আর ffplay/ffprobe/docs
ফেলে দিয়ে শুধু `ffmpeg.exe` রাখা হয় (আগের দুই exe মিলিয়ে ~221 MB ছিল, এখন
**110.6 MB**)। কিন্তু full-codec FFmpeg-এর একটা exe-ই ~111 MB — সব codec রেখে
এর চেয়ে ছোট official build নেই। Codec বাদ দিয়ে ছোট করা হয়নি, কারণ তাহলে
"any codec" কথাটা মিথ্যা হয়ে যেত।

আরও ছোট চাইলে option:

1. **UPX-packed ffmpeg.exe — মেপে দেখা 35.3 MB** download-ও disk-ও, সব codec
> Windows-এ `.7z` extract fail হলে installer fallback হিসেবে essentials `.zip` (~119 MB) download করতে পারে — সাধারণত 36.7 MB-ই লাগে।
   থাকে; ঝুঁকি হলো antivirus false-positive আর প্রতিবার চালুর সময় ~110 MB
   RAM-এ decompress (ধীর cold start)। **UPX এখন ship করা হয়নি** — আসল
   Windows-এ test ছাড়া ship করা ঠিক হবে না।
2. নিজস্ব minimal build (কিছু codec যাবে)।

কোনটা চাও বললে সেভাবে করা যাবে।

</details>

---

<a id="permission"></a>

## 🔑 Permission — কী কী ছোঁয়, কী ছোঁয় না

- **Windows:** Admin rights লাগবে না, কখনোই না। `Start.bat` শুধু ওই একবারের
  run-এর জন্য `-ExecutionPolicy Bypass` ব্যবহার করে (system policy বদলায় না),
  firewall rule লাগে না (শুধু `127.0.0.1`), লেখে শুধু player ফোল্ডারের ভিতরে +
  Desktop shortcut + `player` command-এর ছোট্ট shim
  (`%LOCALAPPDATA%\AnyCodecPlayer\bin`, USER PATH-এ যোগ হয়)।
- **Linux/macOS/Termux:** লেখে শুধু `~/.local/share/anycodec-player/` +
  `player` shim (`~/.local/bin/player`, Termux-এ `$PREFIX/bin/player`)। PATH-এ
  `~/.local/bin` না থাকলে `.bashrc`/`.zshrc`-তে এক লাইন যোগ করে, কী যোগ করলো
  সেটা screen-এ বলে দেয়।
- URL স্থির: `http://127.0.0.1:8765` (port ব্যস্ত থাকলে পরের খালি port নিজে নেয়)।

---

<a id="offline"></a>

## 🔌 Offline / Online

- **প্রথমবার শুধু** download-এর জন্য internet লাগবে (Windows-এ FFmpeg, অন্য
  platform-এ player + dependency)।
- **এরপর সম্পূর্ণ offline।** Server শুধু তোমার নিজের device-এ (`127.0.0.1`)
  চলে, player page-এ কোনো CDN/font/external request নেই, কোনো telemetry বা
  update check নেই। তোমার ভিডিও কোথাও upload হয় না।

---

## ⚠ সৎ limit — আগেই জেনে রাখো

- **4K HEVC** transcode পুরনো/দুর্বল CPU-তে realtime নাও হতে পারে — তখন
  **480p Fast** quality দাও, buffer কম হবে। 720p/1080p সাধারণ ফাইল ঠিকঠাক চলার
  কথা। ফোনে (Termux) বড় HEVC ফাইল transcode ভারী হতে পারে — 480p Fast সেখানে সেরা।
- **PGS/VobSub image subtitle** Chrome-এ দেখানো যায় না (player-এ "unsupported"
  লেখা থাকবে)। Text subtitle (SRT/ASS) চলবে।
- **DRM-protected ফাইল চলবে না** — কোনো player-ই পারে না।
- FFmpeg না থাকলে শুধু Chrome-safe ফাইল (H.264 MP4, VP9 WebM) চলবে — player
  সেটা পরিষ্কার বলে দেবে, fake করবে না।
- Termux-এ PowerShell পাওয়া যায় না (Android-এ .NET/PowerShell-এর কোনো
  official package নেই), তাই সেখানে Python engine চলে — feature একই।
- **আসল Windows / Mac / Termux device-এ এখনো test করা হয়নি** — কোনো platform-এ
  সমস্যা পেলে জানাও, সেটাই সবচেয়ে বড় সাহায্য হবে। 🙏
- Windows-এ download **36.7 MB** হলেও disk-এ `ffmpeg.exe` **110.6 MB** থাকে;
  **UPX-packed version ship করা হয়নি** (উপরে Size section-এ ব্যাখ্যা আছে)।

---

<a id="faq"></a>

## ❓ FAQ — সাধারণ প্রশ্ন

<details>
<summary><strong>Windows-এ কি Python / Node install করতে হবে?</strong></summary>

না। Windows 10/11-এর built-in PowerShell 5.1 দিয়েই চলে। প্রথমবার portable
FFmpeg নিজে download হয় (~37 MB, একবারই), Desktop-এ **Any-Codec Player**
shortcut তৈরি হয়।

</details>

<details>
<summary><strong>Internet কি সবসময় লাগবে?</strong></summary>

না। প্রথমবার download-এর জন্য লাগবে, এরপর সম্পূর্ণ offline। Server শুধু
`127.0.0.1`-এ চলে, কোনো telemetry/update check নেই, ভিডিও কোথাও upload হয় না।

</details>

<details>
<summary><strong>Admin rights লাগবে?</strong></summary>

Windows-এ কখনোই না। Linux-এ python3/ffmpeg না থাকলে installer package manager
দিয়ে install করার সময় sudo password চাইতে পারে — লুকিয়ে কিছু হবে না।

</details>

<details>
<summary><strong>Install-এর পর <code>player</code> command চিনছে না কেন?</strong></summary>

প্রথম install-এর পর নতুন terminal/PowerShell window খুলতে হবে — পুরনো window
নতুন PATH চিনবে না। একবারই এই ঝামেলা।

</details>

<details>
<summary><strong>ভিডিও আটকে আটকে চলছে / buffer হচ্ছে?</strong></summary>

Quality **480p Fast** দাও — বিশেষ করে 4K HEVC বা ফোনে (Termux) বড় HEVC
ফাইলের ক্ষেত্রে।

</details>

<details>
<summary><strong>Subtitle দেখাচ্ছে না কেন?</strong></summary>

Text subtitle (embedded SRT/ASS, বাইরের `.srt`/`.vtt`) চলবে। কিন্তু
PGS/VobSub **image subtitle** Chrome-এ দেখানো যায় না — player তখন
"unsupported" বলবে।

</details>

<details>
<summary><strong>কোন codec আসলেই test করা, কোনটা না?</strong></summary>

উপরে <a href="#codecs">Codec section</a>-এ আলাদা করে লেখা আছে — test করা ✅,
FFmpeg-supported কিন্তু untested 🟡, আর চলবে না ❌। Test না করে "চলবে" বলা হয়নি।

</details>

---

<a id="uninstall"></a>

## 🗑 Uninstall — সব platform

সবচেয়ে সহজ: যেকোনো platform-এই শুধু লিখো **`player uninstall`** — কী কী delete
হবে দেখিয়ে confirmation চাইবে (default No)। তোমার ভিডিও কখনো delete হবে না;
শুধু player-এর নিজের ফোল্ডার, shortcut/`player` command আর PATH entry যাবে।

অথবা platform অনুযায়ী এক লাইন:

### 🪟 Windows 10 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 | iex
```

### 🪟 Windows 11 (PowerShell)

```powershell
irm https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.ps1 | iex
```

### 🐧 Linux (bash)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

### 🍎 macOS (Terminal)

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

### 🤖 Android Termux

```bash
curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
```

> Player চলমান থাকলে আগে ওর window বন্ধ করো (Ctrl+C), তারপর uninstall করো।

---

<p align="center">
  Made for old PCs that deserved a better player. ⚡<br>
  <sub>ভালো লাগলে বন্ধুদের সাথে share করো — পুরনো PC-তেও সিনেমা চলুক! 🎬</sub>
</p>
