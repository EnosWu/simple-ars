#!/usr/bin/env bash
# Install what simple-ars needs in a GitHub codespace, then start it in tmux.
# Usage: bash tools/codespace.sh [questions/your-file.yaml]   (no file: newest non-sample file)   (see docs/codespaces.md)
set -euo pipefail

# No file given: the newest question file that is not a sample, else the English sample.
QFILE="${1:-}"
cd "$(dirname "$0")/.."
if [ -z "$QFILE" ]; then
  QFILE="$(ls -t questions/*.yaml 2>/dev/null | grep -v '/sample' | head -n 1 || true)"
  QFILE="${QFILE:-questions/sample.yaml}"
fi
echo "Question file: $QFILE"
BIN="$HOME/.local/bin"
export PATH="$BIN:$PATH"

if [ ! -f "$QFILE" ]; then
  echo "Question file not found: $QFILE" >&2
  exit 1
fi

if ! command -v tmux >/dev/null; then
  echo "Installing tmux..."
  sudo apt-get update -qq && sudo apt-get install -y -qq tmux
fi
if ! command -v uv >/dev/null; then
  echo "Installing uv..."
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi
if ! command -v cloudflared >/dev/null; then
  echo "Installing cloudflared..."
  mkdir -p "$BIN"
  curl -fsL -o "$BIN/cloudflared" \
    https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64
  chmod +x "$BIN/cloudflared"
fi

uv run simple-ars --check "$QFILE"

if tmux has-session -t ars 2>/dev/null; then
  echo "simple-ars is already running; showing it (Ctrl-B then D to leave it running)."
  exec tmux attach -t ars
fi
exec tmux new -s ars "uv run simple-ars '$QFILE' --no-browser --new-session"
