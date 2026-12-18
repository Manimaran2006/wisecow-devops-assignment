#!/usr/bin/env bash
set -u
CPU_THRESHOLD="${CPU_THRESHOLD:-80}"
MEM_THRESHOLD="${MEM_THRESHOLD:-80}"
DISK_THRESHOLD="${DISK_THRESHOLD:-80}"
LOG_FILE="${LOG_FILE:-./system-health.log}"

alert() {
  local level="$1"; shift
  local message="[$(date '+%F %T')] [$level] $*"
  echo "$message" | tee -a "$LOG_FILE"
}

# Calculate CPU busy percentage from /proc/stat snapshots.
read_cpu() {
  awk '/^cpu / { idle=$5+$6; total=0; for(i=2;i<=NF;i++) total+=$i; print total, idle; exit }' /proc/stat
}
read -r total1 idle1 < <(read_cpu)
sleep 1
read -r total2 idle2 < <(read_cpu)
total_delta=$((total2-total1)); idle_delta=$((idle2-idle1))
cpu=0
if (( total_delta > 0 )); then cpu=$(( (100*(total_delta-idle_delta))/total_delta )); fi

mem=$(awk '/MemTotal:/ {t=$2} /MemAvailable:/ {a=$2} END {if(t>0) printf "%d", (100*(t-a))/t; else print 0}' /proc/meminfo)
disk=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')
processes=$(ps -e --no-headers | wc -l | tr -d ' ')

alert INFO "CPU=${cpu}% Memory=${mem}% RootDisk=${disk}% RunningProcesses=${processes}"

(( cpu > CPU_THRESHOLD )) && alert WARN "CPU usage exceeded ${CPU_THRESHOLD}%"
(( mem > MEM_THRESHOLD )) && alert WARN "Memory usage exceeded ${MEM_THRESHOLD}%"
(( disk > DISK_THRESHOLD )) && alert WARN "Disk usage exceeded ${DISK_THRESHOLD}%"
