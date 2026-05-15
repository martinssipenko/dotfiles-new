#!/usr/bin/env bash
set -euo pipefail

log() { printf "[sublime-hook] %s\n" "$*"; }
warn() { printf "[sublime-hook] warning: %s\n" "$*" >&2; }
DRY_RUN=${DRY_RUN:-false}

PKG_DIR="$HOME/Library/Application Support/Sublime Text/Installed Packages"
PKG_FILE="$PKG_DIR/Package Control.sublime-package"
PKG_URL="https://packagecontrol.io/Package%20Control.sublime-package"
SUBLIME_APP="/Applications/Sublime Text.app"
SUBLIME_BUNDLE_ID="com.sublimetext.4"
SUBLIME_DEFAULT_EXTENSIONS=(
  bash
  c
  cc
  conf
  cpp
  css
  env
  go
  h
  hpp
  html
  ini
  jade
  java
  js
  json
  jsx
  lua
  md
  php
  phtml
  plist
  py
  rb
  sh
  sql
  text
  toml
  ts
  tsx
  txt
  vue
  xml
  yaml
  yml
  zsh
)

quit_sublime() {
  if pgrep -x "Sublime Text" >/dev/null 2>&1; then
    log "Sublime Text running; asking it to quit..."
    if [[ "$DRY_RUN" == "true" ]]; then
      log "[DRY RUN] Would quit Sublime Text"
    else
      osascript -e 'tell application "Sublime Text" to quit'
      sleep 2
    fi
  fi
}

ensure_pkg_control() {
  if [[ -f "$PKG_FILE" ]]; then
    log "Package Control already installed at $PKG_FILE"
    return
  fi

  log "Package Control not found; installing..."
  if [[ "$DRY_RUN" == "true" ]]; then
    log "[DRY RUN] Would create directory: $PKG_DIR"
    log "[DRY RUN] Would download Package Control from $PKG_URL to $PKG_FILE"
    return
  fi

  mkdir -p "$PKG_DIR"
  tmp_file="$PKG_FILE.tmp"
  curl -fL "$PKG_URL" -o "$tmp_file"
  mv "$tmp_file" "$PKG_FILE"
  log "Installed Package Control at $PKG_FILE"
}

configure_default_editor_associations() {
  if ! command -v duti >/dev/null 2>&1; then
    log "duti not found; skipping default editor associations."
    return
  fi

  if [[ ! -d "$SUBLIME_APP" ]]; then
    log "Sublime Text not found at $SUBLIME_APP; skipping default editor associations."
    return
  fi

  log "Setting Sublime Text as the default editor for common source file extensions..."

  local extension failed_extensions=()
  for extension in "${SUBLIME_DEFAULT_EXTENSIONS[@]}"; do
    if [[ "$DRY_RUN" == "true" ]]; then
      log "[DRY RUN] Would run: duti -s $SUBLIME_BUNDLE_ID $extension editor"
    else
      if ! duti -s "$SUBLIME_BUNDLE_ID" "$extension" editor; then
        failed_extensions+=("$extension")
      fi
    fi
  done

  if ((${#failed_extensions[@]} > 0)); then
    warn "Failed to update LaunchServices associations for: ${failed_extensions[*]}"
    warn "Sublime Text may need to be re-registered or reinstalled before macOS will accept it as a default editor."
  fi
}

quit_sublime
ensure_pkg_control
configure_default_editor_associations
