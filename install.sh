#!/bin/bash
set -e

# Must be root
if [[ $EUID -ne 0 ]]; then
   echo "Error: This script must be run as root."
   exit 1
fi

echo "Installing Simply_Put Manager..."

# URLs (IPv4 forced to avoid GitHub IPv6 issues)
# Override these to install from your own fork, e.g.:
#   FF_REPO_HOST=github FF_REPO_OWNER=youruser FF_REPO_NAME=YourRepo bash install.sh
FF_REPO_HOST="${FF_REPO_HOST:-github}"
FF_REPO_OWNER="${FF_REPO_OWNER:-SONICE-ENCHIL}"
FF_REPO_NAME="${FF_REPO_NAME:-Simply_Put}"
FF_REPO_BRANCH="${FF_REPO_BRANCH:-main}"

if [[ "$FF_REPO_HOST" == "github" ]]; then
    RAW_BASE="https://raw.githubusercontent.com/$FF_REPO_OWNER/$FF_REPO_NAME/$FF_REPO_BRANCH"
else
    RAW_BASE="https://codeberg.org/$FF_REPO_OWNER/$FF_REPO_NAME/raw/branch/$FF_REPO_BRANCH"
fi

MENU_URL="$RAW_BASE/menu.sh"
SSHD_URL="$RAW_BASE/ssh"

# Helper to download files (supports both curl and wget)
download_file() {
    local dest=$1
    local url=$2
    local tmp
    tmp="$(mktemp)"
    # Download to a temp file first so a failed or partial fetch can never
    # clobber an existing file (critical for /etc/ssh/sshd_config).
    if command -v curl &> /dev/null; then
        if ! curl -fsSL --retry 3 --connect-timeout 30 -o "$tmp" "$url"; then
            rm -f "$tmp"
            echo "Error: failed to download $url"
            echo "       Make sure the repo/branch is public and the file exists."
            exit 1
        fi
    elif command -v wget &> /dev/null; then
        if ! wget -q --tries=3 --timeout=30 -O "$tmp" "$url"; then
            rm -f "$tmp"
            echo "Error: failed to download $url"
            echo "       Make sure the repo/branch is public and the file exists."
            exit 1
        fi
    else
        rm -f "$tmp"
        echo "Error: Neither curl nor wget is installed."
        exit 1
    fi
    # Guard against an empty download (e.g. a redirected error page served 200).
    if [[ ! -s "$tmp" ]]; then
        rm -f "$tmp"
        echo "Error: downloaded file from $url is empty."
        exit 1
    fi
    mv -f "$tmp" "$dest"
}

# Install menu
download_file /usr/local/bin/menu "$MENU_URL"
# Strip any DOS line endings so the script runs even if served with CRLF.
sed -i 's/\r$//' /usr/local/bin/menu 2>/dev/null || true
chmod +x /usr/local/bin/menu

echo "Applying Simply_Put SSH configuration..."

SSHD_CONFIG="/etc/ssh/sshd_config"
BACKUP="/etc/ssh/sshd_config.backup.$(date +%F-%H%M%S)"

# Backup current SSH config
cp "$SSHD_CONFIG" "$BACKUP"

# Download Simply_Put SSH config
download_file "$SSHD_CONFIG" "$SSHD_URL"
chmod 600 "$SSHD_CONFIG"

# Validate SSH config (silent)
if ! sshd -t 2>/dev/null; then
    echo "ERROR: SSH configuration is invalid!"
    echo "Restoring previous configuration..."
    cp "$BACKUP" "$SSHD_CONFIG"
    exit 1
fi

echo "SSH configuration validated."

# Restart SSH quietly and safely
restart_ssh() {
    if command -v systemctl >/dev/null 2>&1; then
        systemctl restart sshd 2>/dev/null \
        || systemctl restart ssh 2>/dev/null \
        || return 1
    elif command -v service >/dev/null 2>&1; then
        service sshd restart 2>/dev/null \
        || service ssh restart 2>/dev/null \
        || return 1
    elif command -v rc-service >/dev/null 2>&1; then
        rc-service sshd restart 2>/dev/null \
        || rc-service ssh restart 2>/dev/null \
        || return 1
    elif [ -x /etc/init.d/sshd ]; then
        /etc/init.d/sshd restart >/dev/null 2>&1
    elif [ -x /etc/init.d/ssh ]; then
        /etc/init.d/ssh restart >/dev/null 2>&1
    else
        return 1
    fi
}

if restart_ssh; then
    echo "SSH service restarted."
else
    echo "WARNING: SSH restart not supported on this system."
    echo "SSH config applied but service was not restarted automatically."
fi

# Run Simply_Put setup
bash /usr/local/bin/menu --install-setup

echo "Installation complete!"
echo "Type 'menu' to start."
