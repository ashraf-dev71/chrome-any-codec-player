#!/usr/bin/env python3
"""
Chrome Any-Codec Player - Linux / macOS / Android (Termux) engine.
Windows uses Player.ps1 (built-in PowerShell, no Python needed there).
Same local API + same player.html on every platform.
Fully offline after install: binds 127.0.0.1 only, no telemetry,
no update checks, player.html has zero external requests.
Needs: python3 + ffmpeg/ffprobe (install.sh installs them).
"""
import argparse
import glob
import json
import os
import platform
import re
import secrets
import shutil
import subprocess
import sys
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs

VERSION = "1.2.0"
ROOT = os.path.dirname(os.path.abspath(__file__))
VIDEO_EXTS = {".mp4", ".m4v", ".mkv", ".avi", ".mov", ".webm", ".ts", ".m2ts",
              ".wmv", ".flv", ".3gp", ".mpg", ".mpeg", ".ogv", ".vob",
              ".rmvb", ".divx", ".f4v",
              # audio-only files (songs) list + play too
              ".mp3", ".m4a", ".aac", ".flac", ".ogg", ".oga", ".opus",
              ".wav", ".wma", ".mka"}
IMAGE_SUBS = {"hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle", "xsub"}


def is_termux():
    return bool(os.environ.get("TERMUX_VERSION")) or "com.termux" in os.environ.get("PREFIX", "")


def platform_name():
    if is_termux():
        return "termux"
    s = platform.system()
    if s == "Darwin":
        return "macos"
    if s == "Linux":
        return "linux"
    return s.lower()


def find_tool(name):
    for hit in sorted(glob.glob(os.path.join(ROOT, "ffmpeg", "**", name), recursive=True)):
        if os.path.isfile(hit) and os.access(hit, os.X_OK):
            return hit
    return shutil.which(name)


FFMPEG = find_tool("ffmpeg")
FFPROBE = find_tool("ffprobe")
# ffprobe is optional: without it we probe by parsing `ffmpeg -i` output.
# That lets the Windows build keep ONLY ffmpeg.exe (half the disk size).
if os.environ.get("ANYCODEC_NO_FFPROBE") == "1":
    FFPROBE = None


def pick_encoder():
    """Hardware H.264 if a 1-frame test encode really works, else libx264."""
    if not FFMPEG:
        return "libx264"
    try:
        out = subprocess.run([FFMPEG, "-hide_banner", "-encoders"],
                             capture_output=True, text=True, timeout=20).stdout
    except Exception:
        return "libx264"
    candidates = []
    if platform_name() == "macos":
        candidates.append("h264_videotoolbox")
    candidates.append("h264_amf")
    for enc in candidates:
        if enc not in out:
            continue
        try:
            r = subprocess.run(
                [FFMPEG, "-hide_banner", "-loglevel", "error", "-f", "lavfi",
                 "-i", "testsrc=duration=0.1:size=128x72:rate=1",
                 "-frames:v", "1", "-c:v", enc, "-f", "null", "-"],
                capture_output=True, timeout=30)
            if r.returncode == 0:
                return enc
        except Exception:
            pass
    return "libx264"


ENCODER = pick_encoder()
TOKEN = ""
OPEN_FILE = ""
BOUND_PORT = 8765
_probe_cache = {}
_probe_lock = threading.Lock()
_sub_cache = {}
_prewarm_busy = {"on": False}


def _cache_put(cache, key, value, cap):
    with _probe_lock:
        cache[key] = value
        while len(cache) > cap:  # bounded: evict oldest first
            cache.pop(next(iter(cache)))


def _nice_kwargs(low):
    # Background work (prewarm probe, subtitle scan) must not steal CPU
    # from the transcode that is starting on a low-end machine.
    if low and os.name == "posix":
        return {"preexec_fn": lambda: os.nice(10)}
    return {}
_current = {"proc": None}
_current_lock = threading.Lock()


def kill_current():
    with _current_lock:
        proc = _current["proc"]
        _current["proc"] = None
    if proc is not None:
        try:
            if proc.poll() is None:
                proc.kill()
        except Exception:
            pass


def set_current(proc):
    with _current_lock:
        _current["proc"] = proc


def home_dir():
    return os.path.expanduser("~")


def quick_folders():
    home = home_dir()
    if platform_name() == "termux":
        pairs = [("Movies", os.path.join(home, "storage", "movies")),
                 ("Downloads", os.path.join(home, "storage", "downloads")),
                 ("DCIM", os.path.join(home, "storage", "dcim")),
                 ("Home", home)]
    elif platform_name() == "macos":
        pairs = [("Movies", os.path.join(home, "Movies")),
                 ("Downloads", os.path.join(home, "Downloads")),
                 ("Desktop", os.path.join(home, "Desktop"))]
    else:
        pairs = [("Videos", os.path.join(home, "Videos")),
                 ("Downloads", os.path.join(home, "Downloads")),
                 ("Desktop", os.path.join(home, "Desktop"))]
    return [{"name": n, "path": p} for n, p in pairs if os.path.isdir(p)]


def default_folder():
    for q in quick_folders():
        if q["name"] in ("Videos", "Movies"):
            return q["path"]
    return home_dir()



def probe_via_ffmpeg(path, low=False):
    """ffprobe-free probing: parse `ffmpeg -i` stderr into ffprobe-like JSON.
    Used when ffprobe is absent (Windows keeps only ffmpeg.exe on disk)."""
    try:
        err = subprocess.run([FFMPEG, "-hide_banner", "-i", path],
                             capture_output=True, text=True, timeout=60,
                             **_nice_kwargs(low)).stderr
    except Exception:
        return {}
    streams = []
    duration = 0
    m = re.search(r"Duration:\s*(\d+):(\d+):([\d.]+)", err)
    if m:
        duration = int(m.group(1)) * 3600 + int(m.group(2)) * 60 + float(m.group(3))
    chan_map = {"mono": 1, "stereo": 2, "2.1": 3, "3.0": 3, "4.0": 4,
                "5.0": 5, "5.1": 6, "5.1(side)": 6, "7.1": 8}
    current = None
    for line in err.splitlines():
        sm = re.match(r"\s*Stream #\d+:(\d+)(?:\[[^\]]*\])?(?:\(([a-zA-Z-]+)\))?(?:\[[^\]]*\])?:\s*(Video|Audio|Subtitle|Data):\s*(.*)", line)
        if sm:
            idx, lang, ctype, rest = int(sm.group(1)), sm.group(2) or "", sm.group(3).lower(), sm.group(4)
            codec = re.split(r"[\s,(]", rest)[0]
            current = {"index": idx, "codec_type": ctype, "codec_name": codec,
                       "tags": {"language": lang, "title": ""}}
            if ctype == "video":
                if "(attached pic)" in rest:
                    current = None
                    continue
                pm = re.search(r",\s*([a-z0-9]+)(?:\(|,)", rest)
                current["pix_fmt"] = pm.group(1) if pm else ""
                wm = re.search(r"(?<![0-9a-fA-Fx])(\d{2,5})x(\d{2,5})(?![0-9])", rest)
                if wm:
                    current["width"] = int(wm.group(1)); current["height"] = int(wm.group(2))
                fm = re.search(r"([\d.]+)\s*fps", rest)
                if fm:
                    current["avg_frame_rate"] = "%s/1" % fm.group(1)
            elif ctype == "audio":
                cm = re.search(r"Hz,\s*([^,]+),", rest)
                current["channels"] = chan_map.get((cm.group(1).strip() if cm else ""), 0)
            streams.append(current)
            continue
        if current is not None:
            tm = re.match(r"\s*title\s*:\s*(.+)$", line)
            if tm:
                current["tags"]["title"] = tm.group(1).strip()
    return {"format": {"duration": str(duration)}, "streams": streams}


def get_probe(path, low=False):
    try:
        st = os.stat(path)
    except OSError:
        return None
    key = "%s|%d|%d" % (path, st.st_size, st.st_mtime_ns)
    with _probe_lock:
        if key in _probe_cache:
            return _probe_cache[key]
    ext = os.path.splitext(path)[1].lstrip(".").lower()
    result = {"path": path, "name": os.path.basename(path), "ext": ext,
              "size": st.st_size, "duration": 0, "video": None, "audio": [],
              "subtitles": [], "externalSubs": [], "mode": "unsupported",
              "audioOnly": False, "ffmpeg": bool(FFMPEG)}
    folder = os.path.dirname(path)
    base = os.path.splitext(os.path.basename(path))[0]
    for se in (".srt", ".vtt"):
        cand = os.path.join(folder, base + se)
        if os.path.isfile(cand):
            result["externalSubs"].append({"name": base + se, "path": cand})
        for hit in sorted(glob.glob(os.path.join(folder, glob.escape(base) + ".*" + se))):
            result["externalSubs"].append({"name": os.path.basename(hit), "path": hit})
    if not FFMPEG:
        if ext in ("mp4", "m4v", "webm", "mp3", "m4a", "aac", "flac",
                   "ogg", "oga", "opus", "wav"):
            result["mode"] = "direct"
        _cache_put(_probe_cache, key, result, 256)
        return result
    if FFPROBE:
        try:
            # Only the fields we use: ~40% faster than -show_streams.
            out = subprocess.run(
                [FFPROBE, "-v", "error", "-show_entries",
                 "stream=index,codec_type,codec_name,width,height,pix_fmt,"
                 "avg_frame_rate,channels,duration:"
                 "stream_tags=language,title:format=duration",
                 "-of", "json", path],
                capture_output=True, text=True, timeout=60,
                **_nice_kwargs(low)).stdout
            j = json.loads(out) if out else {}
        except Exception:
            j = {}
    else:
        j = probe_via_ffmpeg(path, low=low)
    fmt = j.get("format") or {}
    if fmt.get("duration"):
        try:
            result["duration"] = float(fmt["duration"])
        except ValueError:
            pass
    for s in j.get("streams") or []:
        tags = s.get("tags") or {}
        lang = str(tags.get("language") or "")
        title = str(tags.get("title") or "")
        ctype = s.get("codec_type")
        if ctype == "video" and result["video"] is None:
            fps = 0
            m = re.match(r"^(\d+)/(\d+)$", str(s.get("avg_frame_rate") or ""))
            if m and int(m.group(2)) != 0:
                fps = round(int(m.group(1)) / int(m.group(2)), 2)
            result["video"] = {"codec": str(s.get("codec_name") or ""),
                               "width": int(s.get("width") or 0),
                               "height": int(s.get("height") or 0),
                               "fps": fps, "pixFmt": str(s.get("pix_fmt") or "")}
            if result["duration"] == 0 and s.get("duration"):
                try:
                    result["duration"] = float(s["duration"])
                except ValueError:
                    pass
        elif ctype == "audio":
            result["audio"].append({
                "index": len(result["audio"]), "streamIndex": int(s.get("index") or 0),
                "codec": str(s.get("codec_name") or ""),
                "channels": int(s.get("channels") or 0), "lang": lang, "title": title})
        elif ctype == "subtitle":
            codec = str(s.get("codec_name") or "")
            result["subtitles"].append({
                "index": int(s.get("index") or 0), "codec": codec,
                "lang": lang, "title": title, "image": codec in IMAGE_SUBS})
    vc = result["video"]["codec"] if result["video"] else ""
    pix = result["video"]["pixFmt"] if result["video"] else ""
    # Chrome decodes 8-bit 4:2:0 only: Hi10P/Hi444/RGB must transcode,
    # never direct/remux (codec name alone is not enough).
    pix_ok = pix in ("yuv420p", "yuvj420p", "nv12", "")
    ac = result["audio"][0]["codec"] if result["audio"] else ""
    audio_ok = (not result["audio"]) or ac in ("aac", "mp3")
    if ext in ("mp4", "m4v", "mov") and vc == "h264" and pix_ok and audio_ok:
        result["mode"] = "direct"
    elif ext == "webm" and vc in ("vp8", "vp9", "av1") and pix_ok and \
            ((not result["audio"]) or ac in ("opus", "vorbis")):
        result["mode"] = "direct"
    elif vc == "h264" and pix_ok:
        result["mode"] = "remux"
    elif vc:
        result["mode"] = "transcode"
    elif result["audio"]:
        # Audio-only file (song): no video stream is NOT unsupported.
        result["audioOnly"] = True
        if (ext == "mp3" and ac == "mp3") or \
                (ext in ("m4a", "mp4", "m4v", "mov", "aac") and ac in ("aac", "mp3")) or \
                (ext in ("ogg", "oga") and ac in ("opus", "vorbis", "flac")) or \
                (ext == "opus" and ac == "opus") or \
                (ext == "flac" and ac == "flac") or \
                (ext == "wav" and ac.startswith("pcm_")):
            result["mode"] = "direct"
        else:
            # e.g. WMA / AC3 / DTS song: stream as AAC in fragmented MP4.
            result["mode"] = "transcode"
    _cache_put(_probe_cache, key, result, 256)
    return result


def prewarm_probes(paths):
    """Probe listed files in the background (low priority, sequential) so a
    click hits the probe cache instead of paying an ffmpeg spawn first.
    Pauses while a stream is playing; one prewarm at a time."""
    if not FFMPEG:
        return
    with _probe_lock:
        if _prewarm_busy["on"]:
            return
        _prewarm_busy["on"] = True

    def work():
        try:
            for p in paths[:48]:
                while True:
                    with _current_lock:
                        busy = _current["proc"] is not None and \
                            _current["proc"].poll() is None
                    if not busy:
                        break
                    threading.Event().wait(0.5)
                try:
                    get_probe(p, low=True)
                except Exception:
                    pass
        finally:
            with _probe_lock:
                _prewarm_busy["on"] = False

    threading.Thread(target=work, daemon=True).start()


def shift_vtt(vtt, t):
    if t <= 0 or not vtt:
        return vtt
    out = ["WEBVTT", ""]
    pat = re.compile(r"(?:(\d+):)?(\d+):(\d+)[\.,](\d+)\s*-->\s*(?:(\d+):)?(\d+):(\d+)[\.,](\d+)")

    def fmt(v):
        h = int(v // 3600); m = int((v % 3600) // 60)
        s = int(v % 60); ms = int((v - int(v)) * 1000)
        return "%02d:%02d:%02d.%03d" % (h, m, s, ms)

    for block in re.split(r"(?:\r?\n){2,}", vtt):
        lines = [ln for ln in re.split(r"\r?\n", block) if ln != ""]
        time_idx = -1
        for i, ln in enumerate(lines):
            if "-->" in ln:
                time_idx = i
                break
        if time_idx < 0:
            continue
        m = pat.search(lines[time_idx])
        if not m:
            continue
        g = m.groups()
        start = int(g[0] or 0) * 3600 + int(g[1]) * 60 + int(g[2]) + int(g[3]) / 1000.0
        end = int(g[4] or 0) * 3600 + int(g[5]) * 60 + int(g[6]) + int(g[7]) / 1000.0
        if end <= t:
            continue
        out.append("%s --> %s" % (fmt(max(0.0, start - t)), fmt(end - t)))
        out.extend(lines[time_idx + 1:])
        out.append("")
    return "\n".join(out)


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        pass

    def send_bytes(self, data, ctype, status=200):
        try:
            self.send_response(status)
            self.send_header("Content-Type", ctype)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)
        except (BrokenPipeError, ConnectionResetError):
            pass

    def send_json(self, obj, status=200):
        self.send_bytes(json.dumps(obj).encode("utf-8"),
                        "application/json; charset=utf-8", status)

    def do_GET(self):
        try:
            self.handle_get()
        except (BrokenPipeError, ConnectionResetError):
            kill_current()
        except Exception as e:  # never hang the player on a handler bug
            try:
                self.send_json({"error": str(e)}, 500)
            except Exception:
                pass

    def handle_get(self):
        parsed = urlparse(self.path)
        path_only = parsed.path
        q = {k: v[0] for k, v in parse_qs(parsed.query).items()}

        if path_only in ("/", "/index.html"):
            html = os.path.join(ROOT, "player.html")
            if os.path.isfile(html):
                with open(html, "rb") as f:
                    self.send_bytes(f.read(), "text/html; charset=utf-8")
            else:
                self.send_json({"error": "player.html missing next to player.py"}, 500)
            return
        if path_only in ("/favicon.ico", "/logo.svg"):
            logo = os.path.join(ROOT, "logo.svg")
            if os.path.isfile(logo):
                with open(logo, "rb") as f:
                    self.send_bytes(f.read(), "image/svg+xml")
            else:
                self.send_json({"error": "not found"}, 404)
            return
        if q.get("token") != TOKEN:
            self.send_json({"error": "bad token"}, 403)
            return

        if path_only == "/api/info":
            self.send_json({
                "version": VERSION, "port": BOUND_PORT, "ffmpeg": bool(FFMPEG),
                "encoder": ENCODER, "quick": quick_folders(),
                "drives": [{"name": "/", "path": "/"}],
                "defaultFolder": default_folder(), "openFile": OPEN_FILE,
                "platform": platform_name()})
            return

        if path_only == "/api/list":
            folder = q.get("path") or default_folder()
            if not os.path.isdir(folder):
                self.send_json({"error": "Folder not found: " + folder}, 404)
                return
            folder = os.path.realpath(folder)
            parent = os.path.dirname(folder)
            if parent == folder:
                parent = ""
            folders, files = [], []
            try:
                for name in sorted(os.listdir(folder)):
                    full = os.path.join(folder, name)
                    if os.path.isdir(full):
                        folders.append({"name": name, "path": full})
                    elif os.path.splitext(name)[1].lower() in VIDEO_EXTS and len(files) < 2000:
                        try:
                            size = os.path.getsize(full)
                        except OSError:
                            size = 0
                        files.append({"name": name, "path": full, "size": size,
                                      "ext": os.path.splitext(name)[1].lstrip(".").lower()})
            except OSError:
                pass
            self.send_json({"path": folder, "parent": parent,
                            "folders": folders, "files": files})
            prewarm_probes([f["path"] for f in files])
            return

        if path_only == "/api/probe":
            f = q.get("path", "")
            if not f or not os.path.isfile(f):
                self.send_json({"error": "File not found"}, 404)
                return
            probe = get_probe(f)
            if probe is None:
                self.send_json({"error": "Probe failed"}, 500)
                return
            self.send_json(probe)
            return

        if path_only == "/api/subtitle":
            self.handle_subtitle(q)
            return

        if path_only == "/api/stream":
            self.handle_stream(q)
            return

        self.send_json({"error": "not found"}, 404)

    def handle_subtitle(self, q):
        f = q.get("path", "")
        track = q.get("track", "")
        ext_file = q.get("file", "")
        try:
            t = max(0.0, float(q.get("t") or 0))
        except ValueError:
            t = 0.0
        if ext_file:
            if not os.path.isfile(ext_file):
                self.send_json({"error": "Subtitle file not found"}, 404)
                return
            src, map_args = ext_file, []
            if not FFMPEG:
                with open(ext_file, "rb") as fh:
                    self.send_bytes(fh.read(), "text/vtt; charset=utf-8")
                return
        else:
            if not f or not os.path.isfile(f):
                self.send_json({"error": "File not found"}, 404)
                return
            if not FFMPEG:
                self.send_json({"error": "FFmpeg needed for embedded subtitles"}, 501)
                return
            try:
                track_i = int(track)
            except ValueError:
                track_i = 0
            src, map_args = f, ["-map", "0:%d" % track_i]
        # Full VTT, then shift cues by seek offset here (ffmpeg -ss does
        # not reliably drop/shift subtitle cues). Cached unshifted so
        # seeks/track switches never re-scan the whole file, and run at
        # low priority so it cannot starve the stream starting beside it.
        try:
            st = os.stat(src)
            cache_key = "%s|%s|%d|%d" % (src, ",".join(map_args),
                                         st.st_size, st.st_mtime_ns)
        except OSError:
            cache_key = ""
        vtt = _sub_cache.get(cache_key) if cache_key else None
        if vtt is None:
            try:
                vtt = subprocess.run(
                    [FFMPEG, "-hide_banner", "-loglevel", "error", "-nostdin",
                     "-i", src] + map_args + ["-f", "webvtt", "pipe:1"],
                    capture_output=True, timeout=120,
                    **_nice_kwargs(True)).stdout.decode("utf-8", "replace")
            except Exception:
                vtt = ""
            if cache_key and vtt:
                _cache_put(_sub_cache, cache_key, vtt, 32)
        vtt = shift_vtt(vtt, t)
        if not vtt:
            vtt = "WEBVTT\n"
        self.send_bytes(vtt.encode("utf-8"), "text/vtt; charset=utf-8")

    def handle_stream(self, q):
        f = q.get("path", "")
        if not f or not os.path.isfile(f):
            self.send_json({"error": "File not found"}, 404)
            return
        try:
            t = max(0.0, float(q.get("t") or 0))
        except ValueError:
            t = 0.0
        try:
            audio_idx = max(0, int(q.get("audio") or 0))
        except ValueError:
            audio_idx = 0
        quality = q.get("quality") or "auto"
        probe = get_probe(f)
        mode = probe["mode"] if probe else "unsupported"
        # Resume/seek past the end would make ffmpeg emit an empty stream
        # Chrome cannot start; clamp to just before the end instead.
        if probe and probe["duration"] > 2 and t >= probe["duration"]:
            t = probe["duration"] - 1
        if quality == "480" and FFMPEG and probe and probe["video"]:
            mode = "transcode"
        if mode == "direct" and audio_idx > 0 and FFMPEG:
            mode = "remux"

        if mode == "direct":
            kill_current()
            length = os.path.getsize(f)
            start, end, is_range = 0, length - 1, False
            m = re.match(r"bytes=(\d*)-(\d*)", self.headers.get("Range") or "")
            if m:
                is_range = True
                if m.group(1) != "":
                    start = int(m.group(1))
                if m.group(2) != "":
                    end = int(m.group(2))
                if m.group(1) == "" and m.group(2) != "":
                    start = max(0, length - int(m.group(2)))
                    end = length - 1
                if end >= length:
                    end = length - 1
                if start > end:
                    try:
                        self.send_response(416)
                        self.send_header("Content-Range", "bytes */%d" % length)
                        self.send_header("Content-Length", "0")
                        self.end_headers()
                    except (BrokenPipeError, ConnectionResetError):
                        pass
                    return
            ext = os.path.splitext(f)[1].lower()
            ctype = {".webm": "video/webm", ".mov": "video/quicktime",
                     ".mp3": "audio/mpeg", ".m4a": "audio/mp4",
                     ".aac": "audio/aac", ".flac": "audio/flac",
                     ".ogg": "audio/ogg", ".oga": "audio/ogg",
                     ".opus": "audio/ogg", ".wav": "audio/wav"}.get(ext, "video/mp4")
            try:
                self.send_response(206 if is_range else 200)
                if is_range:
                    self.send_header("Content-Range",
                                     "bytes %d-%d/%d" % (start, end, length))
                self.send_header("Content-Type", ctype)
                self.send_header("Accept-Ranges", "bytes")
                self.send_header("Content-Length", str(end - start + 1))
                self.end_headers()
                remaining = end - start + 1
                with open(f, "rb") as fh:
                    fh.seek(start)
                    while remaining > 0:
                        chunk = fh.read(min(131072, remaining))
                        if not chunk:
                            break
                        self.wfile.write(chunk)
                        remaining -= len(chunk)
            except (BrokenPipeError, ConnectionResetError):
                pass
            return

        if not FFMPEG or mode == "unsupported":
            self.send_json({"error": "FFmpeg needed for this codec. "
                                     "Install ffmpeg, then run player again."}, 501)
            return

        has_audio = bool(probe and probe["audio"])
        has_video = bool(probe and probe["video"])
        audio_codec = ""
        if has_audio and audio_idx < len(probe["audio"]):
            audio_codec = probe["audio"][audio_idx]["codec"]
        args = [FFMPEG, "-hide_banner", "-loglevel", "error", "-nostdin",
                "-ss", "%.2f" % t, "-i", f]
        if has_video:
            args += ["-map", "0:v:0"]
        if has_audio:
            args += ["-map", "0:a:%d" % audio_idx]
        args += ["-sn", "-dn"]
        if mode == "remux" or not has_video:
            # Audio-only (song) lands here too: no -map 0:v:0 to fail on,
            # copy Chrome-safe audio, else AAC in fragmented MP4.
            if has_video:
                args += ["-c:v", "copy"]
            if audio_codec in ("aac", "mp3"):
                args += ["-c:a", "copy"]
            elif has_audio:
                args += ["-c:a", "aac", "-b:a", "160k", "-ac", "2"]
        else:
            cap_h = 720
            if quality == "480":
                cap_h = 480
            elif quality == "original":
                cap_h = 0
            if cap_h > 0:
                args += ["-vf", "scale=-2:'min(%d,ih)',fps=30" % cap_h]
            else:
                args += ["-vf", "fps=30"]
            if ENCODER in ("h264_amf", "h264_videotoolbox"):
                bv, maxr = "3000k", "4500k"
                if quality == "480":
                    bv, maxr = "1400k", "2000k"
                elif quality == "original":
                    bv, maxr = "6000k", "9000k"
                args += ["-c:v", ENCODER, "-b:v", bv, "-maxrate", maxr,
                         "-bufsize", "6000k", "-pix_fmt", "yuv420p"]
                if ENCODER == "h264_amf":
                    args += ["-quality", "speed"]
            else:
                args += ["-c:v", "libx264", "-preset", "ultrafast",
                         "-tune", "zerolatency", "-crf", "23",
                         "-profile:v", "high", "-level", "4.1", "-pix_fmt", "yuv420p"]
            if has_audio:
                args += ["-c:a", "aac", "-b:a", "160k", "-ac", "2"]
        # 0.5s fragments + flush every packet: Chrome gets a complete
        # playable fragment roughly twice as soon as with 1s fragments.
        args += ["-avoid_negative_ts", "make_zero", "-flush_packets", "1",
                 "-movflags", "+frag_keyframe+empty_moov+default_base_moof",
                 "-frag_duration", "500000", "-f", "mp4", "pipe:1"]
        self.pipe_ffmpeg(args)

    def pipe_ffmpeg(self, args):
        kill_current()
        proc = subprocess.Popen(args, stdout=subprocess.PIPE,
                                stderr=subprocess.DEVNULL)
        set_current(proc)
        try:
            self.send_response(200)
            self.send_header("Content-Type", "video/mp4")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Transfer-Encoding", "chunked")
            self.end_headers()
            while True:
                chunk = proc.stdout.read(65536)
                if not chunk:
                    break
                self.wfile.write(b"%x\r\n" % len(chunk) + chunk + b"\r\n")
                self.wfile.flush()
            self.wfile.write(b"0\r\n\r\n")
        except (BrokenPipeError, ConnectionResetError):
            # client disconnected / seeked: kill ffmpeg, no orphan transcode
            try:
                if proc.poll() is None:
                    proc.kill()
            except Exception:
                pass
        try:
            proc.wait(timeout=3)
        except Exception:
            try:
                proc.kill()
            except Exception:
                pass


def open_browser(url):
    plat = platform_name()
    try:
        if plat == "termux":
            if shutil.which("termux-open-url"):
                subprocess.Popen(["termux-open-url", url],
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                return True
            return False
        if plat == "macos":
            for app in ("Google Chrome", "Chromium"):
                r = subprocess.run(["open", "-a", app, "--args", "--app=" + url],
                                   capture_output=True, timeout=15)
                if r.returncode == 0:
                    return True
            subprocess.Popen(["open", url],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return True
        for cmd in ("google-chrome", "google-chrome-stable", "chromium",
                    "chromium-browser"):
            path = shutil.which(cmd)
            if path:
                subprocess.Popen([path, "--app=" + url],
                                 stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
                return True
        if shutil.which("xdg-open"):
            subprocess.Popen(["xdg-open", url],
                             stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return True
    except Exception:
        pass
    return False


def main():
    global TOKEN, OPEN_FILE, BOUND_PORT
    if len(sys.argv) > 1 and sys.argv[1] == "uninstall":
        script = os.path.join(ROOT, "uninstall.sh")
        if os.path.isfile(script):
            return subprocess.call(["bash", script] + sys.argv[2:])
        print("  !!  uninstall.sh missing. Use the one-line uninstaller from the README.")
        return 1
    ap = argparse.ArgumentParser(description="Chrome Any-Codec Player")
    ap.add_argument("file", nargs="?", default="")
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--token", default="")
    ap.add_argument("--no-browser", action="store_true")
    args = ap.parse_args()

    print()
    print("  ============================================")
    print("   Chrome Any-Codec Player v%s (%s)" % (VERSION, platform_name()))
    print("   Any codec video -> Chrome, custom player")
    print("  ============================================")
    print()
    if FFMPEG:
        print("  OK  FFmpeg ready (any codec supported)")
        print("  OK  Encoder: %s" % ENCODER)
    else:
        print("  !!  FFmpeg NOT available: only Chrome-safe files "
              "(H.264 MP4 / VP9 WebM) will play.")
        if platform_name() == "termux":
            print("  !!  Fix: pkg install ffmpeg")
        elif platform_name() == "macos":
            print("  !!  Fix: brew install ffmpeg")
        else:
            print("  !!  Fix: install ffmpeg with your package manager, then run player again.")

    TOKEN = args.token or secrets.token_hex(12)
    if args.file and os.path.isfile(args.file):
        OPEN_FILE = os.path.realpath(args.file)

    server = None
    for port in range(args.port, args.port + 25):
        try:
            server = ThreadingHTTPServer(("127.0.0.1", port), Handler)
            BOUND_PORT = port
            break
        except OSError:
            continue
    if server is None:
        print("  !!  Could not start local server (ports busy). "
              "Close other copies and retry.")
        return 1
    server.daemon_threads = True

    url = "http://127.0.0.1:%d/?token=%s" % (BOUND_PORT, TOKEN)
    print("  OK  Server running (this device only): " + url)
    print("  Keep this window open while watching. Ctrl+C to stop.")
    print()
    if not args.no_browser:
        if open_browser(url):
            print("  OK  Browser opened")
        else:
            print("  !!  Open this in Chrome yourself: " + url)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        kill_current()
        server.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
