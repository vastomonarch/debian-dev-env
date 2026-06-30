# ============================================================================
# Dockerfile: Debian 13 Development Environment with SSH
# A production-quality, reusable base image that behaves like a lightweight VPS.
# Compatible with Railway, CodeSandbox, or any Docker host.
# ============================================================================
FROM debian:13-slim

# ============================================================================
# Metadata
# ============================================================================
LABEL maintainer="developer"
LABEL description="Debian 13 development environment with SSH access"
LABEL version="1.1"

# ============================================================================
# Environment variables for configurability
# ============================================================================
# Default developer user (change via build-arg or runtime env)
ARG DEV_USER=developer
ARG DEV_PASSWORD=developer
ENV DEV_USER=${DEV_USER}
ENV DEV_PASSWORD=${DEV_PASSWORD}

# SSH configuration
# Railway: uses port 22 for TCP proxying (SSH)
ENV SSH_PORT=22
ENV SSH_PASSWORD_AUTH=yes
ENV DEBIAN_FRONTEND=noninteractive

# Railway compatibility: ignore PORT env var (SSH doesn't use HTTP)
ENV PORT=22

# ============================================================================
# System updates and package installation
# ============================================================================
RUN apt-get update && \
    apt-get upgrade -y && \
    apt-get install -y --no-install-recommends \
        openssh-server \
        sudo \
        curl \
        wget \
        git \
        nano \
        vim \
        htop \
        tmux \
        unzip \
        zip \
        ca-certificates \
        procps \
        iproute2 \
        iputils-ping \
        net-tools \
        dnsutils \
        less \
        bash-completion \
        locales \
        && \
    # Clean up apt cache to minimize image size
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# ============================================================================
# Locale configuration
# ============================================================================
RUN sed -i '/en_US.UTF-8/s/^# //g' /etc/locale.gen && \
    locale-gen
ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8

# ============================================================================
# Create developer user with sudo privileges
# ============================================================================
RUN useradd -m -s /bin/bash -G sudo ${DEV_USER} && \
    echo "${DEV_USER}:${DEV_PASSWORD}" | chpasswd && \
    echo "${DEV_USER} ALL=(ALL) NOPASSWD:ALL" >> /etc/sudoers.d/${DEV_USER} && \
    chmod 0440 /etc/sudoers.d/${DEV_USER}

# ============================================================================
# SSH configuration
# ============================================================================
RUN mkdir -p /run/sshd && \
    mkdir -p /home/${DEV_USER}/.ssh && \
    chmod 700 /home/${DEV_USER}/.ssh

# Configure SSH daemon
RUN cat > /etc/ssh/sshd_config.d/dev-env.conf << 'EOF'
# ============================================================================
# SSH Configuration for Development Environment
# ============================================================================

# Network - Railway TCP proxy expects port 22
Port 22
ListenAddress 0.0.0.0

# Authentication
PermitRootLogin no
PasswordAuthentication yes
PubkeyAuthentication yes
AuthorizedKeysFile .ssh/authorized_keys

# Security settings
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2

# Disable unnecessary features (not available in containers)
X11Forwarding no
AllowTcpForwarding no
AllowAgentForwarding no

# Logging
SyslogFacility AUTH
LogLevel VERBOSE

# Session settings
UsePAM yes
EOF

# ============================================================================
# Copy entrypoint script
# ============================================================================
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# ============================================================================
# Expose SSH port
# ============================================================================
EXPOSE 22

# ============================================================================
# Health check
# ============================================================================
HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD pgrep -x sshd > /dev/null || exit 1

# ============================================================================
# Entrypoint
# ============================================================================
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
