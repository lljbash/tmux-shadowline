#!/usr/bin/env bash

cwd="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$cwd/common.sh"

shadowline_unicode_only=$(get_tmux_option "@shadowline-unicode-only" 0)
if [[ $shadowline_unicode_only -eq 0 ]]; then
  clock_icon="󰅐"
else
  clock_icon="◷"
fi

date "+$clock_icon %a %I:%M %p"
