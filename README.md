# Debian Development Environment Docker Template

A production-quality, reusable Docker image that provides a Debian 13-based development environment with SSH access. Behaves like a lightweight VPS while remaining compatible with Railway, CodeSandbox, or any Docker host.

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.app/template/debian-dev-env)

## Features

- **Base Image**: Debian 13 (slim variant for smaller size)
- **SSH Access**: Full OpenSSH server with key-based and password authentication
- **User Management**: Non-root `developer` user with sudo privileges
- **Development Tools**: Pre-installed essential packages
- **Configurable**: Environment variables for user credentials and SSH settings
- **Production Ready**: Health checks, proper logging, and security best practices
- **Railway Optimized**: Auto-detected Dockerfile, TCP proxy support
- **Cloudflare Ready**: Designed for easy Cloudflare Tunnel integration

## Included Packages

| Category | Packages |
|----------|----------|
| **SSH** | openssh-server |
| **System** | sudo, procps, iproute2, net-tools |
| **Networking** | curl, wget, iputils-ping, dnsutils |
| **Development** | git, nano, vim, htop, tmux |
| **Utilities** | unzip, zip, ca-certificates, less |
| **Shell** | bash-completion, locales |

## Quick Start

### Build the Image

```bash
docker build -t debian-dev-env .
```

### Run the Container

```bash
# With password authentication (testing only)
docker run -d \
  --name dev-env \
  -p 2222:22 \
  debian-dev-env

# Connect via SSH
ssh developer@localhost -p 2222
# Password: developer
```

### Run with SSH Key Authentication (Recommended)

```bash
# Mount your SSH public key
docker run -d \
  --name dev-env \
  -p 2222:22 \
  -v ~/.ssh/id_ed25519.pub:/home/developer/.ssh/authorized_keys:ro \
  -e SSH_PASSWORD_AUTH=no \
  debian-dev-env

# Connect via SSH (no password needed)
ssh -i ~/.ssh/id_ed25519 developer@localhost -p 2222
```

## Configuration

### Environment Variables

| Variable | Default | Description |
|----------|---------|-------------|
| `DEV_USER` | `developer` | Non-root user name |
| `DEV_PASSWORD` | `developer` | User password (for testing only) |
| `SSH_PORT` | `22` | SSH listening port |
| `SSH_PASSWORD_AUTH` | `yes` | Enable password authentication |

### Example with Custom Configuration

```bash
docker run -d \
  --name dev-env \
  -p 2222:22 \
  -e DEV_USER=myuser \
  -e DEV_PASSWORD=secretpass \
  -e SSH_PASSWORD_AUTH=yes \
  -v ~/.ssh/id_ed25519.pub:/home/myuser/.ssh/authorized_keys:ro \
  debian-dev-env
```

## SSH Login Examples

### Password Authentication

```bash
# Basic login
ssh developer@localhost -p 2222

# With verbose output (for debugging)
ssh -vvv developer@localhost -p 2222
```

### Key-Based Authentication

```bash
# Using a specific key
ssh -i ~/.ssh/id_ed25519 developer@localhost -p 2222

# Using SSH config (~/.ssh/config)
Host dev-env
    HostName localhost
    Port 2222
    User developer
    IdentityFile ~/.ssh/id_ed25519
```

### Using SSH Config File

Add to `~/.ssh/config`:

```
Host dev-env
    HostName localhost
    Port 2222
    User developer
    IdentityFile ~/.ssh/id_ed25519
    StrictHostKeyChecking no
```

Then connect with:

```bash
ssh dev-env
```

## Mounting authorized_keys

### Option 1: Mount Single Key File

```bash
docker run -d \
  -p 2222:22 \
  -v ~/.ssh/id_ed25519.pub:/home/developer/.ssh/authorized_keys:ro \
  debian-dev-env
```

### Option 2: Mount .ssh Directory

```bash
docker run -d \
  -p 2222:22 \
  -v ~/.ssh:/home/developer/.ssh:ro \
  debian-dev-env
```

### Option 3: Create authorized_keys at Build Time

Create a file `authorized_keys` in your project root, then in Dockerfile:

```dockerfile
COPY --chown=developer:developer authorized_keys /home/developer/.ssh/authorized_keys
```

## Railway Deployment

### Prerequisites

- [Railway account](https://railway.app)
- [Railway CLI](https://docs.railway.app/reference/cli) (optional)
- GitHub repository connected to Railway

### Option 1: Deploy via Railway Dashboard (Recommended)

1. **Connect GitHub Repository**
   - Go to [Railway Dashboard](https://railway.app/dashboard)
   - Click "New Project"
   - Select "Deploy from GitHub repo"
   - Choose this repository

2. **Configure Environment Variables**
   ```
   DEV_USER=developer
   DEV_PASSWORD=<generate-strong-password>
   SSH_PASSWORD_AUTH=yes
   ```

3. **Enable TCP Proxy for SSH**
   - Go to your service settings
   - Under "Networking", click "Generate Domain"
   - Select "TCP Proxy" (not HTTP)
   - Note the generated domain and port

4. **Deploy**
   - Railway automatically detects the Dockerfile
   - Deployment starts automatically on push

### Option 2: Deploy via Railway CLI

```bash
# Install Railway CLI
npm install -g @railway/cli

# Login
railway login

# Initialize project in repo directory
cd debian-dev-env
railway init

# Set environment variables
railway variables set DEV_USER=developer
railway variables set "SSH_PASSWORD_AUTH=yes"

# Generate secure password
railway variables set "DEV_PASSWORD=$(openssl rand -base64 16)"

# Add TCP proxy for SSH
railway service expose --port 22 --type TCP

# Deploy
railway up
```

### Connecting to Railway SSH

```bash
# Get your Railway domain from the dashboard
# Format: <service-name>-<random>.up.railway.app

ssh developer@<your-service>.up.railway.app -p <tcp-port>

# Example:
ssh developer@debian-dev-env-production.up.railway.app -p 31456
```

### Railway Limitations

| Limitation | Impact | Mitigation |
|------------|--------|------------|
| **Ephemeral Filesystem** | Files lost on restart | Use volumes or external storage |
| **No Persistent Storage** | Home directory resets | Mount Railway Volumes or use Git |
| **Container Restarts** | SSH keys regenerated | Keys auto-generated on startup |
| **Networking Restrictions** | Limited inbound ports | Use TCP proxy for SSH |
| **No Privileged Containers** | Cannot run Docker-in-Docker | Use remote Docker hosts |
| **Build Timeouts** | Large images may fail | Keep image small (~250MB) |
| **No GPU Support** | Cannot run CUDA workloads | Use dedicated GPU instances |

### Railway with Persistent Storage

For persistent home directory, add a volume:

```bash
railway volume add -m /home/developer
```

Or via `railway.toml`:

```toml
[deploy]
volumes = [{ mountPath = "/home/developer", name = "home" }]
```

## Cloudflare Tunnel Integration

This image is designed for easy Cloudflare Tunnel integration, allowing SSH access through Cloudflare Zero Trust without exposing SSH publicly.

### Why Use Cloudflare Tunnel?

- **Zero Trust Security**: Authenticate via Cloudflare Access
- **No Public Ports**: SSH stays private, accessed via tunnel
- **DDoS Protection**: Cloudflare's network protects your service
- **Audit Logs**: Track all SSH access attempts
- **Browser-Based SSH**: Access via Cloudflare's browser terminal

### Option 1: Add cloudflared to Image (Recommended)

Create a new Dockerfile that extends this image:

```dockerfile
FROM debian-dev-env:latest

# Install cloudflared
ARG CLOUDFLARED_VERSION=2024.2.1
RUN apt-get update && \
    apt-get install -y --no-install-recommends ca-certificates && \
    wget -q https://github.com/cloudflare/cloudflared/releases/download/${CLOUDFLARED_VERSION}/cloudflared-linux-amd64 -O /usr/local/bin/cloudflared && \
    chmod +x /usr/local/bin/cloudflared && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Copy tunnel entrypoint
COPY tunnel-entrypoint.sh /usr/local/bin/tunnel-entrypoint.sh
RUN chmod +x /usr/local/bin/tunnel-entrypoint.sh

ENTRYPOINT ["/usr/local/bin/tunnel-entrypoint.sh"]
```

Create `tunnel-entrypoint.sh`:

```bash
#!/bin/bash
set -e

# Start SSH in background
/usr/local/bin/entrypoint.sh &

# Start Cloudflare Tunnel
if [ -n "${CLOUDFLARED_TOKEN}" ]; then
    echo "[tunnel] Starting Cloudflare Tunnel..."
    exec cloudflared tunnel --no-autoupdate run --token ${CLOUDFLARED_TOKEN}
else
    echo "[tunnel] No CLOUDFLARED_TOKEN set, running without tunnel"
    wait
fi
```

### Option 2: Run cloudflared as Sidecar

Use Docker Compose with a sidecar container:

```yaml
version: '3.8'

services:
  ssh:
    build: .
    container_name: ssh-server
    environment:
      - DEV_USER=developer
      - SSH_PASSWORD_AUTH=yes

  tunnel:
    image: cloudflare/cloudflared:latest
    container_name: cloudflared
    command: tunnel --no-autoupdate run --token ${CLOUDFLARED_TOKEN}
    depends_on:
      - ssh
    environment:
      - CLOUDFLARED_TOKEN=${CLOUDFLARED_TOKEN}
```

### Setting Up Cloudflare Tunnel

1. **Create Tunnel in Cloudflare Dashboard**
   - Go to Zero Trust → Networks → Tunnels
   - Click "Create a tunnel"
   - Choose "Cloudflared" connector
   - Copy the tunnel token

2. **Configure Tunnel**
   - Add a public hostname or private network route
   - For SSH: Use a private network route (e.g., `100.64.0.0/10`)

3. **Set Environment Variable**
   ```bash
   CLOUDFLARED_TOKEN=eyJhIjoixxxxxxxxxxxxxxxx...
   ```

4. **Deploy**
   ```bash
   docker run -d \
     -p 22:22 \
     -e CLOUDFLARED_TOKEN=${CLOUDFLARED_TOKEN} \
     your-image-with-tunnel
   ```

5. **Connect via Cloudflare**
   ```bash
   # Using cloudflared directly
   cloudflared access tcp --hostname ssh.yourdomain.com --url localhost:2222

   # Then connect
   ssh developer@localhost -p 2222
   ```

### Cloudflare Zero Trust Access Policies

1. Go to Zero Trust → Access → Applications
2. Create a new application for SSH
3. Configure authentication methods:
   - One-time PIN (email)
   - OAuth (Google, GitHub, etc.)
   - Mutual TLS (client certificates)
4. Add policies to control who can access SSH

## Security Recommendations

### ⚠️ Important Security Notes

1. **Password Authentication**: Only use for testing/development. Disable in production:
   ```bash
   -e SSH_PASSWORD_AUTH=no
   ```

2. **SSH Key Authentication**: Always use key-based auth in production:
   ```bash
   ssh-keygen -t ed25519 -a 100
   ```

3. **Never Hardcode Secrets**: Use environment variables or Docker secrets:
   ```bash
   # Bad
   ENV DEV_PASSWORD=mysecretpassword
   
   # Good
   ARG DEV_PASSWORD
   ENV DEV_PASSWORD=${DEV_PASSWORD}
   ```

4. **Use .env Files**: Create a `.env` file (not committed to git):
   ```
   DEV_USER=developer
   DEV_PASSWORD=$(openssl rand -base64 16)
   ```

5. **Restrict Network Access**: Don't expose SSH to public internet without firewall rules or Cloudflare Tunnel.

6. **Regular Updates**: Rebuild image regularly to get security patches:
   ```bash
   docker build --no-cache -t debian-dev-env .
   ```

7. **Audit Logs**: Monitor SSH access via container logs:
   ```bash
   docker logs -f dev-env
   ```

## Extending the Image

### Adding Node.js

```dockerfile
FROM debian-dev-env

# Install Node.js 20
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

USER developer
RUN npm install -g yarn pnpm
USER root
```

### Adding Python

```dockerfile
FROM debian-dev-env

RUN apt-get update && \
    apt-get install -y python3 python3-pip python3-venv && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

USER developer
RUN python3 -m venv ~/venv
USER root
```

### Adding Go

```dockerfile
FROM debian-dev-env

ARG GO_VERSION=1.22.0
RUN wget -q https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz && \
    tar -C /usr/local -xzf go${GO_VERSION}.linux-amd64.tar.gz && \
    rm go${GO_VERSION}.linux-amd64.tar.gz

ENV PATH=$PATH:/usr/local/go/bin:/home/developer/go/bin
```

### Adding Rust

```dockerfile
FROM debian-dev-env

USER developer
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
ENV PATH=$PATH:/home/developer/.cargo/bin
USER root
```

### Full Development Stack Example

```dockerfile
FROM debian-dev-env

# System updates
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        python3 python3-pip python3-venv \
        build-essential \
        && apt-get clean && rm -rf /var/lib/apt/lists/*

# Install Node.js
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs && \
    apt-get clean && rm -rf /var/lib/apt/lists/*

# Install Go
ARG GO_VERSION=1.22.0
RUN wget -q https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz && \
    tar -C /usr/local -xzf go${GO_VERSION}.linux-amd64.tar.gz && \
    rm go${GO_VERSION}.linux-amd64.tar.gz

# Install Rust
USER developer
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
USER root

# Install cloudflared
ARG CLOUDFLARED_VERSION=2024.2.1
RUN wget -q https://github.com/cloudflare/cloudflared/releases/download/${CLOUDFLARED_VERSION}/cloudflared-linux-amd64 -O /usr/local/bin/cloudflared && \
    chmod +x /usr/local/bin/cloudflared

ENV PATH=$PATH:/usr/local/go/bin:/home/developer/go/bin:/home/developer/.cargo/bin
```

## Docker Compose

### Basic Setup

```yaml
version: '3.8'

services:
  dev-env:
    build: .
    container_name: dev-env
    ports:
      - "2222:22"
    volumes:
      - ./ssh-keys:/home/developer/.ssh:rw
      - dev-workspace:/home/developer/workspace
    environment:
      - DEV_USER=developer
      - SSH_PASSWORD_AUTH=yes
      - DEV_PASSWORD=developer
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "pgrep", "-x", "sshd"]
      interval: 30s
      timeout: 5s
      retries: 3

volumes:
  dev-workspace:
    driver: local
```

### Production Setup with Cloudflare Tunnel

```yaml
version: '3.8'

services:
  ssh:
    build: .
    container_name: ssh-server
    volumes:
      - ssh-home:/home/developer
    environment:
      - DEV_USER=developer
      - SSH_PASSWORD_AUTH=no
    restart: always

  tunnel:
    image: cloudflare/cloudflared:latest
    container_name: cloudflared
    command: tunnel --no-autoupdate run --token ${CLOUDFLARED_TOKEN}
    depends_on:
      - ssh
    restart: always

volumes:
  ssh-home:
    driver: local
```

## Troubleshooting

### SSH Connection Refused

```bash
# Check if container is running
docker ps

# Check container logs
docker logs dev-env

# Test SSH locally
docker exec -it dev-env ssh localhost
```

### Permission Denied

```bash
# Fix authorized_keys permissions
docker exec -it dev-env chmod 600 /home/developer/.ssh/authorized_keys
docker exec -it dev-env chown developer:developer /home/developer/.ssh/authorized_keys
```

### Host Key Verification Failed

```bash
# Remove old host keys
ssh-keygen -R localhost

# Or disable strict checking (testing only)
ssh -o StrictHostKeyChecking=no developer@localhost -p 2222
```

### Debug SSH

```bash
# Run sshd in debug mode
docker exec -it dev-env /usr/sbin/sshd -d -p 2222

# Check SSH config
docker exec -it dev-env sshd -T
```

### Railway-Specific Issues

```bash
# Check Railway logs
railway logs

# Check service status
railway status

# Restart service
railway service restart
```

## Building for Different Architectures

```bash
# Build for ARM64 (Apple Silicon)
docker build --platform linux/arm64 -t debian-dev-env:arm64 .

# Build for AMD64
docker build --platform linux/amd64 -t debian-dev-env:amd64 .

# Multi-arch build
docker buildx build --platform linux/amd64,linux/arm64 -t debian-dev-env:latest .
```

## Image Size Optimization

The image uses:
- `debian:13-slim` as base (smaller than full debian)
- `--no-install-recommends` to avoid unnecessary packages
- Layer caching for faster rebuilds
- APT cache cleanup after installation

Typical image size: **~200-250 MB**

## Auto-Redeployment

This project is designed for automatic redeployment:

1. **Push to GitHub**: Any push to `main` triggers Railway deployment
2. **Environment Variables**: Configure in Railway dashboard, not in code
3. **Volume Persistence**: Use Railway volumes for persistent data
4. **Zero Downtime**: Railway handles rolling updates

### Workflow

```bash
# Make changes
git add -A
git commit -m "feat: add new tool"
git push origin main

# Railway automatically:
# 1. Detects push to main
# 2. Builds new Docker image
# 3. Deploys with zero downtime
# 4. Health checks before routing traffic
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - see LICENSE file for details.

## Support

- **Issues**: [GitHub Issues](https://github.com/vastomonarch/debian-dev-env/issues)
- **Railway Docs**: [railway.app/docs](https://docs.railway.app)
- **Cloudflare Docs**: [developers.cloudflare.com](https://developers.cloudflare.com)
