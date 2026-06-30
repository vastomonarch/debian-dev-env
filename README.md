# Debian Development Environment Docker Template

A production-quality, reusable Docker image that provides a Debian 13-based development environment with SSH access. Behaves like a lightweight VPS while remaining compatible with platforms like Railway, CodeSandbox, or any Docker host.

## Features

- **Base Image**: Debian 13 (slim variant for smaller size)
- **SSH Access**: Full OpenSSH server with key-based and password authentication
- **User Management**: Non-root `developer` user with sudo privileges
- **Development Tools**: Pre-installed essential packages
- **Configurable**: Environment variables for user credentials and SSH settings
- **Production Ready**: Health checks, proper logging, and security best practices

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
| `DEV_PASSWORD` | `developer` | User password (for testing) |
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

## Security Recommendations

### ⚠️ Important Security Notes

1. **Password Authentication**: Only use for testing/development. Disable in production:
   ```bash
   -e SSH_PASSWORD_AUTH=no
   ```

2. **SSH Key Authentication**: Always use key-based auth in production. Generate strong keys:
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
   DEV_PASSWORD=changeme
   ```

5. **Restrict Network Access**: Don't expose SSH to public internet without proper firewall rules.

6. **Regular Updates**: Rebuild image regularly to get security patches:
   ```bash
   docker build --no-cache -t debian-dev-env .
   ```

## Railway Deployment

### Using Railway CLI

```bash
# Login
railway login

# Initialize project
railway init

# Set environment variables
railway variables set DEV_USER=developer
railway variables set SSH_PASSWORD_AUTH=yes
railway variables set DEV_PASSWORD=$(openssl rand -base64 16)

# Deploy
railway up
```

### railway.json Configuration

```json
{
  "$schema": "https://railway.app/railway.schema.json",
  "build": {
    "builder": "DOCKERFILE",
    "dockerfilePath": "Dockerfile"
  },
  "deploy": {
    "startCommand": "/usr/local/bin/entrypoint.sh",
    "healthcheckPath": "/healthcheck",
    "restartPolicyType": "ON_FAILURE",
    "restartPolicyMaxRetries": 3
  }
}
```

### Railway with SSH Access

Railway provides TCP proxying for SSH:

```bash
# Get your Railway domain
railway domain

# Connect via SSH
ssh developer@your-app.up.railway.app -p 22
```

## CodeSandbox Compatibility

### Using with CodeSandbox

CodeSandbox supports Docker with some limitations:

1. **Port Exposure**: CodeSandbox automatically exposes port 22
2. **SSH Access**: Use the provided SSH connection string
3. **Persistence**: Use CodeSandbox persistent storage for home directory

### Docker Compose for CodeSandbox

Create `docker-compose.yml`:

```yaml
version: '3.8'

services:
  dev-env:
    build: .
    ports:
      - "22:22"
    volumes:
      - dev-home:/home/developer
    environment:
      - DEV_USER=developer
      - SSH_PASSWORD_AUTH=yes
      - DEV_PASSWORD=developer

volumes:
  dev-home:
    driver: local
```

### CodeSandbox SSH Connection

```bash
# Use the SSH button in CodeSandbox UI
# Or connect manually:
ssh developer@your-sandbox-id.ssh.codesandbox.io
```

## Extending the Image

### Adding Node.js

```dockerfile
FROM debian-dev-env

# Install Node.js
RUN curl -fsSL https://deb.nodesource.com/setup_20.x | bash - && \
    apt-get install -y nodejs

# Or use nvm
RUN su - developer -c 'curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash'
```

### Adding Python

```dockerfile
FROM debian-dev-env

RUN apt-get update && \
    apt-get install -y python3 python3-pip python3-venv && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*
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

### Adding Cloudflare Tunnel

```dockerfile
FROM debian-dev-env

ARG CLOUDFLARED_VERSION=2024.2.1
RUN wget -q https://github.com/cloudflare/cloudflared/releases/download/${CLOUDFLARED_VERSION}/cloudflared-linux-amd64 -O /usr/local/bin/cloudflared && \
    chmod +x /usr/local/bin/cloudflared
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

### Production Setup

```yaml
version: '3.8'

services:
  dev-env:
    build: .
    container_name: dev-env
    ports:
      - "22:22"
    volumes:
      - ~/.ssh/authorized_keys:/home/developer/.ssh/authorized_keys:ro
      - dev-workspace:/home/developer/workspace
    environment:
      - DEV_USER=developer
      - SSH_PASSWORD_AUTH=no
    restart: always
    healthcheck:
      test: ["CMD", "pgrep", "-x", "sshd"]
      interval: 30s
      timeout: 5s
      retries: 3

volumes:
  dev-workspace:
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

Typical image size: ~200-250 MB

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push to the branch
5. Create a Pull Request

## License

MIT License - see LICENSE file for details.

## Support

- Issues: GitHub Issues
- Documentation: This README
- Community: Docker Community Forums
