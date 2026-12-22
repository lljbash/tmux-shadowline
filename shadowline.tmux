#!/usr/bin/env bash

set -euo pipefail

# Manual startup and TPM can both run this file. Claim it once per server.
if ! tmux set -go @shadowline-loaded 1 2>/dev/null; then
  [[ $(tmux show -gqv @shadowline-loaded) == 1 ]] && exit 0
  exit 1
fi

cwd="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
unicode=$(tmux show -gqv @shadowline-unicode-only)
if [[ $unicode =~ ^[0-9]+$ && $unicode =~ [1-9] ]]; then
  unicode=1
  left='▐' right='▌'
  zoomed='Z' last='-' activity='!' silence='~'
  session='⧉' host='🖳' clock='◷' calendar='⏍'
else
  unicode=0
  left='' right=''
  zoomed='󰍉' last='󰋚' activity='󰂜' silence='󰟢'
  session='' host='' clock='󰅐' calendar='󰭦'
fi

status_bg='#262626'
status_style="fg=#e3e1e4,bg=$status_bg"

window_format() {
  local id_fg id_bg name_fg name_bg zoom_fg activity_fg silence_fg
  local last_flag=''
  if [[ $1 == current ]]; then
    id_fg='#eae8ea' id_bg='#44413f'
    name_fg='#e3e1e4' name_bg='#3d3b3a'
    zoom_fg='#6ca0dc' activity_fg='#dca96c' silence_fg='#dc6c6c'
  else
    id_fg='#afa8a3' id_bg='#343230'
    name_fg='#918d8a' name_bg='#2e2c2a'
    zoom_fg='#4f708f' activity_fg='#8a6b45' silence_fg='#8a4d4d'
    last_flag="#[fg=#4f7d74]#{?window_last_flag,$last ,}"
  fi

  printf '%s' \
    "#[fg=$id_bg,bg=$status_bg]$left#[fg=$id_fg,bg=$id_bg]#I" \
    "#[fg=$id_bg,bg=$name_bg]$right#[fg=$name_fg,bg=$name_bg] #W " \
    "#[fg=$zoom_fg]#{?window_zoomed_flag,$zoomed ,}$last_flag" \
    "#[fg=$activity_fg]#{?window_activity_flag,$activity ,}" \
    "#[fg=$silence_fg]#{?window_silence_flag,$silence ,}" \
    "#[fg=$name_bg,bg=$status_bg]$right"
}

prefix='#{?client_prefix,#[bg=#3b82f6],}'
status_left="#[fg=#f1d786]$prefix $session #S #[$status_style]"
status_left+="#[fg=#e8a08f] $host #{=|20|…:host} #[$status_style] "

# Only the client owning the sampler runs the job. Others display its last line.
owner='#{@shadowline-sampler}'
follower="#{&&:$owner,#{!=:$owner,#{client_pid}}}"
sampler="#(exec '$cwd/plugins/monitor.sh' #{client_pid} $unicode)"
monitor="#{?$follower,#{SHADOWLINE_MONITOR},$sampler}"
status_right=" #[fg=#79b874] $monitor #[$status_style]"
status_right+="#[fg=#f7e26b] $clock %a %I:%M %p #[$status_style]"
status_right+="#[fg=#e3b38c] $calendar %Y-%m-%d #[$status_style]"
# status_right+="#[fg=#a2cfe5] #('$cwd/plugins/weather.sh') #[$status_style]"

tmux set -g status-interval 1 \; \
  set -g status-justify left \; \
  set -g status-left-length 50 \; \
  set -g status-right-length 150 \; \
  set -g status-style "$status_style" \; \
  set -g message-style 'fg=#e3e1e4,bg=#2f2d2c' \; \
  set -g pane-active-border-style 'fg=#585858' \; \
  set -g pane-border-style "fg=$status_bg" \; \
  setw -g window-status-activity-style '' \; \
  setw -g window-status-bell-style '' \; \
  setw -g window-status-current-style '' \; \
  setw -g window-status-current-format "$(window_format current)" \; \
  setw -g window-status-format "$(window_format normal)" \; \
  set -g status-left "$status_left" \; \
  set -g status-right "$status_right"
