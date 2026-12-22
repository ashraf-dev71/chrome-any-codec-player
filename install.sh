#!/usr/bin/env bash
# Chrome Any-Codec Player - one-line installer for Linux / macOS / Android (Termux)
# Usage:  curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash
# After install, just type:  player
set -u

REPO_ZIP="https://github.com/ashraf-dev71/chrome-any-codec-player/archive/refs/heads/main.zip"
BASE="$HOME/.local/share/anycodec-player"
APP="$BASE/app"
NO_START=0
[ "${1:-}" = "--no-start" ] && NO_START=1
[ "${ANYCODEC_NO_START:-0}" = "1" ] && NO_START=1

say()  { printf '  %s\n' "$*"; }
ok()   { printf '  OK  %s\n' "$*"; }
warn() { printf '  !!  %s\n' "$*"; }
die()  { warn "$*"; exit 1; }
have() { command -v "$1" >/dev/null 2>&1; }

# ---------- platform ----------
PLATFORM="linux"
if [ -n "${TERMUX_VERSION:-}" ] || case "${PREFIX:-}" in *com.termux*) true;; *) false;; esac; then
  PLATFORM="termux"
elif [ "$(uname -s 2>/dev/null)" = "Darwin" ]; then
  PLATFORM="macos"
fi

printf '\n  ============================================\n'
printf '   Chrome Any-Codec Player installer (%s)\n' "$PLATFORM"
printf '  ============================================\n\n'

# ---------- dependencies: python3 + ffmpeg (+ curl/unzip helpers) ----------
need=""
have python3 || need="$need python3"
have ffmpeg  || need="$need ffmpeg"
have ffprobe || need="$need ffmpeg"
have curl || have wget || need="$need curl"
# unzip is optional: python3 -m zipfile is the fallback

install_deps_termux() {
  say "Installing dependencies with pkg (python ffmpeg curl unzip)..."
  pkg install -y python ffmpeg curl unzip || die "pkg install failed. Run: pkg update && pkg install python ffmpeg curl unzip"
}

install_deps_macos() {
  if have brew; then
    say "Installing missing dependencies with Homebrew..."
    # shellcheck disable=SC2086
    brew install python ffmpeg curl || die "brew install failed."
  else
    warn "Homebrew not found, and these are missing:$need"
    say  "Install Homebrew first:"
    say  '  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
    say  "Then run this installer again (it will brew install python ffmpeg)."
    exit 1
  fi
}

install_deps_linux() {
  pm=""; pkgs=""
  if have apt-get; then pm="apt-get"; pkgs="python3 ffmpeg curl unzip"
  elif have dnf; then pm="dnf"; pkgs="python3 ffmpeg curl unzip"
  elif have pacman; then pm="pacman"; pkgs="python ffmpeg curl unzip"
  elif have zypper; then pm="zypper"; pkgs="python3 ffmpeg curl unzip"
  elif have apk; then pm="apk"; pkgs="python3 ffmpeg curl unzip"
  fi
  if [ -z "$pm" ]; then
    die "Missing:$need - install python3 + ffmpeg with your package manager, then run this again."
  fi
  case "$pm" in
    apt-get) cmd="sudo apt-get update && sudo apt-get install -y $pkgs" ;;
    dnf)     cmd="sudo dnf install -y $pkgs" ;;
    pacman)  cmd="sudo pacman -Sy --noconfirm $pkgs" ;;
    zypper)  cmd="sudo zypper install -y $pkgs" ;;
    apk)     cmd="sudo apk add $pkgs" ;;
  esac
  say "Missing dependencies:$need"
  say "Will run: $cmd"
  if [ "$pm" = "dnf" ]; then
    say "(Fedora: ffmpeg may need RPM Fusion enabled first.)"
  fi
  if have sudo; then
    # sudo asks for the password on the terminal - nothing hidden.
    # shellcheck disable=SC2086
    eval "$cmd" || die "Dependency install failed. Run manually: $cmd"
  else
    die "sudo not found. Run as root: ${cmd#sudo }"
  fi
}

if [ -n "$need" ]; then
  case "$PLATFORM" in
    termux) install_deps_termux ;;
    macos)  install_deps_macos ;;
    *)      install_deps_linux ;;
  esac
fi
have python3 || die "python3 still not found after install attempt."
if ! have ffmpeg || ! have ffprobe; then
  warn "ffmpeg/ffprobe still missing - player will only play Chrome-safe files until you install ffmpeg."
else
  ok "python3 + FFmpeg ready"
fi

# ---------- Termux storage permission (movies live in shared storage) ----------
if [ "$PLATFORM" = "termux" ] && [ ! -d "$HOME/storage" ]; then
  say "Android storage permission: tap Allow when it asks (one time)..."
  termux-setup-storage 2>/dev/null || warn "Run termux-setup-storage yourself, then type: player"
fi

# ---------- download + unpack ----------
mkdir -p "$BASE" || die "Cannot create $BASE"
ZIP="$BASE/player.zip"
TMP="$BASE/extract"
say "Downloading player from GitHub..."
if have curl; then
  curl -fsSL "$REPO_ZIP" -o "$ZIP" || die "Download failed (internet needed for install)."
else
  wget -q "$REPO_ZIP" -O "$ZIP" || die "Download failed (internet needed for install)."
fi
rm -rf "$TMP"; mkdir -p "$TMP"
if have unzip; then
  unzip -q "$ZIP" -d "$TMP" || die "Unzip failed."
else
  python3 -m zipfile -e "$ZIP" "$TMP" || die "Unzip failed (no unzip, python zipfile failed too)."
fi
SRC=""
for d in "$TMP"/*/; do [ -f "${d}player.py" ] && SRC="${d%/}" && break; done
[ -n "$SRC" ] || die "Downloaded zip looks wrong (player.py not found)."
rm -rf "$APP"
mv "$SRC" "$APP"
rm -rf "$TMP" "$ZIP"
chmod +x "$APP/player.py" "$APP/start.sh" "$APP/install.sh" 2>/dev/null
ok "Installed to $APP"

# ---------- 'player' command shim ----------
if [ "$PLATFORM" = "termux" ]; then
  BIN_DIR="${PREFIX:-$HOME/../usr}/bin"
else
  BIN_DIR="$HOME/.local/bin"
fi
mkdir -p "$BIN_DIR" || die "Cannot create $BIN_DIR"
cat > "$BIN_DIR/player" <<EOF
#!/usr/bin/env bash
exec python3 "$APP/player.py" "\$@"
EOF
chmod +x "$BIN_DIR/player"
ok "Command installed: $BIN_DIR/player"

case ":$PATH:" in
  *":$BIN_DIR:"*) ;;
  *)
    line="export PATH=\"$BIN_DIR:\$PATH\"  # anycodec-player"
    added=0; already=0
    for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
      if [ -f "$rc" ] && grep -q 'anycodec-player' "$rc" 2>/dev/null; then
        already=1
      elif [ -f "$rc" ]; then
        printf '\n%s\n' "$line" >> "$rc"
        say "Added $BIN_DIR to PATH in $rc"
        added=1
      fi
    done
    if [ "$added" = "0" ] && [ "$already" = "0" ] && [ "$PLATFORM" != "termux" ]; then
      printf '\n%s\n' "$line" >> "$HOME/.bashrc"
      say "Added $BIN_DIR to PATH in $HOME/.bashrc"
    fi
    warn "Open a NEW terminal window for the 'player' command to work (one time)."
    ;;
esac

printf '\n'
ok "Done. Next time just type:  player"
say 'Play a file directly:  player "movie.mkv"'
if [ "$PLATFORM" = "termux" ]; then
  say "Keep Termux open while watching; Chrome opens at http://127.0.0.1:8765"
fi
printf '\n'

if [ "$NO_START" = "1" ]; then
  exit 0
fi
exec "$BIN_DIR/player"
