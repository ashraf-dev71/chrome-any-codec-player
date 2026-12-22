<p align="center"><img src="logo.svg" width="120" alt="Chrome Any-Codec Player logo"></p>

# Chrome Any-Codec Player

**যেকোনো codec-এর ভিডিও ফাইল সরাসরি Chrome-এ চালাও — custom MX/VLC-style player-এ।**
Play ANY local video file in Chrome — HEVC, AV1, XVID, VP9, MKV, AVI, MOV, TS, E-AC3/AC3/DTS audio — with a custom player (not Chrome's native controls).

## 🚀 কীভাবে চালাবে (Windows 10)

1. ZIP download করে একটা ফোল্ডারে extract করো।
2. **`Start.bat`-এ double-click করো।**
3. প্রথমবার হলে portable FFmpeg নিজে download হবে (~80 MB, একবারই) আর Desktop-এ **Any-Codec Player** shortcut তৈরি হবে। তারপর Chrome নিজে খুলবে।
4. **এরপর আর কখনো install/download লাগবে না।** তিনভাবে চালাতে পারবে: Desktop-এর **Any-Codec Player** icon click, অথবা নতুন PowerShell window খুলে শুধু **`player`** লিখে Enter, অথবা `Start.bat`। কোনো ফাইল সরাসরি খুলতে: `player "D:\movie.mkv"`। FFmpeg ফোল্ডারেই থাকে, settings আর resume position-ও থেকে যায়।
   > প্রথমবারের পর `player` command-এর জন্য **নতুন** PowerShell window খুলতে হবে (পুরনো window চিনবে না) — একবারই।
5. বামদিক থেকে ফোল্ডার খুলে ভিডিওতে click করো। ব্যস!

> 💡 কোনো ভিডিও ফাইলকে `Start.bat`-এর উপর drag & drop করলেও সেটা সরাসরি খুলবে।
> Player চলার সময় কালো PowerShell window-টা খোলা রাখো; বন্ধ করলেই player বন্ধ।

**কিছুই install করতে হবে না** — Python না, Node না। Windows 10-এর built-in PowerShell দিয়েই চলে।

## 🔑 Permission

Admin rights লাগবে না, কখনোই না। `Start.bat` শুধু ওই একবারের run-এর জন্য `-ExecutionPolicy Bypass` ব্যবহার করে (system policy বদলায় না), firewall rule লাগে না (শুধু `127.0.0.1`), আর লেখে শুধু player ফোল্ডারের ভিতরে + Desktop shortcut + `player` command-এর ছোট্ট shim (`%LOCALAPPDATA%\AnyCodecPlayer\bin`, USER PATH-এ যোগ হয়)। URL স্থির: `http://127.0.0.1:8765` (port ব্যস্ত থাকলে পরের খালি port নিজে নেয়)।

## 🔌 Offline / Online

- **প্রথমবার শুধু** FFmpeg download-এর জন্য internet লাগবে।
- **এরপর সম্পূর্ণ offline।** Server শুধু তোমার নিজের PC-তে (`127.0.0.1`) চলে, player page-এ কোনো CDN/font/external request নেই, কোনো telemetry বা update check নেই। তোমার ভিডিও কোথাও upload হয় না।

## 🎬 Features

- **Any codec:** H.264 হলে Direct (instant, no conversion), শুধু container সমস্যা হলে Remux (quality loss নেই), HEVC/AV1/XVID ইত্যাদি হলে FFmpeg দিয়ে H.264-এ Transcode করে Chrome-এ চালায়
- **Custom player (native না):** seek bar drag + time tooltip, −10s/+10s (button, double-click, arrow key), ঠিকঠাক fullscreen, PiP, lock mode
- **🎧 Audio track selection** — এক ফাইলে Hindi/English/বাংলা যত voice আছে, সিলেক্ট করা যায়
- **CC Subtitle** — embedded subtitle + ভিডিওর পাশে থাকা `.srt`/`.vtt` ফাইল
- **MX Player style:** বামে brightness slider, ডানে volume slider, মাঝখানে play/pause + prev/next, উপরে audio/CC/lock/menu
- **Quality:** Auto 720p (পুরনো PC-র জন্য হালকা) / 480p Fast / Original; AMD hardware encoder থাকলে নিজে ব্যবহার করে
- **Speed** 0.5×–2×, **Resume** — যেখানে ছেড়েছিলে সেখান থেকে শুরু, playlist next/prev, auto-next, loop
- **Liquid Finish UI** + সবকিছুতে animation; **Lite toggle** — পুরনো PC-তে blur/animation কমিয়ে video smooth রাখে
- Keyboard: `Space` play • `←/→` seek • `↑/↓` volume • `F` fullscreen • `M` mute • `N/P` next/prev

## ⚠ সৎ limit

- 4K HEVC transcode পুরনো CPU-তে (যেমন HP Pavilion g4 / AMD A4) realtime নাও হতে পারে — তখন **480p Fast** quality দাও, buffer কম হবে। 720p/1080p সাধারণ ফাইল ঠিকঠাক চলার কথা।
- PGS/VobSub **image subtitle** Chrome-এ দেখানো যায় না (player-এ "unsupported" লেখা থাকবে)। Text subtitle (SRT/ASS) চলবে।
- FFmpeg download না হলে (offline প্রথমবার) শুধু Chrome-safe ফাইল (H.264 MP4, VP9 WebM) চলবে — player সেটা পরিষ্কার বলে দেবে, fake করবে না।

## How it works

`Start.bat` → `Player.ps1` (built-in PowerShell 5.1) starts a tiny local server on `127.0.0.1` with a random token, opens Chrome in app mode, and serves `player.html`. FFmpeg (portable, in `.\ffmpeg`) probes each file and Direct/Remux/Transcodes on the fly as fragmented MP4; seeking or switching audio track restarts the stream at that position. Only one transcode runs at a time and it is killed when you seek/switch/close, so it never eats CPU in the background.

Files: `Start.bat` • `Player.ps1` • `player.html` • `logo.svg` • `logo.ico` • `ffmpeg\` (created on first run, stays forever)

---

Made for an old HP Pavilion g4 that deserved a better player. ⚡
