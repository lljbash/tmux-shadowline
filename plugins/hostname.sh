#!/usr/bin/env bash

cwd="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$cwd/common.sh"

shadowline_unicode_only=$(get_tmux_option "@shadowline-unicode-only" 0)
if [[ $shadowline_unicode_only -eq 0 ]]; then
  hostname_icon=""
else
  hostname_icon="🖳"
fi

plugin_hostname_max_length=20

hostname=$(hostname)
if [ ${#hostname} -gt "$plugin_hostname_max_length" ]; then
  hostname="${hostname:0:$plugin_hostname_max_length}…"
fi
echo "$hostname_icon $hostname"
