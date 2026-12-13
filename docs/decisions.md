# Architectural Decision Records (ADR)

## ADR-01: Hybrid Windows + Linux Two-Node Split for 1C Hosting and Backup Automation

* **Considered:**
  1. **Single Windows Server with two local disks:** Host 1C, SMB shares, and the backup disk on one Windows machine.
  2. **All-Linux environment:** Host file shares via Samba and 1C on Linux across two Linux nodes.
  3. **Hybrid Windows + Linux architecture:** Windows node (`win-1c-srv`) for 1C & native SMB/NTFS sharing, paired with a Linux node (`lnx-backup-srv`) mounting the second disk for automated backups and restore verification.
* **Chose:** Option 3 — Hybrid Windows (`win-1c-srv`) + Linux (`lnx-backup-srv`) split.
* **Why:** 1C:Enterprise and Windows client workstations integrate natively with Windows SMB and NTFS ACLs (needed to separate permissions between accountants, read-only auditors, office manager, and partner). Meanwhile, Linux provides reliable, lightweight native tooling (`cron` / `systemd` timers, `cifs-utils`, `rsync`, `tar`, `sha256sum`) for automated nightly pull backups and scripted restore tests on a separate failure domain. If the Windows host dies, the backups survive on an independent machine and second disk.
* **Cost:**
  * **Financial:** 1x Windows Server license (or Windows Pro for small file/1C base limits); $0 OS licensing cost for Ubuntu Server LTS.
  * **Operational:** Team must maintain basic administrative runbooks for two operating systems instead of one.

---

## ADR-02: Pull-Based Daily Backup to a Dedicated Second Disk on Linux (Zero Cloud)

* **Considered:**
  1. **Encrypted Cloud Object Storage (AWS S3 / Backblaze B2):** Off-site automated daily backups over HTTPS.
  2. **Push Backup from Windows to a Mapped Network Drive:** Windows Task Scheduler pushes copies to a permanently writable share on the backup disk.
  3. **Pull Backup Initiated by Linux to a Local Second Disk (`/dev/sdb`):** Linux mounts the Windows accounting share read-only using a dedicated backup service account, writes compressed/checksummed daily snapshots to `/mnt/backup_disk` (`/dev/sdb`), and executes an automated restore test into `/mnt/backup_disk/restore_test`.
* **Chose:** Option 3 — Pull-based backup to a dedicated second disk (`/dev/sdb`) on `lnx-backup-srv` with an automated restore test.
* **Why:** Option 1 violates the managing partner's strict non-negotiable requirement (*"Nothing goes to the cloud — the tax office would not like it"*). Option 2 exposes the backup target to accidental deletion or ransomware encryption if a Windows client or server account is compromised. With Option 3, the Windows side has zero write access to `/mnt/backup_disk`, and the automated restore test verifies every day that archives can actually be unpacked and read cleanly before marking the backup successful.
* **Cost:**
  * **Financial:** Hardware cost of one additional 2 TB Enterprise SSD/HDD (`~$90–$140`, $0 in virtualized lab environment); $0 recurring monthly fees.
  * **Operational:** Local second-disk storage does not protect against a physical office fire/flood without rotating an offline external drive, and daily restore testing consumes extra disk I/O for 5–10 minutes nightly.

---

## ADR-03: Isolated Private Static LAN (`192.168.56.0/24`) Without Cloud Egress

* **Considered:**
  1. **Flat Office Wi-Fi with DHCP everywhere:** Keep servers and personal laptops on the default router DHCP network with full internet access.
  2. **Isolated On-Premises Wired/Host-Only LAN (`192.168.56.0/24`) with Static Server IPs:** Place `win-1c-srv` (`.10`) and `lnx-backup-srv` (`.20`) on static addresses inside a dedicated local subnet with outbound cloud storage traffic blocked.
* **Chose:** Option 2 — Isolated private LAN (`192.168.56.0/24`) with static server IPs.
* **Why:** Dynamic DHCP addressing breaks mapped 1C database paths (`\\192.168.56.10\AccountingShare`) whenever DHCP leases renew after a power outage. Isolating the accounting subnet from cloud egress enforces technical compliance against accidental cloud syncing (e.g., OneDrive/Dropbox on personal laptops) while keeping LAN latency low (<1 ms) for 1C file-mode locks across 12 concurrent users.
* **Cost:**
  * **Financial:** 1x 24-port Gigabit managed switch (`~$100–$150` in production; $0 using VirtualBox/VMware Host-Only networking in lab).
  * **Operational:** Static IP allocations and firewall rules must be documented and maintained manually by the team rather than relying on plug-and-play consumer Wi-Fi.