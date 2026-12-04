#!/usr/bin/env bash
#
# Copy the terminal parts of these dotfiles to a Linux machine that is
# connected to Rex as a host, then run setup-linux.sh there. Rerun it after
# changing aliases, the prompt, or other bash config to bring the remote
# machine up to date.
#
# Usage: push-remote.sh [REX_HOST] [PROMPT_LABEL]
#   REX_HOST      Rex host label, as listed by `rex hosts` (default: StackForge)
#   PROMPT_LABEL  name shown in the remote prompt (default: REX_HOST lowercased)

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
HOST="${1:-StackForge}"
LABEL="${2:-$(printf '%s' "$HOST" | tr '[:upper:]' '[:lower:]')}"

for tool in rex jq tar base64; do
  command -v "$tool" >/dev/null 2>&1 || { echo "[push-remote] Missing required tool: $tool" >&2; exit 1; }
done

# Only what a remote shell needs. Mac-only packages, local aliases, extra
# PATH entries, and anything holding credentials stay behind.
payload="$(
  cd "$DOTFILES_DIR" &&
    COPYFILE_DISABLE=1 tar --no-xattrs --no-fflags --exclude .DS_Store -czf - \
      bash/.bashrc bash/.inputrc bash/source \
      git/.config/git/config \
      setup-linux.sh |
    base64 | tr -d '\n'
)"

# Runs on the remote machine. $1 = payload, $2 = prompt label.
remote_script='
set -e
dest="$HOME/.dotfiles"
if [ -e "$dest/.git" ]; then
  echo "[push-remote] $dest is a git checkout; update it with git and run setup-linux.sh instead." >&2
  exit 1
fi
mkdir -p "$dest"
rm -rf "$dest/bash/source"
printf %s "$1" | base64 -d | tar -xzf - -C "$dest"
bash "$dest/setup-linux.sh" "$2"
'

echo "[push-remote] Sending dotfiles to $HOST..."
created="$(rex -S "$HOST" new dotfiles-sync --keep-open --json -- sh -c "$remote_script" sh "$payload" "$LABEL")"
session="$(printf '%s' "$created" | jq -er '.session_id')"
block="$(printf '%s' "$created" | jq -er '.initial_windows[0].block_ids[0]')"

status=0
rex -S "$HOST" wait -s "$session" --for 2m "$block" >/dev/null || status=$?
rex -S "$HOST" capture -s "$session" -b "$block" --trim --unwrap || true
rex -S "$HOST" kill "$session" >/dev/null 2>&1 || true

if [ "$status" -ne 0 ]; then
  echo "[push-remote] Remote setup failed (exit $status)." >&2
  exit "$status"
fi
echo "[push-remote] $HOST is up to date. Open a new shell there, or run: exec bash -l"
