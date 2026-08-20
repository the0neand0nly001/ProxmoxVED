#!/usr/bin/env bash

# Copyright (c) 2021-2026 community-scripts | License MIT
# Author: theoneandonly001
# App: Caddy Manager
# Description: Installs Caddy Reverse Proxy Manager web app

stanza() {
  echo -e "\n[CaddyManager] 🚀 $1...\n"
}

stanza "Updating container package lists"
apt-get update > /dev/null 2>&1
apt-get upgrade -y > /dev/null 2>&1

stanza "Installing dependencies and Caddy web server"
if ! command -v caddy &> /dev/null; then
    apt-get install -y debian-keyring debian-archive-keyring apt-transport-https curl git python3-pip python3-yaml python3-flask python3-psutil > /dev/null 2>&1
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/gpg.key' | gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg > /dev/null 2>&1
    curl -1sLf 'https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt' | tee /etc/apt/sources.list.d/caddy-stable.list > /dev/null 2>&1
    apt-get update > /dev/null 2>&1
    apt-get install -y caddy > /dev/null 2>&1
fi

stanza "Setting up Python requirements"
pip3 install flask-wtf flask-limiter psutil --break-system-packages > /dev/null 2>&1

stanza "Cloning Caddy Manager repository"
INSTALL_DIR="/opt/caddy-manager"
LOG_DIR="$INSTALL_DIR/logs"
mkdir -p "$INSTALL_DIR" "$LOG_DIR"

git clone https://github.com/the0neand0nly001/caddymanager.git /tmp/caddymanager > /dev/null 2>&1
cp /tmp/caddymanager/app.py "$INSTALL_DIR/"
if [ -d "/tmp/caddymanager/static" ]; then
    cp -r /tmp/caddymanager/static "$INSTALL_DIR/"
fi

stanza "Configuring users, file permissions, and systemd service"
id -u caddyman &>/dev/null || useradd -r -s /bin/false caddyman
usermod -aG caddy caddyman

# Write default config file if it doesn't exist
CONFIG_FILE="$INSTALL_DIR/config.yml"
if [ ! -f "$CONFIG_FILE" ]; then
  cat << EOF > "$CONFIG_FILE"
WEBSERVER_PORT: 5000
CADDYFILE_PATH: "/etc/caddy/Caddyfile"
DOMAINS:
  - "home.lab"
ADGUARD_IP: "192.168.1.100"
DISCORD_WEBHOOK_URL: ""
EOF
fi

# Default credentials setup
python3 -c "
from werkzeug.security import generate_password_hash
pass_hash = generate_password_hash('admin')
with open('$INSTALL_DIR/.credentials', 'w') as f:
    f.write('admin\n' + pass_hash)
" > /dev/null 2>&1

chown -R caddyman:caddyman "$INSTALL_DIR"
chmod 600 "$INSTALL_DIR/.credentials"
chmod 644 "$INSTALL_DIR/config.yml"

touch /etc/caddy/Caddyfile
chown -R root:caddy /etc/caddy
chmod 775 /etc/caddy
chmod 664 /etc/caddy/Caddyfile

# Configure sudoers rules for caddyman
SUDOERS_FILE="/etc/sudoers.d/caddyman"
cat << EOF > "$SUDOERS_FILE"
caddyman ALL=(ALL) NOPASSWD: /usr/bin/systemctl reload caddy, /usr/bin/systemctl restart caddy, /usr/bin/caddy validate, /usr/bin/cat /etc/caddy/Caddyfile, /usr/bin/tee /etc/caddy/Caddyfile, /usr/bin/tee -a /etc/caddy/Caddyfile
EOF
chmod 440 "$SUDOERS_FILE"

# Setup Systemd Service
SERVICE_FILE="/etc/systemd/system/caddy-manager.service"
cat << EOF > "$SERVICE_FILE"
[Unit]
Description=Caddy Reverse Proxy Manager
After=network.target caddy.service

[Service]
User=caddyman
Group=caddyman
WorkingDirectory=$INSTALL_DIR
ExecStart=/usr/bin/python3 app.py
Restart=always
NoNewPrivileges=false
ProtectSystem=false
ProtectHome=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable caddy-manager
systemctl restart caddy-manager

stanza "Installation completed successfully!"