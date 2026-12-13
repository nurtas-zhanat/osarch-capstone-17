# System & Network Architecture — Shanyrak Accounting

## 1. Network Diagram

### Mermaid Topology (GitHub Rendered)
```mermaid
flowchart TB
    subgraph LAN["Private On-Premises LAN (192.168.56.0/24) — Zero Cloud Storage"]
        direction TB
        SW["Local Gigabit Switch / Host-Only Virtual Switch"]

        subgraph Clients["12 Staff Workstations (192.168.56.101 - .112)"]
            ACC["8x Accountants"]
            AUD["2x Auditors"]
            OM["1x Office Manager"]
            MP["1x Managing Partner (Gulnara S.)"]
        end

        subgraph WinNode["Windows Node: win-1c-srv (192.168.56.10)"]
            SMB["1C Database Base & Shared Accounting Folder (SMB)"]
        end

        subgraph LnxNode["Linux Node: lnx-backup-srv (192.168.56.20)"]
            DISK1["Disk 1 (/dev/sda): Ubuntu LTS OS & Backup Scripts"]
            DISK2["Disk 2 (/dev/sdb -> /mnt/backup_disk): Daily Backups + Restore Test Dir"]
            DISK1 --> DISK2
        end

        Clients <-->|"1C / SMB (TCP 445)"| SW
        SW <-->|"Static IP: .10"| WinNode
        SW <-->|"Static IP: .20"| LnxNode
        WinNode <-.->|"ICMP Ping & Nightly SMB/Rsync Backup Pull"| LnxNode
    end
```

### ASCII Reference Diagram
```text
+-----------------------------------------------------------------------------+
|          SHANYRAK ACCOUNTING — PRIVATE ON-PREMISES LAN (NO CLOUD)           |
|                          Subnet: 192.168.56.0/24                            |
+-----------------------------------------------------------------------------+
        |                                 |                             |
        v                                 v                             v
+--------------------+         +-----------------------+     +------------------------+
| 12 Staff Desks     |         | Windows Server Node   |     | Linux Backup Node      |
| 192.168.56.101-112 |         | Host: win-1c-srv      |     | Host: lnx-backup-srv   |
| - 8 Accountants    |==SMB==> | IP:   192.168.56.10   |<--->| IP:   192.168.56.20    |
| - 2 Auditors       |  & 1C   | Role: 1C Base Host &  |Ping | Disk 1: OS (/dev/sda)  |
| - 1 Office Manager |         |       Accounting Share|  &  | Disk 2: Backup Storage |
| - 1 Partner        |         +-----------------------+Pull | (/dev/sdb -> /mnt/bkp) |
+--------------------+                                       +------------------------+
```

---

## 2. Which Machines

| Hostname | OS | IP Address | Storage Layout | Role in Architecture |
| :--- | :--- | :--- | :--- | :--- |
| `win-1c-srv` | Windows Server 2022 (or Windows 10/11 Pro in lab) | `192.168.56.10/24` | `C:` OS Disk<br>`D:\AccountingShare` Data Volume | Hosts the centralized **1C database** and **shared accounting folder** over SMB so all 12 staff members work off a dedicated server rather than an accountant's desktop. |
| `lnx-backup-srv` | Ubuntu Server 24.04 LTS | `192.168.56.20/24` | `/dev/sda`: OS (`/`)<br>`/dev/sdb`: **Second Disk** (`/mnt/backup_disk`) | Pulls automated **daily backups** from `win-1c-srv` to the second disk and runs an automated **restore test** (extracting and checksum-verifying files into `/mnt/backup_disk/restore_test`). |
| `desk-01` to `desk-12` | Windows Client Workstations | `192.168.56.101` – `192.168.56.112` | Local client SSD | Endpoints for 8 accountants, 2 auditors, 1 office manager, and 1 partner connecting to `\\192.168.56.10\AccountingShare`. |

---

## 3. Which Network

* **Subnet:** `192.168.56.0/24` (`255.255.255.0`), private RFC 1918 address space.
* **Lab Implementation:** Isolated Host-Only / Internal virtual network linking the Windows VM and Linux VM directly without routing accounting traffic over external networks.
* **Addressing Plan:**
  * `192.168.56.1` — Local LAN Gateway / Management interface (WAN cloud storage blocked).
  * `192.168.56.10` — Static IP assigned to `win-1c-srv`.
  * `192.168.56.20` — Static IP assigned to `lnx-backup-srv`.
  * `192.168.56.101–112` — Reserved DHCP/static pool for the 12 staff desks.
* **Firewall Rules:**
  * ICMP Echo Request/Reply (`ping`) permitted strictly within `192.168.56.0/24` for health monitoring.
  * SMB (`TCP 445`) permitted from `192.168.56.0/24` to `win-1c-srv` (`192.168.56.10`).
  * SSH (`TCP 22`) restricted to internal administrative access on `lnx-backup-srv`.

---

## 4. Why This Architecture

1. **Eliminates the Single-Desktop Failure Risk:** Moving the 1C database off an accountant's workstation onto a dedicated Windows host (`win-1c-srv`) prevents daily user activity, reboots, or single-PC failure from halting the firm.
2. **100% On-Premises / Zero Cloud:** Keeping all traffic inside `192.168.56.0/24` and storing backups on a physically/virtually separate local disk guarantees that sensitive financial records never touch third-party cloud providers.
3. **True Fault Isolation & Verified Recovery:** Hosting the backup job and second disk (`/dev/sdb`) on a separate Linux node (`lnx-backup-srv`) using a **pull-based** backup ensures that even if `win-1c-srv` suffers OS corruption, hardware failure, or credential compromise, the backup repository remains intact and daily restore tests prove recoverability.