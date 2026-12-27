<#
.SYNOPSIS
    Idempotent Employee Onboarding Script (PowerShell -> Windows local + Linux remote via SSH)
.EXAMPLE
    .\scripts\onboard.ps1 -Username "a.omarova" -Role "accountant"
#>
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-zA-Z0-9._-]+$')]
    [string]$Username,

    [Parameter(Mandatory = $true)]
    [ValidateSet('accountant', 'auditor', 'office_manager', 'partner')]
    [string]$Role,

    [Parameter(Mandatory = $false)]
    [string]$LinuxTarget = "koldyn@192.168.56.20"
)

$ErrorActionPreference = "Stop"
$DefaultPassPlain = "Shanyrak2026!"

$RoleMap = @{
    "accountant"     = @{ WinGroup = "Shanyrak_Accountants"; LnxGroup = "shanyrak_accountants" }
    "auditor"        = @{ WinGroup = "Shanyrak_Auditors";    LnxGroup = "shanyrak_auditors" }
    "office_manager" = @{ WinGroup = "Shanyrak_Office";      LnxGroup = "shanyrak_office" }
    "partner"        = @{ WinGroup = "Shanyrak_Partners";    LnxGroup = "shanyrak_partners" }
}

$WinGroup = $RoleMap[$Role].WinGroup
$LnxGroup = $RoleMap[$Role].LnxGroup

Write-Host "=== [1/2] Provisioning '$Username' ($Role) on Windows node (local) ==="

# 1. Локальная группа по роли (идемпотентно)
if (-not (Get-LocalGroup -Name $WinGroup -ErrorAction SilentlyContinue)) {
    New-LocalGroup -Name $WinGroup -Description "Shanyrak role group: $Role" | Out-Null
    Write-Host "[Windows] Created group: $WinGroup"
} else {
    Write-Host "[Windows] Group already exists: $WinGroup"
}

# 2. Учётная запись сотрудника (идемпотентно)
if (-not (Get-LocalUser -Name $Username -ErrorAction SilentlyContinue)) {
    $SecurePass = ConvertTo-SecureString $DefaultPassPlain -AsPlainText -Force
    New-LocalUser -Name $Username -Password $SecurePass -FullName $Username -PasswordNeverExpires | Out-Null
    Write-Host "[Windows] Created user: $Username"
} else {
    Write-Host "[Windows] User already exists: $Username"
}

# 3. Добавление в группу (идемпотентно)
$CurrentMembers = Get-LocalGroupMember -Group $WinGroup -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name
if (-not ($CurrentMembers -match "\\$Username$" -or $CurrentMembers -contains $Username)) {
    Add-LocalGroupMember -Group $WinGroup -Member $Username
    Write-Host "[Windows] Added $Username to $WinGroup"
} else {
    Write-Host "[Windows] $Username already in $WinGroup"
}

# 4. Персональная рабочая папка и права NTFS (идемпотентно)
$UserDir = "C:\AccountingShare\Users\$Username"
if (-not (Test-Path -Path $UserDir)) {
    New-Item -ItemType Directory -Path $UserDir -Force | Out-Null
    Write-Host "[Windows] Created folder: $UserDir"
} else {
    Write-Host "[Windows] Folder already exists: $UserDir"
}

$Acl = Get-Acl -Path $UserDir
$AccessRule = New-Object System.Security.AccessControl.FileSystemAccessRule(
    $Username, "Modify", "ContainerInherit,ObjectInherit", "None", "Allow"
)
$Acl.SetAccessRule($AccessRule)
Set-Acl -Path $UserDir -AclObject $Acl
Write-Host "[Windows] Verified Modify permissions on $UserDir"

Write-Host "=== [2/2] Provisioning '$Username' ($Role) on Linux node ($LinuxTarget) ==="

$BashRemoteCmd = @"
set -e
if ! getent group '$LnxGroup' >/dev/null 2>&1; then
    sudo groupadd '$LnxGroup'
    echo '[Linux] Created group: $LnxGroup'
else
    echo '[Linux] Group already exists: $LnxGroup'
fi

if ! id -u '$Username' >/dev/null 2>&1; then
    sudo useradd -m -s /bin/bash -g '$LnxGroup' '$Username'
    echo '${Username}:${DefaultPassPlain}' | sudo chpasswd
    echo '[Linux] Created user: $Username'
else
    sudo usermod -aG '$LnxGroup' '$Username'
    echo '[Linux] User already exists, ensured group: $Username -> $LnxGroup'
fi

sudo mkdir -p '/srv/shanyrak/users/$Username'
sudo chown '${Username}:${LnxGroup}' '/srv/shanyrak/users/$Username'
sudo chmod 750 '/srv/shanyrak/users/$Username'
echo '[Linux] Ensured folder: /srv/shanyrak/users/$Username'
"@

$BashRemoteCmdNormalized = $BashRemoteCmd -replace "`r`n", "`n"
ssh -o BatchMode=yes -o ConnectTimeout=10 $LinuxTarget $BashRemoteCmdNormalized

Write-Host "=== Onboarding complete for '$Username' on BOTH nodes ==="# Verified on Windows node
