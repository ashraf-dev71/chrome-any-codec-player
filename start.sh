#!/usr/bin/env bash
# Chrome Any-Codec Player - manual start (Linux / macOS / Termux)
# Usage: ./start.sh [video-file]
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
if ! command -v python3 >/dev/null 2>&1; then
  echo "  !!  python3 not found. Run install.sh first:"
  echo "      curl -fsSL https://raw.githubusercontent.com/ashraf-dev71/chrome-any-codec-player/main/install.sh | bash"
  exit 1
fi
exec python3 "$DIR/player.py" "$@"
