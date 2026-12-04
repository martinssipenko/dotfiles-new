#!/usr/bin/env bash
set -euo pipefail

cache_dir="$HOME/.terraform.d/plugin-cache"
if [[ "${DRY_RUN:-false}" == "true" ]]; then
  printf '[terraform-hook] [DRY RUN] Would create %s\n' "$cache_dir"
else
  mkdir -p "$cache_dir"
  printf '[terraform-hook] Provider cache ready: %s\n' "$cache_dir"
fi
