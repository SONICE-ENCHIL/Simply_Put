// Simply_Put - shared configuration
// IMPORTANT: these paths intentionally match the ones used by menu.sh (the terminal panel)
// so the web panel and the terminal panel manage the SAME underlying SSH/ZiVPN accounts
// without conflicting or requiring any reinstall.

const path = require('path');

module.exports = {
  VERSION: '2.0.0',

  // Web server
  PORT: process.env.PORT || 3000,
  SESSION_SECRET: process.env.SESSION_SECRET || 'change-this-secret-in-.env',
  DOMAIN: process.env.DOMAIN || '',
  PUBLIC_PORT: process.env.PUBLIC_PORT || '',
  // Set to "true" in .env when the panel sits behind Nginx/TLS (the deploy script does this
  // automatically) so session cookies are marked Secure and Express trusts X-Forwarded-* headers.
  BEHIND_TLS_PROXY: String(process.env.BEHIND_TLS_PROXY || 'false').toLowerCase() === 'true',

  // TLS_MODE:
  //   "nginx" (default) - Nginx terminates TLS and reverse-proxies to the Node app on PORT.
  //   "node"             - the Node app itself terminates TLS using the domain's own certificate
  //                        (CERT_PATH/KEY_PATH) and listens directly on PUBLIC_PORT. No Nginx involved.
  TLS_MODE: (process.env.TLS_MODE || 'nginx').toLowerCase(),
  CERT_PATH: process.env.CERT_PATH || '',
  KEY_PATH: process.env.KEY_PATH || '',

  // Shared with menu.sh
  DB_DIR: '/etc/simplyput',
  SSH_USERS_DB: '/etc/simplyput/users.db', // format: username:password:expire_date:limit:bandwidth_gb:trial:hwid:strict:app
  BANDWIDTH_DIR: '/etc/simplyput/bandwidth', // <user>.usage files contain bytes used (maintained by menu.sh's bandwidth service)
  FF_USERS_GROUP: 'ffusers',

  ZIVPN_DIR: '/etc/zivpn',
  ZIVPN_CONFIG_FILE: '/etc/zivpn/config.json',
  ZIVPN_META_FILE: '/etc/zivpn/passwords_meta.json', // format matches menu.sh: { "password": {expires, quota_gb, created} }

  DNSTT_CONFIG_FILE: '/etc/simplyput/dnstt_info.conf',
  EDGE_CERT_INFO_FILE: '/etc/simplyput/edge_cert.conf', // written by menu.sh (EDGE_DOMAIN=...)
  EDGE_PUBLIC_HTTP_PORT: '80',
  EDGE_PUBLIC_TLS_PORT: '443',

  // Panel's own database (separate from the above - stores reseller/admin accounts & business rules)
  PANEL_DB_FILE: path.join(__dirname, 'db', 'panel.sqlite3'),

  PROTOCOLS: [
    { key: 'ssh_ws', label: 'SSH WS (WebSocket)', group: 'ssh' },
    { key: 'ssh_udp', label: 'UDP Custom', group: 'udp_custom' },
    { key: 'ssh_tls', label: 'SSH TLS (Stunnel/HAProxy)', group: 'ssh' },
    { key: 'slowdns', label: 'SSH SlowDNS', group: 'ssh' },
    { key: 'zivpn', label: 'ZiVPN UDP', group: 'zivpn' }
  ],

  // Protocol groups for dashboard sections / filtering
  PROTOCOL_GROUPS: [
    { key: 'ssh', label: 'SSH / WebSocket / TLS / SlowDNS' },
    { key: 'udp_custom', label: 'UDP Custom' },
    { key: 'zivpn', label: 'ZiVPN UDP' }
  ],

  // Bridge into the terminal panel (menu.sh) for admin-only system-level actions (protocol
  // installs, torrent blocking) that reuse the exact same tested bash logic instead of a
  // separate re-implementation. See lib/protocolManager.js.
  MENU_SCRIPT_PATH: '/usr/local/bin/menu'
};
