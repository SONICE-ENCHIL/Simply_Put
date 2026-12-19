#!/bin/bash
# Simply_Put - Web Panel deployment script
#
# Fully interactive: asks for domain, TLS mode, admin username/password,
# ports, and session secret. Values can also be passed as flags:
#
#   sudo bash deploy/install.sh \
#     --domain panel.example.com --tls-mode nginx --port 2045 --app-port 3000 \
#     --admin-user admin --admin-pass 'S3cur3Pass!' --secret "$(openssl rand -hex 32)"
#
set -e

if [[ $EUID -ne 0 ]]; then
  echo "Error: This script must be run as root (sudo)." 1>&2
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=./lib-tls.sh
source "$PROJECT_DIR/deploy/lib-tls.sh"

# When piped (e.g. curl | bash), stdin is not a TTY. Read prompts from /dev/tty when possible.
read_tty() {
  if [ -t 0 ] && [ -r /dev/tty ]; then
    read "$@" < /dev/tty || true
  else
    read "$@" < /dev/null || true
  fi
}

# ---------- Defaults ----------
PUBLIC_PORT=2045
APP_PORT=3000
DOMAIN=""
TLS_MODE=""     # "nginx" | "node"
ADMIN_USER=""
ADMIN_PASS=""
SECRET=""
ASSUME_YES=false

# ---------- Parse args ----------
while [[ $# -gt 0 ]]; do
  case "$1" in
    --domain) DOMAIN="$2"; shift 2 ;;
    --tls-mode) TLS_MODE="$2"; shift 2 ;;
    --port) PUBLIC_PORT="$2"; shift 2 ;;
    --app-port) APP_PORT="$2"; shift 2 ;;
    --admin-user) ADMIN_USER="$2"; shift 2 ;;
    --admin-pass) ADMIN_PASS="$2"; shift 2 ;;
    --secret) SECRET="$2"; shift 2 ;;
    --yes) ASSUME_YES=true; shift ;;
    *) echo "Unknown argument: $1"; exit 1 ;;
  esac
done

echo "=================================================="
echo " Simply_Put - Web Panel Deployment"
echo "=================================================="
echo

NO_DOMAIN=false

if [[ -z "$DOMAIN" ]]; then
  while true; do
    read_tty -r -p "Domain for the panel (e.g. panel.example.com), or leave empty to use VPS IP: " DOMAIN
    if [[ -z "$DOMAIN" ]]; then
      NO_DOMAIN=true
      break
    fi
    [[ "$DOMAIN" =~ ^[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?(\.[A-Za-z0-9]([A-Za-z0-9-]*[A-Za-z0-9])?)+$ ]] && break
    echo "   Invalid domain format, please try again."
  done
fi

if $NO_DOMAIN; then
  echo "Detecting public VPS IP..."
  DOMAIN=$(curl -s -4 --max-time 5 icanhazip.com 2>/dev/null | tr -d '[:space:]')
  if [[ -z "$DOMAIN" ]]; then
    DOMAIN=$(hostname -I 2>/dev/null | awk '{print $1}')
  fi
  if [[ -z "$DOMAIN" ]]; then
    echo "Error: could not detect public IP automatically. Re-run with --domain <IP or domain>."
    exit 1
  fi
  echo "   -> IP detected: $DOMAIN"
  echo "   Warning: without a domain, Let's Encrypt cannot issue a certificate for an IP."
  echo "   A self-signed certificate will be used (browser will show a warning once)."
  TLS_MODE="node"
fi

if [[ -z "$TLS_MODE" ]]; then
  echo
  echo "How do you want to handle TLS for $DOMAIN?"
  echo "  1) Nginx reverse proxy (recommended) - Nginx handles TLS on a dedicated port and proxies to Node."
  echo "  2) Node direct TLS - Node handles the certificate directly on the public port (no Nginx)."
  read_tty -r -p "Choice [1/2] (default 1): " tls_choice
  case "${tls_choice:-1}" in
    2) TLS_MODE="node" ;;
    *) TLS_MODE="nginx" ;;
  esac
fi

read_tty -r -p "Public HTTPS port [$PUBLIC_PORT]: " input
PUBLIC_PORT="${input:-$PUBLIC_PORT}"

if [[ "$TLS_MODE" == "nginx" ]]; then
  read_tty -r -p "Internal Node app port [$APP_PORT]: " input
  APP_PORT="${input:-$APP_PORT}"
else
  APP_PORT="$PUBLIC_PORT"
fi

for p in "$PUBLIC_PORT" "$APP_PORT"; do
  if ! [[ "$p" =~ ^[0-9]+$ ]] || (( p < 1 || p > 65535 )); then
    echo "Invalid port: $p"; exit 1
  fi
done
if [[ "$TLS_MODE" == "nginx" && "$PUBLIC_PORT" == "$APP_PORT" ]]; then
  echo "Public and internal ports must be different."; exit 1
fi
if ss -ltn 2>/dev/null | grep -q ":$PUBLIC_PORT "; then
  echo "Warning: port $PUBLIC_PORT appears to be in use."
  $ASSUME_YES || read_tty -r -p "Continue anyway? (y/N): " c; [[ "$c" =~ ^[yY]$ ]] || exit 1
fi

if [[ -z "$ADMIN_USER" ]]; then
  read_tty -r -p "Admin username [admin]: " ADMIN_USER
  ADMIN_USER="${ADMIN_USER:-admin}"
fi

if [[ -z "$ADMIN_PASS" ]]; then
  while true; do
    read_tty -r -s -p "Admin password (leave empty to auto-generate): " ADMIN_PASS
    echo
    if [[ -z "$ADMIN_PASS" ]]; then
      ADMIN_PASS=$(openssl rand -base64 14 | tr -d '=+/')
      echo "   Password generated (shown in final summary)."
      break
    fi
    if [[ ${#ADMIN_PASS} -lt 8 ]]; then
      echo "   Use at least 8 characters."
      continue
    fi
    read_tty -r -s -p "Confirm password: " confirm
    echo
    [[ "$ADMIN_PASS" == "$confirm" ]] && break
    echo "   Passwords do not match."
  done
fi

if [[ -z "$SECRET" ]]; then
  read_tty -r -p "Session secret (leave empty to auto-generate): " SECRET
  [[ -z "$SECRET" ]] && SECRET=$(openssl rand -hex 32)
fi

# Escape values for sed replacement.
sed_escape_repl() {
  local s="$1"
  s="${s//\\/\\\\}"
  s="${s//&/\\&}"
  s="${s//|/\\|}"
  printf '%s' "$s"
}
ADMIN_USER_ESC="$(sed_escape_repl "$ADMIN_USER")"
ADMIN_PASS_ESC="$(sed_escape_repl "$ADMIN_PASS")"
SECRET_ESC="$(sed_escape_repl "$SECRET")"
DOMAIN_ESC="$(sed_escape_repl "$DOMAIN")"

echo
echo "=================================================="
echo " Project directory    : $PROJECT_DIR"
echo " Domain               : $DOMAIN"
echo " TLS mode             : $([[ "$TLS_MODE" == "node" ]] && echo "Node direct (no Nginx)" || echo "Nginx reverse proxy")"
echo " Public port          : $PUBLIC_PORT"
[[ "$TLS_MODE" == "nginx" ]] && echo " Internal Node port   : $APP_PORT"
echo " Admin user           : $ADMIN_USER"
echo "=================================================="
echo

# ---------- 1. Node.js ----------
if ! command -v node >/dev/null 2>&1; then
  echo "Installing Node.js 20..."
  curl -fsSL https://deb.nodesource.com/setup_20.x | bash -
  apt-get install -y nodejs
else
  echo "Node.js already installed ($(node -v))"
fi

# ---------- 2. Certbot & dig (+ Nginx only if selected) ----------
apt-get update -y
PKGS="dig:dnsutils certbot:certbot"
[[ "$TLS_MODE" == "nginx" ]] && PKGS="$PKGS nginx:nginx"
for pkg_bin_pair in $PKGS; do
  bin="${pkg_bin_pair%%:*}"; pkg="${pkg_bin_pair##*:}"
  if ! command -v "$bin" >/dev/null 2>&1; then
    echo "Installing $pkg..."
    apt-get install -y "$pkg"
  fi
done

# ---------- 3. .env ----------
cd "$PROJECT_DIR"
echo "Writing .env..."
cp .env.example .env
sed -i "s|^SESSION_SECRET=.*|SESSION_SECRET=$SECRET_ESC|" .env
sed -i "s|^PORT=.*|PORT=$APP_PORT|" .env
sed -i "s|^DOMAIN=.*|DOMAIN=$DOMAIN_ESC|" .env
sed -i "s|^PUBLIC_PORT=.*|PUBLIC_PORT=$PUBLIC_PORT|" .env
sed -i "s|^DEFAULT_ADMIN_USER=.*|DEFAULT_ADMIN_USER=$ADMIN_USER_ESC|" .env
sed -i "s|^DEFAULT_ADMIN_PASS=.*|DEFAULT_ADMIN_PASS=$ADMIN_PASS_ESC|" .env

if [[ "$TLS_MODE" == "node" ]]; then
  sed -i "s|^BEHIND_TLS_PROXY=.*|BEHIND_TLS_PROXY=false|" .env
  {
    echo "TLS_MODE=node"
    echo "CERT_PATH=/etc/letsencrypt/live/$DOMAIN/fullchain.pem"
    echo "KEY_PATH=/etc/letsencrypt/live/$DOMAIN/privkey.pem"
  } >> .env
else
  sed -i "s|^BEHIND_TLS_PROXY=.*|BEHIND_TLS_PROXY=true|" .env
  echo "TLS_MODE=nginx" >> .env
fi

# ---------- 4. npm install ----------
echo "Installing Node dependencies..."
npm install --omit=dev

# ---------- 5. systemd + maintenance CLI ----------
echo "Configuring systemd service..."
sed -e "s|__PROJECT_DIR__|$PROJECT_DIR|g" \
    "$PROJECT_DIR/deploy/simplyput.service.template" > /etc/systemd/system/simplyput.service
systemctl daemon-reload

echo "Installing 'simplyput' maintenance command..."
sed -e "s|__PROJECT_DIR__|$PROJECT_DIR|g" \
    "$PROJECT_DIR/deploy/simplyput-cli.sh" > /usr/local/bin/simplyput
chmod +x /usr/local/bin/simplyput

# ---------- 6. TLS certificate ----------
if $NO_DOMAIN; then
  generate_self_signed_cert "$DOMAIN" || {
    echo "Failed to generate self-signed certificate."
    exit 1
  }
else
  obtain_certificate_interactive "$DOMAIN" || {
    echo "Failed to obtain TLS certificate for $DOMAIN."
    echo "The service and 'simplyput' command are installed. Fix DNS/Cloudflare then run:"
    echo "  simplyput domain   (or simplyput tls-mode)"
    exit 1
  }
fi

# ---------- 7. Nginx (nginx mode only) ----------
if [[ "$TLS_MODE" == "nginx" ]]; then
  echo "Configuring Nginx (public port $PUBLIC_PORT)..."
  sed -e "s|__DOMAIN__|$DOMAIN|g" \
      -e "s|__PUBLIC_PORT__|$PUBLIC_PORT|g" \
      -e "s|__APP_PORT__|$APP_PORT|g" \
      "$PROJECT_DIR/deploy/nginx-simplyput.conf.template" > /etc/nginx/sites-available/simplyput
  ln -sf /etc/nginx/sites-available/simplyput /etc/nginx/sites-enabled/simplyput
  nginx -t
  systemctl reload nginx
fi

# ---------- 8. Start panel ----------
systemctl enable --now simplyput
systemctl restart simplyput

# ---------- 9. Renewal hooks ----------
if ! $NO_DOMAIN; then
  echo "Installing Certbot renewal hooks..."
  mkdir -p /etc/letsencrypt/renewal-hooks/pre /etc/letsencrypt/renewal-hooks/post
  cp "$PROJECT_DIR/deploy/renewal-hooks/pre/stop-haproxy.sh" /etc/letsencrypt/renewal-hooks/pre/simplyput-stop-haproxy.sh
  cp "$PROJECT_DIR/deploy/renewal-hooks/post/start-haproxy.sh" /etc/letsencrypt/renewal-hooks/post/simplyput-start-haproxy.sh
  chmod +x /etc/letsencrypt/renewal-hooks/pre/simplyput-stop-haproxy.sh
  chmod +x /etc/letsencrypt/renewal-hooks/post/simplyput-start-haproxy.sh
  cat > /etc/letsencrypt/renewal-hooks/post/simplyput-restart-panel.sh <<'EOF'
#!/bin/bash
systemctl restart simplyput 2>/dev/null || true
if command -v nginx >/dev/null 2>&1; then systemctl reload nginx 2>/dev/null || true; fi
EOF
  chmod +x /etc/letsencrypt/renewal-hooks/post/simplyput-restart-panel.sh
fi

echo
echo "=================================================="
echo " Deployment complete!"
echo " Panel URL      : https://$DOMAIN:$PUBLIC_PORT"
echo " Admin user     : $ADMIN_USER"
echo " Admin password : $ADMIN_PASS"
echo
echo " Service status : systemctl status simplyput"
echo " Logs           : journalctl -u simplyput -f"
echo " Maintenance    : simplyput"
echo "=================================================="
