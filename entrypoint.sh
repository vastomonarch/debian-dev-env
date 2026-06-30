#!/bin/bash
# ============================================================================
# entrypoint.sh: Container startup script
# Handles SSH key generation, permission fixes, and sshd startup.
# Compatible with Railway, CodeSandbox, or any Docker host.
# ============================================================================

set -e

# ============================================================================
# Configuration (use environment variables if set)
# ============================================================================
DEV_USER="${DEV_USER:-developer}"
DEV_PASSWORD="${DEV_PASSWORD:-developer}"
SSH_PORT="${SSH_PORT:-22}"
SSH_PASSWORD_AUTH="${SSH_PASSWORD_AUTH:-yes}"

# Railway compatibility: PORT env var is set by Railway but we use SSH_PORT
# Ignore PORT to avoid confusion
unset PORT 2>/dev/null || true

# ============================================================================
# Create required runtime directories
# ============================================================================
echo "[entrypoint] Creating runtime directories..."
mkdir -p /run/sshd
mkdir -p /var/run/sshd
mkdir -p /home/${DEV_USER}/.ssh
mkdir -p /home/${DEV_USER}/.bash_completion.d

# ============================================================================
# Generate missing SSH host keys
# ============================================================================
echo "[entrypoint] Checking SSH host keys..."
if [ ! -f /etc/ssh/ssh_host_rsa_key ]; then
    echo "[entrypoint] Generating RSA host key..."
    ssh-keygen -t rsa -b 4096 -f /etc/ssh/ssh_host_rsa_key -N ""
fi

if [ ! -f /etc/ssh/ssh_host_ecdsa_key ]; then
    echo "[entrypoint] Generating ECDSA host key..."
    ssh-keygen -t ecdsa -b 521 -f /etc/ssh/ssh_host_ecdsa_key -N ""
fi

if [ ! -f /etc/ssh/ssh_host_ed25519_key ]; then
    echo "[entrypoint] Generating Ed25519 host key..."
    ssh-keygen -t ed25519 -f /etc/ssh/ssh_host_ed25519_key -N ""
fi

# ============================================================================
# Fix permissions
# ============================================================================
echo "[entrypoint] Fixing permissions..."
chown -R ${DEV_USER}:${DEV_USER} /home/${DEV_USER}/.ssh
chmod 700 /home/${DEV_USER}/.ssh
chmod 600 /home/${DEV_USER}/.ssh/* 2>/dev/null || true
chmod 644 /home/${DEV_USER}/.ssh/authorized_keys 2>/dev/null || true

# ============================================================================
# Configure password authentication
# ============================================================================
if [ "${SSH_PASSWORD_AUTH}" = "yes" ]; then
    echo "[entrypoint] Password authentication: ENABLED"
    sed -i 's/^PasswordAuthentication no$/PasswordAuthentication yes/' /etc/ssh/sshd_config.d/dev-env.conf 2>/dev/null || true
else
    echo "[entrypoint] Password authentication: DISABLED"
    sed -i 's/^PasswordAuthentication yes$/PasswordAuthentication no/' /etc/ssh/sshd_config.d/dev-env.conf 2>/dev/null || true
fi

# Update password if changed at runtime
if [ -n "${DEV_PASSWORD}" ]; then
    echo "${DEV_USER}:${DEV_PASSWORD}" | chpasswd
fi

# ============================================================================
# Update user if changed at runtime
# ============================================================================
if [ "${DEV_USER}" != "developer" ]; then
    echo "[entrypoint] Renaming user to ${DEV_USER}..."
    usermod -l ${DEV_USER} developer 2>/dev/null || true
    usermod -d /home/${DEV_USER} ${DEV_USER} 2>/dev/null || true
    mv /home/developer /home/${DEV_USER} 2>/dev/null || true
    echo "${DEV_USER} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/${DEV_USER}
    chmod 0440 /etc/sudoers.d/${DEV_USER}
fi

# ============================================================================
# Print startup information
# ============================================================================
echo ""
echo "=============================================="
echo "  Debian Development Environment Started"
echo "=============================================="
echo ""
echo "  User:        ${DEV_USER}"
echo "  SSH Port:    ${SSH_PORT}"
echo "  Password:    ${SSH_PASSWORD_AUTH} (for testing)"
echo ""
echo "  Railway:     TCP proxy on port ${SSH_PORT}"
echo "  Cloudflare:  Add cloudflared for Zero Trust SSH"
echo ""
echo "  To connect:"
echo "    ssh ${DEV_USER}@localhost -p ${SSH_PORT}"
echo ""
echo "  Mount your SSH public key:"
echo "    docker run -v ~/.ssh/id_ed25519.pub:/home/${DEV_USER}/.ssh/authorized_keys:ro ..."
echo ""
echo "=============================================="
echo ""

# ============================================================================
# Start sshd in foreground
# ============================================================================
exec /usr/sbin/sshd -D -e -p ${SSH_PORT}
