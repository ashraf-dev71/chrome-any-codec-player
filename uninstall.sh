#!/usr/bin/env bash
# Chrome Any-Codec Player - uninstaller for Linux / macOS / Android (Termux)
# Usage:  curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/uninstall.sh | bash
#    or:  player uninstall
# Removes ONLY the player's own install folder, the 'player' shim and the
# PATH line the installer added. Your videos are never touched.
set -u

BASE="$HOME/.local/share/anycodec-player"
YES=0
[ "${1:-}" = "--yes" ] && YES=1
[ "${ANYCODEC_YES:-0}" = "1" ] && YES=1

PLATFORM="linux"
if [ -n "${TERMUX_VERSION:-}" ] || case "${PREFIX:-}" in *com.termux*) true;; *) false;; esac; then
  PLATFORM="termux"
elif [ "$(uname -s 2>/dev/null)" = "Darwin" ]; then
  PLATFORM="macos"
fi
if [ "$PLATFORM" = "termux" ]; then
  SHIM="${PREFIX:-$HOME/../usr}/bin/player"
else
  SHIM="$HOME/.local/bin/player"
fi

printf '\n  Chrome Any-Codec Player uninstall (%s)\n\n' "$PLATFORM"
printf '  These will be deleted:\n'
[ -d "$BASE" ] && printf '    - %s  (app + any downloaded files)\n' "$BASE"
[ -f "$SHIM" ] && printf '    - %s  (player command)\n' "$SHIM"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [ -f "$rc" ] && grep -q 'anycodec-player' "$rc" 2>/dev/null; then
    printf '    - the anycodec-player PATH line in %s\n' "$rc"
  fi
done
printf '  Your videos and other files will NOT be touched.\n\n'

# Is the player server running right now?
if command -v curl >/dev/null 2>&1; then
  code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 2 http://127.0.0.1:8765/api/info 2>/dev/null || true)"
  if [ "$code" = "403" ] || [ "$code" = "200" ]; then
    printf '  !!  Player seems to be RUNNING (port 8765). Close its window first (Ctrl+C there).\n\n'
  fi
fi

if [ ! -d "$BASE" ] && [ ! -f "$SHIM" ]; then
  printf '  Nothing to uninstall - player is not installed here.\n'
  exit 0
fi

if [ "$YES" != "1" ]; then
  printf '  Delete the above? [y/N] '
  ans=""
  if [ -t 0 ]; then
    read -r ans || ans=""
  elif (exec 3</dev/tty) 2>/dev/null; then
    # piped via curl | bash: stdin is the script, ask on the terminal
    read -r ans < /dev/tty || ans=""
  else
    read -r ans || ans=""
  fi
  case "$ans" in
    y|Y|yes|YES) ;;
    *) printf '  Cancelled - nothing deleted.\n'; exit 0 ;;
  esac
fi

# Safety: only ever delete our own known install dir.
case "$BASE" in
  "$HOME"/.local/share/anycodec-player) rm -rf "$BASE" ;;
  *) printf '  !!  Refusing to delete unexpected path: %s\n' "$BASE"; exit 1 ;;
esac
rm -f "$SHIM"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  if [ -f "$rc" ] && grep -q 'anycodec-player' "$rc" 2>/dev/null; then
    tmp="$rc.anycodec.tmp"
    grep -v 'anycodec-player' "$rc" > "$tmp" && mv "$tmp" "$rc"
    printf '  OK  Removed PATH line from %s\n' "$rc"
  fi
done
printf '  OK  Uninstalled. Open a new terminal - the player command is gone.\n'
printf '  (python3/ffmpeg installed by your package manager were left alone.)\n'
