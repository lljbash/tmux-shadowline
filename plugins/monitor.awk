# One nvidia-smi row per GPU: device count, used MiB, total MiB.
BEGIN {
  FS = ", *"
  cpu_icon = unicode ? "▣" : ""
  ram_icon = unicode ? "▤" : ""
  vram_icon = unicode ? "▦" : ""
  down_icon = unicode ? "↓" : "󰇚"
  up_icon = unicode ? "↑" : "󰕒"
  cpu_usage()
  network()
}

NF == 3 && $1 ~ /^[0-9]+$/ {
  if ($2 ~ /^[0-9]+$/ && $3 ~ /^[0-9]+$/) {
    gpu_used += $2
    gpu_total += $3
  }
  if (++cards >= $1) {
    render()
    cards = gpu_used = gpu_total = 0
  }
}

# Normally a GPU sweep is the clock. EOF means no driver, or a query that
# stopped midway. Discard that partial sample and keep the other metrics live.
END {
  gpu_total = 0
  do {
    render()
  } while (system("sleep 1") == 0)
}

function render(    line) {
  line = sprintf("%s %5s  %s %3s", cpu_icon, cpu_usage(), ram_icon, ram_usage())
  if (gpu_total > 0)
    line = line sprintf("  %s %3s", vram_icon, sprintf("%.0f%%", 100 * gpu_used / gpu_total))
  print line network()
  fflush()
}

function cpu_usage(    line, fields, busy, idle, delta, total) {
  getline line < "/proc/stat"
  close("/proc/stat")
  split(line, fields, " ")
  # Preserve Shadowline's user + system + idle denominator.
  busy = fields[2] + fields[4]
  idle = fields[5]
  delta = busy - prev_busy
  total = delta + idle - prev_idle
  prev_busy = busy
  prev_idle = idle
  return sprintf("%.1f%%", total > 0 ? 100 * delta / total : 0)
}

function ram_usage(    line, fields, total, available) {
  while ((getline line < "/proc/meminfo") > 0) {
    split(line, fields, " ")
    if (fields[1] == "MemTotal:") total = fields[2]
    if (fields[1] == "MemAvailable:") {
      available = fields[2]
      break
    }
  }
  close("/proc/meminfo")
  # Round down to whole MiB like free -m before calculating the percentage.
  return sprintf("%.0f%%", total >= 1024 ? 100 * int((total - available) / 1024) / int(total / 1024) : 0)
}

function traffic(bytes_per_second,    value, unit) {
  value = bytes_per_second / 1024
  unit = "KiB"
  if (value > 1000) {
    value /= 1024
    unit = "MiB"
  }
  return sprintf(value < 10 ? "%.1f%s" : "%3.0f%s", value, unit)
}

function network(    line, fields, now, elapsed, rx, tx, result) {
  getline line < "/proc/uptime"
  close("/proc/uptime")
  now = line + 0
  elapsed = now - prev_time
  while ((getline line < "/proc/net/dev") > 0) {
    split(line, fields, " ")
    if (fields[1] != "eth0:") continue
    # RX and TX are eight columns each, starting with byte counts.
    rx = fields[2]
    tx = fields[10]
    if (prev_time && elapsed > 0 && rx >= prev_rx && tx >= prev_tx)
      result = sprintf("  %s %s %s %s", down_icon, traffic((rx - prev_rx) / elapsed),
                       up_icon, traffic((tx - prev_tx) / elapsed))
    prev_rx = rx
    prev_tx = tx
    prev_time = now
    break
  }
  close("/proc/net/dev")
  return result
}
