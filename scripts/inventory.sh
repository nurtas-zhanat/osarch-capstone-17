#!/usr/bin/env bash
# Cross-Node Hardware & OS Inventory Script -> Single CSV Report
# Usage: ./scripts/inventory.sh [koldyn@192.168.56.10] [evidence/inventory.csv]

set -euo pipefail

WIN_TARGET="${1:-koldyn@192.168.56.10}"
OUT_CSV="${2:-evidence/inventory.csv}"
TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
SSH_KEY="${REAL_HOME}/.ssh/id_ed25519"

mkdir -p "$(dirname "$OUT_CSV")"

echo "timestamp,hostname,ip_address,os,cpu_model,cpu_cores,ram_gb,disk_total_gb" > "$OUT_CSV"

echo "[1/2] Collecting inventory from Linux node (local)..."
LNX_HOST="$(hostname)"
LNX_IP="$(ip -4 -o addr show | awk '/192\.168\.(56|122)\./ {split($4,a,"/"); print a[1]; exit}')"
if [[ -z "$LNX_IP" ]]; then
    LNX_IP="$(ip -4 -o addr show | awk '!/127.0.0.1/ {split($4,a,"/"); print a[1]; exit}')"
fi
LNX_OS="$(. /etc/os-release && echo "${PRETTY_NAME}")"
LNX_CPU="$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs || lscpu | awk -F: '/Model name/ {print $2}' | xargs)"
LNX_CORES="$(nproc)"
LNX_RAM_GB="$(awk '/MemTotal/ {printf "%.2f", $2/1024/1024}' /proc/meminfo)"
LNX_DISK_GB="$(lsblk -b -d -n -o SIZE,TYPE | awk '$2=="disk" {sum+=$1} END {printf "%.2f", sum/1024/1024/1024}')"

echo "\"${TIMESTAMP}\",\"${LNX_HOST}\",\"${LNX_IP}\",\"${LNX_OS}\",\"${LNX_CPU}\",${LNX_CORES},${LNX_RAM_GB},${LNX_DISK_GB}" >> "$OUT_CSV"

echo "[2/2] Collecting inventory from Windows node ($WIN_TARGET)..."

PS_SCRIPT="
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
\$ProgressPreference = 'SilentlyContinue'
\$os = Get-CimInstance Win32_OperatingSystem
\$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
\$cs = Get-CimInstance Win32_ComputerSystem
\$disks = Get-CimInstance Win32_DiskDrive | Measure-Object -Property Size -Sum
\$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { \$_.IPAddress -like '192.168.56.*' } | Select-Object -First 1).IPAddress
if (-not \$ip) {
    \$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { \$_.InterfaceAlias -notmatch 'Loopback' } | Select-Object -First 1).IPAddress
}
\$hostName = \$env:COMPUTERNAME
\$osName = (\$os.Caption -replace '\"','').Trim() + ' (' + \$os.Version + ')'
\$cpuName = (\$cpu.Name -replace '\"','').Trim()
\$cores = \$cpu.NumberOfLogicalProcessors
\$ramGb = [math]::Round(\$cs.TotalPhysicalMemory / 1GB, 2).ToString([System.Globalization.CultureInfo]::InvariantCulture)
\$diskGb = [math]::Round(\$disks.Sum / 1GB, 2).ToString([System.Globalization.CultureInfo]::InvariantCulture)
Write-Output ('CSV_ROW:\"{0}\",\"{1}\",\"{2}\",\"{3}\",\"{4}\",{5},{6},{7}' -f '${TIMESTAMP}', \$hostName, \$ip, \$osName, \$cpuName, \$cores, \$ramGb, \$diskGb)
"

ENCODED_PS="$(printf '%s' "$PS_SCRIPT" | iconv -f UTF-8 -t UTF-16LE | base64 -w 0)"

SSH_OPTS=(-o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=15)
if [[ -f "$SSH_KEY" ]]; then
    SSH_OPTS+=(-i "$SSH_KEY")
fi

RAW_OUT="$(ssh "${SSH_OPTS[@]}" "$WIN_TARGET" "powershell -NoProfile -NonInteractive -EncodedCommand $ENCODED_PS" | tr -d '\r')"
WIN_ROW="$(printf '%s\n' "$RAW_OUT" | sed -n 's/^CSV_ROW://p' | tail -n 1)"

if [[ -z "$WIN_ROW" ]]; then
    echo "Error: Failed to parse Windows inventory row. Raw output was:" >&2
    echo "$RAW_OUT" >&2
    exit 1
fi

echo "$WIN_ROW" >> "$OUT_CSV"

echo "Done! Saved to $OUT_CSV:"
cat "$OUT_CSV"
