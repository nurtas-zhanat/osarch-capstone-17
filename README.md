# Shanyrak Accounting — On-Premises Infrastructure

## Team Information
* **Team Number:** 17
* **Variant:** Variant 1 — Shanyrak Accounting
* **Client Contact:** Gulnara S., Managing Partner (12 staff: 8 accountants, 2 auditors, 1 office manager, 1 partner)

## Team Members & Responsibilities

| Team Member | Role | Responsibilities |
| :--- | :--- | :--- |
| **Serikbaeva Aisulu** | Windows & 1C Host Lead | Windows node deployment, SMB shared accounting folder setup, 1C database directory hosting, role-based access permissions, and Windows Firewall rules. |
| **Ibraeva Nursaya** |  Network, Security & Docs Lead | Private LAN subnetting, zero-cloud network isolation, cross-node connectivity testing (`evidence/`), architecture diagrams, decision records, and operational runbooks. |
| **Zhanat Nurtas** | Linux Storage & Backup Lead | Linux node deployment, secondary backup disk partitioning/mounting, automated daily backup script, and automated restore-test verification script. |

## Problem Statement & Scope
Shanyrak Accounting currently operates on personal laptops while the mission-critical 1C database resides on a single accountant's desktop with ad-hoc manual backups. 

Our infrastructure design provides:
1. **Centralized Local Access:** All 12 staff members connect from their desks over a dedicated private LAN to a centralized 1C base and shared accounting folder.
2. **Hardware Failure Resilience:** Eliminates the single-desktop failure risk by separating the primary Windows host from a dedicated Linux backup node with a mounted second disk.
3. **Strict Zero-Cloud Compliance:** All data, file transfers, backups, and restore tests remain 100% on-premises with zero cloud storage dependencies to satisfy tax compliance requirements.
4. **Verified Daily Backups:** Automated daily backups of the shared accounting folder to a second disk paired with an automated restore integrity check.

## Repository Structure
* `README.md` — Project overview, variant summary, and team role allocation.
* `docs/architecture.md` — Network diagram, machine specifications, IP plan, and architectural rationale.
* `docs/decisions.md` — Architectural Decision Records (considered, chose, why, cost).
* `scripts/` — Automation scripts for SMB share provisioning, daily backups, and restore verification.
* `runbooks/` — Step-by-step operational and disaster recovery procedures.
* `evidence/` — Verification outputs and screenshots (Milestone 1: mutual Windows ↔ Linux ICMP ping).

## Automation Scripts & Shell Rationale (Bash vs. PowerShell)

| Script | Shell | Purpose | Why Assigned to This Shell |
| :--- | :--- | :--- | :--- |
| `scripts/onboard.ps1` | **PowerShell** | One-command idempotent employee onboarding initiated from `win-1c-srv` (`.\scripts\onboard.ps1 -Username <user> -Role <role>`). | Windows is the primary identity and SMB file-share host for 1C; PowerShell provides native object-based cmdlets (`Get-LocalUser`, `New-LocalGroup`, `Get-Acl` / `Set-Acl`) for NTFS permission management while triggering Linux onboarding via SSH. |
| `scripts/onboard.sh` | **Bash** | One-command idempotent employee onboarding initiated from `lnx-backup-srv` (`./scripts/onboard.sh <user> <role>`). | Uses native POSIX `getent`, `useradd`, `usermod`, and `chmod` on Linux, then invokes Windows OpenSSH remotely so Linux-side admins can onboard staff across both nodes in one step. |
| `scripts/inventory.sh` | **Bash** | Cross-node hardware & OS audit exporting CPU, RAM, disk, and OS of every machine into `evidence/inventory.csv`. | Linux text-processing tools (`awk`, `nproc`, `lsblk`, `/proc/meminfo`) combined with SSH remote querying of Windows CIM (`Get-CimInstance`) produce clean, cron-friendly CSV reports without external dependencies. |
