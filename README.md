<div align="center">

<img src="https://img.shields.io/badge/Simply_Put-v1.0.0-7C3AED?style=for-the-badge&logo=shield" alt="Simply_Put" />

# Simply_Put

**Terminal-first VPS tunneling manager. Real provisioning. Clean menus. Optional browser control.**

<img src="https://img.shields.io/badge/platform-linux-lightgrey?style=flat-square" alt="Linux" />
<img src="https://img.shields.io/badge/shell-bash-yellow?style=flat-square&logo=gnu-bash" alt="Bash" />
<img src="https://img.shields.io/badge/panel-node.js-green?style=flat-square&logo=node.js" alt="Node.js" />
<img src="https://img.shields.io/badge/database-sqlite-blue?style=flat-square&logo=sqlite" alt="SQLite" />

</div>

---

## What it actually does

`Simply_Put` is a **single-node, root-level VPS toolkit** for deploying tunnel services and managing the accounts that use them.

It gives you one fast terminal menu to:

- Create, edit, renew, lock, unlock, delete, and inspect tunnel users
- Deploy and remove SSH, UDP, VPN, proxy, DNS-tunnel, and web-panel services
- Enforce expiry, bandwidth quota, connection limits, HWID locks, and UDP anti-sharing
- Generate client configs and dynamic SSH login banners
- Back up and restore the whole user-data directory
- Optionally install a browser-based admin/reseller panel that manages **the same files**

It is **not** a remote fleet controller. It runs on the VPS itself. If you can SSH into the box, `menu` is your control room.

---

## Highlights

| Area | What you get |
|---|---|
| **One-command install** | Downloads `menu.sh`, applies a validated SSH config, runs first-time setup, and leaves you at `menu`. |
| **User lifecycle** | Create, edit, renew, lock, unlock, delete, list, details, trials, backup, restore, expired cleanup. |
| **Protocol deployment** | SSH, Dropbear, WS-SSH, BadVPN/UDPGW, UDP Custom, ZiVPN, DNSTT, Falcon Proxy, OpenVPN, WireGuard, Hysteria V2, Shadowsocks, SOCKS5, Stunnel, X-UI / 3X-UI. |
| **Quota & limits** | MB/GB or unlimited bandwidth, per-account connection limits, expiry enforcement, and background limiter service. |
| **Safety tools** | HWID lock, UDP anti-sharing, content filtering, domain/TLS management, and rollback-aware SSH changes. |
| **Web panel** | Admin, resellers, direct non-reseller users, SSH/UDP Custom/ZiVPN managers, and a `simplyput` maintenance CLI. |
| **Shared state** | Terminal and web panel read/write the same `/etc/simplyput` and `/etc/zivpn` data. No duplicate account database. |

---

## Quick start

> **Root required.** This script installs system services and edits SSH configuration.

```bash
bash <(curl -Ls https://raw.githubusercontent.com/SONICE-ENCHIL/Simply_Put/main/install.sh)
menu
```

The installer:

1. Downloads `menu.sh` to `/usr/local/bin/menu`
2. Backs up `/etc/ssh/sshd_config`
3. Applies the shipped `ssh` template
4. Validates SSH config with `sshd -t` and rolls back on failure
5. Runs first-time setup and starts background services

### Update

From the terminal menu:

```text
06 → System & Server → Update Script
```

### Uninstall

From the main menu:

```text
99 → Uninstall Script
```

Uninstall removes the managed services and menu binary, but first backs up the user database to `/etc/.simplyput-db-backup`.

### Install from a fork

Override the source without editing the script:

```bash
FF_REPO_HOST=github \
FF_REPO_OWNER=your-user \
FF_REPO_NAME=your-fork \
FF_REPO_BRANCH=main \
bash <(curl -Ls https://raw.githubusercontent.com/your-user/your-fork/main/install.sh)
```

---

## Menu map

```text
┌──────────────────────────────────────────────┐
│  Simply_Put | Premium Edition V1.0.0         │
├──────────────────────────────────────────────┤
│  01  👤 USERS CONTROL             ▸          │
│  02  🔌 PROTOCOLS & SERVICES       ▸          │
│  03  📊 MONITORING & TRAFFIC       ▸          │
│  04  🎨 ACCESS & CONTENT           ▸          │
│  05  🌐 NETWORK & PORTS            ▸          │
│  06  ⚙️ SYSTEM & SERVER            ▸          │
│  07  🤖 INTEGRATIONS               ▸          │
│  99  🔥 Uninstall Script                      │
│   0  ⇦ Exit                                  │
└──────────────────────────────────────────────┘
```

| Menu | What lives inside |
|---|---|
| **01 Users Control** | Create, delete, renew, lock, unlock, edit, list, user details, trials, backup, restore, cleanup expired |
| **02 Protocols & Services** | Install/uninstall protocols, ON/OFF service control, Dropbear menu, recover Xray / X-UI |
| **03 Monitoring & Traffic** | Live connection monitor, bandwidth monitor, speedtest |
| **04 Access & Content** | Client configs, domain config, SSH banners, content filter, Telegram bot |
| **05 Network & Ports** | BadVPN/UDPGW, UDP anti-sharing, internal Nginx proxy, reconfigure edge stack, exclude ports |
| **06 System & Server** | Update script, VPS info, reboot, root password, auto-reboot, DNS changer, NTP/timezone |
| **07 Integrations** | Web panel, GCP VLESS manager, V2Ray/X-UI, HTTP Injector, REST API |

---

## Protocol stack

Services are installed and removed individually from **02 → Protocols & Services**.

| Group | Services |
|---|---|
| **SSH access** | OpenSSH accounts, Dropbear, WS-SSH, Stunnel |
| **UDP tunnels** | BadVPN/UDPGW, UDP Custom, ZiVPN UDP |
| **VPN / proxy** | OpenVPN, WireGuard, Hysteria V2, Shadowsocks, SOCKS5 |
| **DNS / web** | DNSTT / SlowDNS, Falcon Proxy, internal Nginx edge proxy, X-UI / 3X-UI |

Default ports used by the stack include `22` SSH, `5667` ZiVPN, `36712` UDP Custom, `7300` BadVPN, `53` DNSTT, `109/143` Dropbear, and internal Nginx ports `8880/8443`. Public edge TLS is handled on `80/443`.

---

## User accounts

Accounts are stored in `/etc/simplyput/users.db` with this record shape:

```text
username:password:expiry_date:connection_limit:bandwidth_gb:trial:hwid:strict:app
```

`app` distinguishes SSH/HTTP-tunnel accounts from ZiVPN accounts.

When creating or editing a user you can set:

- Username and password
- Expiry duration — days, hours, minutes, or seconds
- Connection limit — `0` means unlimited
- Bandwidth quota in MB/GB — `0` means unlimited
- App type — SSH/HTTP or ZiVPN
- Optional HWID and strict mode

Additional account tools:

- Short-lived **trial accounts** with scheduled cleanup
- Dynamic per-user SSH banners
- User detail view and config generation
- Bulk multi-select delete/lock/unlock/renew
- Archive backup/restore of the entire user-data directory

---

## Enforcement that runs in the background

| Feature | How it behaves |
|---|---|
| **Limiter service** | Checks expiry, quota exhaustion, and SSH connection counts, then locks or kills sessions as needed. |
| **Bandwidth tracking** | Writes real byte counts to `/etc/simplyput/bandwidth/<user>.usage`. |
| **HWID lock** | Reactive and best-effort. It reads protocol logs for device tokens and can block or allow on mismatch. Protocols that do not emit tokens cannot be verified. |
| **UDP anti-sharing** | Heuristic source-IP limiter for UDP Custom. Actions are `warn`, `lock`, or `drop`; it depends on parseable auth logs and accounts for NAT/IP rotation. |
| **Trial cleanup** | Uses `at` plus the limiter as a safety net to remove expired trial accounts. |

Be honest about UDP: udp-custom, ZiVPN, and BadVPN run as root, so UID-based firewall rules affect new authentication rather than a single already-established UDP session. Connection limiting is strongest on SSH.

---

## Web panel

Install it from **07 → Integrations → Web Panel**, or deploy `web-panel/` manually.

The panel is a Node.js/Express + EJS + SQLite interface with:

- Single admin account
- Resellers with user limits, quotas, allowed protocols, and expiry dates
- Admin direct, non-reseller users shown separately
- SSH Manager, UDP Custom Manager, and ZiVPN Manager pages
- UDP Custom (`ssh_udp`) and ZiVPN (`zivpn`) are separate protocols and separate managers
- Create/edit/lock/unlock/reset/delete/password/connection-info actions
- ZiVPN username + password creation and sync with `/etc/zivpn`
- Cascading reseller expiry/lock enforcement every 2 minutes
- TLS modes: Nginx reverse proxy or direct Node HTTPS

It installs to `/opt/simplyput/web-panel`, runs as `simplyput.service`, and exposes a maintenance command:

```bash
simplyput status
simplyput credentials
simplyput logs
simplyput restart
simplyput update
simplyput domain
simplyput port
simplyput tls-mode
simplyput admin-user
simplyput admin-pass
simplyput secret
simplyput backup
simplyput restore
simplyput uninstall
```

The public panel port is chosen during install. Keep the internal Node port private and serve the panel over HTTPS.

---

## Shared data layout

The terminal menu and web panel are two views over the same operational state.

| Path | Purpose |
|---|---|
| `/etc/simplyput/users.db` | Main SSH/ZiVPN account records |
| `/etc/simplyput/bandwidth/<user>.usage` | Byte counters per SSH user |
| `/etc/simplyput/trials/` | Trial expiry markers |
| `/etc/simplyput/banners/` | Dynamic per-user SSH banners |
| `/etc/simplyput/hwid_allowed.db` | HWID mirror used by the enforcer |
| `/etc/simplyput/hwid_policy` | HWID policy — `block` or `allow` |
| `/etc/simplyput/udp_share.*` | UDP anti-share state, health, action, locks |
| `/etc/zivpn/config.json` | ZiVPN auth passwords and listener config |
| `/etc/zivpn/passwords_meta.json` | ZiVPN password metadata |
| `/etc/simplyput/ssl/` | Shared TLS material for the edge stack |
| `/usr/local/bin/menu` | Terminal manager |
| `/usr/local/bin/simplyput` | Web-panel maintenance CLI |
| `/opt/simplyput/web-panel` | Web-panel source |
| `/etc/systemd/system/simplyput.service` | Web-panel service |

Managed SSH accounts are placed in the `ffusers` group.

---

## Migration & recovery

First-time setup can import older FirewallFalcon/skylartech layouts into `/etc/simplyput`.

For a manual skylartech import:

```bash
sudo bash migrate-skylartech-to-simplyput.sh
```

It:

- Backs up the current `/etc/simplyput` first
- Copies users, bandwidth, trials, HWID/ZiVPN locks, banners, SSL, and DNSTT data
- Disables stale skylartech limiter/bandwidth/HWID services
- Rebuilds the SSH banner drop-in
- Validates SSH config before reload
- Never deletes `/etc/skylartech`

User-data backups are also available from **01 → Users Control → More Users → Backup Users**.

---

## Know the tradeoffs

This is infrastructure tooling that runs as root. A few things are intentionally explicit:

- **Root is required** for installer, menu actions, and web-panel provisioning.
- **SSH config is replaced** by the bundled `ssh` template during install; review it before running on a customized server.
- **Updates come from raw GitHub** by default; use `FF_REPO_*` overrides for forks or private mirrors.
- **HWID is best-effort**, not a cryptographic device guarantee.
- **UDP anti-sharing is heuristic**, not per-user port isolation.
- **ZiVPN quota is reserved allocation/accounting**, not byte-accurate per-password metering, because the ZiVPN binary has no per-password traffic API.
- **DNSTT install changes DNS behavior** — it needs UDP 53 free and may disable `systemd-resolved`.
- **Expose only the panel HTTPS port**; do not publish the internal Node port.
- **Use a strong session secret** and rotate it with `simplyput secret` if needed.

---

## Repository layout

```text
.
├── install.sh                      Bootstrap installer
├── menu.sh                         Terminal manager — the main system
├── ssh                             sshd_config template used by install.sh
├── udp/                            UDP Custom binaries
├── migrate-skylartech-to-simplyput.sh
└── web-panel/                      Optional admin/reseller browser panel
    ├── config.js                   Shared paths and protocol definitions
    ├── server.js                   Express server
    ├── routes/                     Auth, admin, reseller routes
    ├── lib/                        System, ZiVPN, quota, audit, bridge helpers
    ├── cron/enforcement.js         Cascading lock/expiry jobs
    ├── views/                      EJS dashboards and managers
    └── deploy/                     Installer, CLI, systemd/Nginx templates
```

---

## The short version

**One VPS. One root menu. Real tunnel accounts. Optional browser control. Shared state. No mystery.**

Fast where it matters, explicit where it is dangerous, and readable enough to audit.
