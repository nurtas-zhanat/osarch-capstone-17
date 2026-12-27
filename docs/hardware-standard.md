# Hardware Purchasing Standard - Shanyrak Accounting

**Staff:** 12 (8 accountants, 2 auditors, 1 office manager, 1 managing partner)  
**Constraint:** all data stays on premises, no cloud storage  
**Prices:** KZT, online listings found on 2026-12-27. Listings change; a supplier quote is needed before ordering.

## 1. Workstations by role

| Role | Qty | Model | Unit price, KZT | Source | Why |
|---|:-:|---|--:|---|---|
| Accountants, office manager | 9 | HP ProDesk 2 Tower G1i (i5-14400, 16 GB, 512 GB SSD, Win 11 Pro) | 552,962 | [alfa.kz](https://alfa.kz/pc/computers/intel/core_i5/hp/8585986) | Fixed desks, wired LAN, data stays in the office |
| Their monitors | 9 | Samsung Essential S3 24" LS24D304GAIXCI (IPS, FHD) | 51,253 | [alfa.kz](https://alfa.kz/peripherals/monitors/samsung/essential_s3/8551103) | Enough for 1C and spreadsheets |
| Auditors | 2 | Lenovo ThinkBook 16 G9 AHP 21UT00AFKJ (Ryzen 5 220, 16 GB, 512 GB) | 486,707 | [alfa.kz](https://alfa.kz/pc/notebooks/noutbuk/lenovo/thinkbook_16_g9_ahp/8695942) | Portable for work with client documents, 16" screen |
| Managing partner | 1 | Lenovo ThinkBook 16 G9 AHP 21UT00AGKJ (Ryzen 7 250, 16 GB, 512 GB) | 537,260 | [alfa.kz](https://alfa.kz/pc/notebooks/noutbuk/lenovo/thinkbook_16_g9_ahp/8683564) | Portable, faster CPU for reviewing large reports |

The laptop models are listed with Windows 11 Home. Company policy needs Windows 11 Pro, so an upgrade licence must be added for 3 laptops (not priced here).

## 2. Servers, backup disks, network, power

| Item | Qty | Model | Unit price, KZT | Source | Why |
|---|:-:|---|--:|---|---|
| `win-1c-srv` | 1 | HPE ProLiant ML30 Gen11 (Xeon 6325P, 32 GB ECC, 2*480 GB SSD) | 3,198,080 | [alfa.kz](https://alfa.kz/other/servers/all/all/8696461) | ECC memory and mirrored disks for the 1C base |
| `lnx-backup-srv` | 1 | HP ProDesk 2 Tower G1i, no OS (Ubuntu Server 24.04 LTS) | 518,230 | [ctech.kz](https://ctech.kz/p128273216-b70vpat-kompyuter-prodesk.html) | Separate machine for backups, free OS |
| Backup disk + cold spare | 2 | WD Red Plus 4 TB (CMR) | 125,120 | [e-katalog.kz](https://e-katalog.kz/WD-WD40EFZZ.htm) | Second disk for daily backup and restore test |
| Switch | 1 | TP-Link TL-SG1024DE, 24-port Gigabit, Easy Smart managed | 69,425 | [alfa.kz](https://alfa.kz/network/switches/tp_link/7997519) | 12 desks and 2 servers, managed as ADR-03 requires |
| UPS | 2 | APC BVX2200LI-GR, 2200 VA | 122,599 | [alfa.kz](https://alfa.kz/peripherals/ups/ibp/apc/8399297) | Clean shutdown on power cuts |

## 3. Budget

| Category | KZT |
|---|--:|
| Workstations (12 users) | 6,948,609 |
| Servers and backup disks | 3,966,550 |
| Switch and UPS | 314,623 |
| **Total** | **11,229,782** |
| **Phase 1: servers, disks, switch, UPS** | **4,281,173** |

Not included: Windows Server licence, Windows 11 Pro upgrades, cabling, 1C licences, delivery.

**Phasing:** buy Phase 1 first to remove the single-desktop risk, then replace personal laptops.

**Before ordering:** confirm the backup tower has a free 3.5" bay and SATA power for the HDD.
