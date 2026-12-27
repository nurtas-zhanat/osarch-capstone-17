#!/usr/bin/env bash
# Idempotent Employee Onboarding Script (Bash -> Linux local + Windows remote via SSH)
# Usage: sudo ./scripts/onboard.sh <username> <role> [windows_admin@192.168.56.10]
# Roles: accountant | auditor | office_manager | partner

set -euo pipefail

USERNAME="${1:-}"
ROLE="${2:-}"
WIN_TARGET="${3:-koldyn@192.168.56.10}"
DEFAULT_PASS="Shanyrak2026!"

if [[ -z "$USERNAME" || -z "$ROLE" ]]; then
    echo "Usage: $0 <username> <accountant|auditor|office_manager|partner> [win_user@win_ip]"
    exit 1
fi

case "$ROLE" in
    accountant)     LNX_GROUP="shanyrak_accountants"; WIN_GROUP="Shanyrak_Accountants" ;;
    auditor)        LNX_GROUP="shanyrak_auditors";    WIN_GROUP="Shanyrak_Auditors" ;;
    office_manager) LNX_GROUP="shanyrak_office";      WIN_GROUP="Shanyrak_Office" ;;
    partner)        LNX_GROUP="shanyrak_partners";    WIN_GROUP="Shanyrak_Partners" ;;
    *)
        echo "Error: Invalid role '$ROLE'. Allowed: accountant, auditor, office_manager, partner."
        exit 1
        ;;
esac

echo "=== [1/2] Provisioning '$USERNAME' ($ROLE) on Linux node (local) ==="

# 1. Группа роли (идемпотентно)
if ! getent group "$LNX_GROUP" >/dev/null 2>&1; then
    groupadd "$LNX_GROUP"
    echo "[Linux] Created group: $LNX_GROUP"
else
    echo "[Linux] Group already exists: $LNX_GROUP"
fi

# 2. Пользователь (идемпотентно)
if ! id -u "$USERNAME" >/dev/null 2>&1; then
    useradd -m -s /bin/bash -g "$LNX_GROUP" "$USERNAME"
    echo "${USERNAME}:${DEFAULT_PASS}" | chpasswd
    echo "[Linux] Created user: $USERNAME"
else
    usermod -aG "$LNX_GROUP" "$USERNAME"
    echo "[Linux] User already exists, ensured group membership: $USERNAME -> $LNX_GROUP"
fi

# 3. Рабочая папка сотрудника (идемпотентно)
USER_DIR="/srv/shanyrak/users/${USERNAME}"
mkdir -p "$USER_DIR"
chown "${USERNAME}:${LNX_GROUP}" "$USER_DIR"
chmod 750 "$USER_DIR"
echo "[Linux] Ensured workspace folder: $USER_DIR"

echo "=== [2/2] Provisioning '$USERNAME' ($ROLE) on Windows node ($WIN_TARGET) ==="

PS_REMOTE_CMD="
\$ErrorActionPreference = 'Stop'
\$u = '$USERNAME'
\$g = '$WIN_GROUP'
\$p = ConvertTo-SecureString '$DEFAULT_PASS' -AsPlainText -Force

if (-not (Get-LocalGroup -Name \$g -ErrorAction SilentlyContinue)) {
    New-LocalGroup -Name \$g -Description 'Shanyrak Accounting Role Group' | Out-Null
    Write-Output \"[Windows] Created group: \$g\"
} else {
    Write-Output \"[Windows] Group already exists: \$g\"
}

if (-not (Get-LocalUser -Name \$u -ErrorAction SilentlyContinue)) {
    New-LocalUser -Name \$u -Password \$p -FullName \$u -PasswordNeverExpires | Out-Null
    Write-Output \"[Windows] Created user: \$u\"
} else {
    Write-Output \"[Windows] User already exists: \$u\"
}

\$members = Get-LocalGroupMember -Group \$g -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
if (-not (\$members -match \"\\\\\$u\$\" -or \$members -contains \$u)) {
    Add-LocalGroupMember -Group \$g -Member \$u
    Write-Output \"[Windows] Added \$u to group \$g\"
} else {
    Write-Output \"[Windows] \$u is already a member of \$g\"
}

\$dir = \"C:\\AccountingShare\\Users\\\$u\"
if (-not (Test-Path -Path \$dir)) {
    New-Item -ItemType Directory -Path \$dir -Force | Out-Null
    Write-Output \"[Windows] Created folder: \$dir\"
} else {
    Write-Output \"[Windows] Folder already exists: \$dir\"
}

\$acl = Get-Acl \$dir
\$rule = New-Object System.Security.AccessControl.FileSystemAccessRule(\$u, 'Modify', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
\$acl.SetAccessRule(\$rule)
Set-Acl -Path \$dir -AclObject \$acl
Write-Output \"[Windows] Verified Modify ACL on \$dir\"
"

REAL_USER="${SUDO_USER:-$USER}"
REAL_HOME="$(getent passwd "$REAL_USER" | cut -d: -f6)"
ssh -i "${REAL_HOME}/.ssh/id_ed25519" -o StrictHostKeyChecking=accept-new -o BatchMode=yes -o ConnectTimeout=10 "$WIN_TARGET" "powershell -NoProfile -NonInteractive -Command \"$PS_REMOTE_CMD\""

echo "=== Onboarding complete for '$USERNAME' on BOTH nodes ==="
