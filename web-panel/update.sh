#!/bin/bash
set -e

if [[ $EUID -ne 0 ]]; then
   echo "Error: This script must be run as root."
   exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "Mise Ã  jour de Simply_Put (panel web)..."
npm install --omit=dev

if systemctl list-unit-files | grep -q "^simplyput.service"; then
    systemctl restart simplyput
    echo "âœ… Service simplyput redÃ©marrÃ©."
else
    echo "âš ï¸ The simplyput service does not exist yet â€” run deploy/install.sh first."
fi

