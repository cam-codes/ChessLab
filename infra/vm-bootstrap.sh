#!/bin/bash
set -uxo pipefail

if [[ -f /var/lib/chesslab/bootstrap-complete ]]; then
  exit 0
fi

# ---------------------------
# Environment variables
# ---------------------------
EMAIL="${EMAIL:?EMAIL environment variable required}"
STAGING_DOMAIN="${STAGING_DOMAIN:-staging.chesswith.cam}"
PROD_DOMAIN="${PROD_DOMAIN:-chesswith.cam}"
STAGING_SSH_PUB="${STAGING_SSH_PUB:?Missing STAGING_SSH_PUB}"
PROD_SSH_PUB="${PROD_SSH_PUB:?Missing PROD_SSH_PUB}"

# Compute Engine runs this script as root on the new VM.
apt-get update
apt-get install -y \
  docker.io \
  docker-compose-v2 \
  caddy \
  curl \
  jq \
  util-linux

# ---------------------------
# Google Cloud Ops Agent
# ---------------------------
curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
sudo bash add-google-cloud-ops-agent-repo.sh --also-install

sudo tee /etc/google-cloud-ops-agent/config.yaml > /dev/null <<'EOF'
logging:
  receivers:
    journald:
      type: systemd_journald
  service:
    pipelines:
      journald:
        receivers: [journald]
EOF

sudo systemctl restart google-cloud-ops-agent

# ---------------------------
# Add Caddy repo
# ---------------------------
curl -1sLf https://dl.cloudsmith.io/public/caddy/stable/gpg.key \
  | sudo gpg --dearmor -o /usr/share/keyrings/caddy-stable-archive-keyring.gpg

curl -1sLf https://dl.cloudsmith.io/public/caddy/stable/debian.deb.txt \
  | sudo tee /etc/apt/sources.list.d/caddy.list

# ---------------------------
# Add Docker repo
# ---------------------------
sudo mkdir -m 0755 -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
  | gpg --dearmor -o /etc/apt/keyrings/docker.gpg
sudo chmod a+r /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] \
  https://download.docker.com/linux/ubuntu $(lsb_release -cs) stable" \
  > /etc/apt/sources.list.d/docker.list

# Single update for both new repos
sudo apt-get update

# Install caddy and docker
sudo apt install -y caddy
sudo apt install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin

# ---------------------------
# Docker logging (journald)
# ---------------------------
sudo tee /etc/docker/daemon.json > /dev/null <<'EOF'
{
  "log-driver": "journald"
}
EOF

# Enable/start caddy/docker
sudo systemctl enable caddy docker
sudo systemctl restart docker
sudo systemctl start caddy

# ---------------------------
# Users
# ---------------------------
for USER in staging prod; do
  PUB_KEY_VAR="${USER^^}_SSH_PUB"   # STAGING_SSH_PUB / PROD_SSH_PUB
  PUB_KEY="${!PUB_KEY_VAR:-}"       # value of STAGING_SSH_PUB / PROD_SSH_PUB

  # create user (if it doesnt already exist)
  if ! id "$USER" &>/dev/null; then
    sudo adduser --disabled-password --gecos "" "$USER"
    sudo usermod -aG sudo,docker "$USER"
  fi

  # create .ssh directory
  SSH_DIR="/home/$USER/.ssh"
  sudo mkdir -p "$SSH_DIR"
  sudo chown "$USER:$USER" "$SSH_DIR"
  sudo chmod 700 "$SSH_DIR"

  # add public key if not already present
  AUTH_KEYS="$SSH_DIR/authorized_keys"
  if ! echo "$PUB_KEY" | sudo grep -q -F -x -f - "$AUTH_KEYS" 2>/dev/null; then
    echo "$PUB_KEY" | sudo tee -a "$AUTH_KEYS" >/dev/null
    sudo chown "$USER:$USER" "$AUTH_KEYS"
    sudo chmod 600 "$AUTH_KEYS"
  fi

  # add password-less sudo for deploy users
  sudo tee /etc/sudoers.d/$USER > /dev/null <<EOF
$USER ALL=(ALL) NOPASSWD:ALL
EOF

  sudo chmod 440 /etc/sudoers.d/$USER
done

# ---------------------------
# App directories
# ---------------------------
mkdir -p /opt/chesslab/{staging,production} /var/lib/chesslab
sudo chown -R staging:staging /opt/chesslab/staging
sudo chown -R prod:prod /opt/chesslab/prod

# ---------------------------
# Firewall settings
# ---------------------------
sudo ufw allow OpenSSH
sudo ufw allow 80
sudo ufw allow 443
sudo ufw --force enable

# ---------------------------
# Fail2Ban (SSH protection)
# ---------------------------
# Create minimal jail config (idempotent overwrite is fine)
sudo tee /etc/fail2ban/jail.local <<'EOF'
[sshd]
enabled = true
port = ssh
maxretry = 5
findtime = 10m
bantime = 1h
EOF

# Enable + start fail2ban
sudo systemctl enable fail2ban
sudo systemctl restart fail2ban

# ---------------------------
# Caddy setup
# ---------------------------
sudo mkdir -p /var/log/caddy
sudo chown caddy:caddy /var/log/caddy

sudo tee /etc/caddy/Caddyfile > /dev/null <<EOF
{
    email $EMAIL
    auto_https disable_redirects # prevents HTTPS redirect loops behind Cloudflare
}

$STAGING_DOMAIN {
    # Block wordpress scanners
    handle /wp* {
        respond 404
    }

    handle /wordpress* {
        respond 404
    }

    # The frontend also serves the API routes.
    reverse_proxy 127.0.0.1:3101

    encode gzip

    log {
        output file /var/log/caddy/staging-access.log
        format json
    }
}

$PROD_DOMAIN {
    # Block wordpress scanners
    handle /wp* {
        respond 404
    }

    handle /wordpress* {
        respond 404
    }

    # The frontend also serves the API routes.
    reverse_proxy 127.0.0.1:3100 # prod frontend port

    encode gzip

    log {
        output file /var/log/caddy/prod-access.log
        format json
    }
}

EOF

sudo systemctl reload caddy

# ---------------------------
# Validation
# ---------------------------
echo "Bootstrap complete. Validating..."
docker --version
docker compose version
systemctl status caddy
sudo ufw status
systemctl status fail2ban --no-pager
id prod
id staging

echo "Validation complete..."
echo "Check logs for proper install."
echo "  First, SSH with: gcloud compute ssh chesslab-vm --zone us-central1-a"
echo "  Then, get logs with: sudo journalctl -u google-startup-scripts.service --no-pager"
echo "If unsuccessful, delete VM with gcloud compute instances delete chesslab-vm --zone us-central1-a "
echo "  and recreate with: ./infra/create-vm.sh ./infra/vm.env"
echo "Reboot recommended"
