#!/usr/bin/env bash
# Cross-Node Hardware & OS Inventory Script -> Single CSV Report
# Collects: timestamp, hostname, ip_address, os, cpu_model, cpu_cores, ram_gb, disk_total_gb
# Usage: ./scripts/inventory.sh [Administrator@192.168.56.10] [output_csv_path]

set -euo pipefail

WIN_TARGET="${1:-koldyn@192.168.56.10}"
OUT_CSV="${2:-evidence/inventory.csv}"
TIMESTAMP="$(date -u +"%Y-%m-%dT%H:%M:%SZ")"

mkdir -p "$(dirname "$OUT_CSV")"

echo "timestamp,hostname,ip_address,os,cpu_model,cpu_cores,ram_gb,disk_total_gb" > "$OUT_CSV"

echo "[1/2] Collecting inventory from Linux node (local)..."
LNX_HOST="$(hostname)"
LNX_IP="$(ip -4 -o addr show | awk '/192\.168\.56\./ {split($4,a,"/"); print a[1]; exit}')"
if [[ -z "$LNX_IP" ]]; then
    LNX_IP="$(ip -4 -o addr show | awk '!/127\.0\.0\.1/ {split($4,a,"/"); print a[1]; exit}')"
fi
LNX_OS="$(. /etc/os-release && echo "${PRETTY_NAME}")"
LNX_CPU="$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2 | xargs || lscpu | awk -F: '/Model name/ {print $2}' | xargs)"
LNX_CORES="$(nproc)"
LNX_RAM_GB="$(awk '/MemTotal/ {printf "%.2f", $2/1024/1024}' /proc/meminfo)"
LNX_DISK_GB="$(lsblk -b -d -n -o SIZE,TYPE | awk '$2=="disk" {sum+=$1} END {printf "%.2f", sum/1024/1024/1024}')"

echo "\"${TIMESTAMP}\",\"${LNX_HOST}\",\"${LNX_IP}\",\"${LNX_OS}\",\"${LNX_CPU}\",${LNX_CORES},${LNX_RAM_GB},${LNX_DISK_GB}" >> "$OUT_CSV"

echo "[2/2] Collecting inventory from Windows node ($WIN_TARGET)..."
PS_INV_CMD='
$os = Get-CimInstance Win32_OperatingSystem
$cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
$cs = Get-CimInstance Win32_ComputerSystem
$disks = Get-CimInstance Win32_DiskDrive | Measure-Object -Property Size -Sum
$ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -like "192.168.56.*" } | Select-Object -First 1).IPAddress
if (-not $ip) {
    $ip = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notmatch "Loopback" } | Select-Object -First 1).IPAddress
}

$hostName = $env:COMPUTERNAME
$osName = $os.Caption.Trim() + " (" + $os.Version + ")"
$cpuName = $cpu.Name.Trim()
$cores = $cpu.NumberOfLogicalProcessors
$ramGb = [math]::Round($cs.TotalPhysicalMemory / 1GB, 2)
$diskGb = [math]::Round($disks.Sum / 1GB, 2)

Write-Output ("`"{0}`",`"{1}`",`"{2}`",`"{3}`",`"{4}`",{5},{6},{7}" -f "'$TIMESTAMP'", $hostName, $ip, $osName, $cpuName, $cores, $ramGb, $diskGb)
'

WIN_ROW="$(ssh -o BatchMode=yes -o ConnectTimeout=10 "$WIN_TARGET" "powershell -NoProfile -NonInteractive -Command \"$PS_INV_CMD\"" | tr -d '\r')"
echo "$WIN_ROW" >> "$OUT_CSV"

echo "Inventory saved successfully to $OUT_CSV:"
cat "$OUT_CSV"
