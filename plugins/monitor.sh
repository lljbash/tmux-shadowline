#!/usr/bin/env bash

set -eu
export LC_ALL=C
client=$1
unicode=$2
dir=${BASH_SOURCE[0]%/*}

# tmux runs #() per client. Claim one sampler even on simultaneous attaches.
tmux set -go @shadowline-sampler "$client" 2>/dev/null || exit 0
children=()
cleanup() {
  local pid parent
  for pid in "${children[@]}"; do
    # A failed GPU query may have exited long ago and its PID been reused.
    IFS=' ' read -r _ _ _ parent _ 2>/dev/null <"/proc/$pid/stat" || continue
    if [[ $parent == "$$" ]]; then
      kill "$pid" 2>/dev/null || :
      wait "$pid" 2>/dev/null || :
    fi
  done
  tmux set -gu @shadowline-sampler 2>/dev/null || :
}
trap cleanup EXIT
trap 'exit 0' TERM HUP INT PIPE

# mawk buffers pipe input unless interactive mode is enabled.
options=()
if [[ $(awk -W version 2>&1) == mawk* ]]; then
  options+=(-W interactive)
fi

# Keep both stages as direct children so we can stop them on detach.
exec 3< <(exec nvidia-smi --query-gpu=count,memory.used,memory.total \
  --format=csv,noheader,nounits --loop=1 2>/dev/null)
children+=("$!")
exec 4< <(exec awk "${options[@]}" -v unicode="$unicode" -f "$dir/monitor.awk" <&3)
children+=("$!")
exec 3<&-

while IFS= read -r line <&4; do
  tmux set-environment -gh SHADOWLINE_MONITOR "$line"
  printf '%s\n' "$line"
done
