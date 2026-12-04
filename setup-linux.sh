#!/usr/bin/env bash
#
# Wire the terminal parts of these dotfiles into a Linux machine: bash
# aliases, functions, prompt, completion, readline settings, and the git
# aliases and colors. Run it on the Linux machine, from a copy of this repo
# (push-remote.sh ships one over Rex and runs this for you).
#
# It only touches interactive shells: the hook is appended to the end of the
# existing ~/.bashrc, after the distro's "not interactive -> return" guard, so
# scripts and agents running under the same account are unaffected. Git gets
# only alias.* and color.* settings, never identity, signing, or push rules.
#
# Usage: setup-linux.sh [PROMPT_LABEL]
#   PROMPT_LABEL  name shown at the start of the prompt (default: short hostname)

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "$0")" && pwd)"
LABEL="${1:-$(hostname -s)}"
BASHRC="$HOME/.bashrc"
BEGIN='# >>> dotfiles >>>'
END='# <<< dotfiles <<<'

log() { printf '[setup-linux] %s\n' "$*"; }

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "[setup-linux] This script is for Linux; use setup.sh on macOS." >&2
  exit 1
fi

if [[ ! "$LABEL" =~ ^[A-Za-z0-9._-]+$ ]]; then
  echo "[setup-linux] Prompt label may only contain letters, digits, '.', '_' and '-'." >&2
  exit 1
fi

# --- ~/.bashrc hook ---------------------------------------------------------
touch "$BASHRC"
if [[ ! -e "$BASHRC.pre-dotfiles" ]]; then
  cp -p "$BASHRC" "$BASHRC.pre-dotfiles"
  log "Backed up $BASHRC to $BASHRC.pre-dotfiles"
fi

# Drop any previous hook block, then append the current one.
# (Command substitution also trims trailing blank lines, so reruns don't grow
# the file.)
existing="$(awk -v b="$BEGIN" -v e="$END" '
  $0 == b { skip = 1; next }
  $0 == e { skip = 0; next }
  !skip
' "$BASHRC")"
tmp="$(mktemp)"
cat > "$tmp" <<EOF
$existing

$BEGIN
# Managed by $DOTFILES_DIR/setup-linux.sh; rerun it instead of editing this block.
export DOTFILES="$DOTFILES_DIR"
PROMPT_HOST="$LABEL"
[ -r "\$DOTFILES/bash/.bashrc" ] && . "\$DOTFILES/bash/.bashrc"
$END
EOF
# Write through the existing file so its owner and mode are kept.
cat "$tmp" > "$BASHRC"
rm -f "$tmp"
log "Installed the dotfiles hook in $BASHRC (prompt label: $LABEL)"

# --- readline ---------------------------------------------------------------
if [[ -e "$HOME/.inputrc" && ! -L "$HOME/.inputrc" ]]; then
  mv "$HOME/.inputrc" "$HOME/.inputrc.pre-dotfiles"
  log "Moved existing ~/.inputrc to ~/.inputrc.pre-dotfiles"
fi
ln -sfn "$DOTFILES_DIR/bash/.inputrc" "$HOME/.inputrc"
log "Linked ~/.inputrc"

# --- git aliases and colors -------------------------------------------------
# Copy only alias.* and color.* from the Mac git config into the global config.
src_git="$DOTFILES_DIR/git/.config/git/config"
if command -v git >/dev/null 2>&1 && [[ -r "$src_git" ]]; then
  count=0
  while IFS= read -r -d '' entry; do
    key="${entry%%$'\n'*}"
    value="${entry#*$'\n'}"
    git config --global "$key" "$value"
    count=$((count + 1))
  done < <(git config --file "$src_git" --null --get-regexp '^(alias|color)\.')
  log "Set $count git alias/color settings in the global git config"
fi

# --- optional tools ---------------------------------------------------------
missing=()
for tool in fzf tree; do
  command -v "$tool" >/dev/null 2>&1 || missing+=("$tool")
done
if ((${#missing[@]})); then
  log "Optional tools not installed: ${missing[*]} (sudo apt-get install -y ${missing[*]})"
fi

log "Done. Open a new shell, or run: exec bash -l"
