# Flarelight On-Premises Docker Deployment

This repository contains everything needed to deploy Flarelight on-premises using Docker.

## Prerequisites

- **Docker Engine** 24.0+ with Docker Compose V2
- **Flarelight licence key** (contact sales@flarelight.io)
- **Azure Container Registry access** (provided with licence)
- **Minimum hardware**: 4 CPU cores, 16GB RAM, 100GB storage

## Quick Start

### 1. Clone and Configure

```bash
# Clone this repository
git clone https://github.com/flarelight-io/flarelight-onprem-docker.git
cd flarelight-onprem-docker

# Run setup script
./scripts/setup.sh      # Linux/Mac
# or
.\scripts\setup.ps1     # Windows PowerShell
```

### 2. Edit Configuration

Edit `.env` file with your settings:

```bash
# Required settings
FLARELIGHT_LICENCE=XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX

# Generate secure passwords
POSTGRES_PASSWORD=<generate-secure-password>
KC_BOOTSTRAP_ADMIN_PASSWORD=<generate-secure-password>
ACTIVEMQ_PASSWORD=<generate-secure-password>
NEXTAUTH_SECRET=<generate-random-secret>
```

Generate secure passwords:
```bash
# Generate random password
openssl rand -base64 32 | tr -dc 'a-zA-Z0-9' | head -c 32

# Generate SEQ password hash
echo 'YourPassword' | docker run --rm -i datalust/seq config hash
```

### 3. Start Flarelight

```bash
docker compose up -d
```

### 4. Access Your Instance

Once started, your Flarelight instance will be available at:

| Service | URL |
|---------|-----|
| Subscription App | `http://localhost:6100` |
| Control Centre | `http://localhost:4000` |
| Subscription API | `http://localhost:5001` |
| Control Centre API | `http://localhost:5000` |
| Keycloak | `http://localhost:8081` |
| Seq Logs UI | `http://localhost:8082` |
| ActiveMQ Console | `http://localhost:8161` |

## Architecture

```
┌──────────────┐ ┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ :6100        │ │ :4000        │ │ :5001        │ │ :8081        │
│ Subscription │ │ Control      │ │ Subscription │ │ Keycloak     │
│ App UI       │ │ Centre UI    │ │ API          │ │              │
└──────────────┘ └──────────────┘ └──────────────┘ └──────────────┘
                                        │
        ┌───────────────────────────────┼───────────────────────┐
        │                               │                       │
        ▼                               ▼                       ▼
┌──────────────┐                ┌──────────────┐         ┌──────────────┐
│ Background   │                │ Scheduler    │         │ Report Gen   │
│ Service      │                │              │         │              │
└──────────────┘                └──────────────┘         └──────────────┘
        │                               │                       │
        └───────────────────────────────┼───────────────────────┘
                                        │
   ┌────────────────────────────────────┼────────────────────────────────┐
   │                                    │                                │
   ▼                                    ▼                                ▼
┌──────────────┐                ┌──────────────┐                ┌──────────────┐
│ PostgreSQL   │                │ ActiveMQ     │                │ SEQ          │
│ :5432        │                │ :61616/:8161 │                │ :5341/:8082  │
└──────────────┘                └──────────────┘                └──────────────┘
```

## Services

### Application Services

| Service | Description | Host Port |
|---------|-------------|-----------|
| `controlcentre-ui` | Admin dashboard for managing subscriptions | 4000 |
| `subscription-ui` | Main application interface | 6100 |
| `controlcentre-api` | Control Centre backend API | 5000 |
| `subscription-api` | Subscription App backend API | 5001 |
| `subscription-background` | Background job processor | — |
| `subscription-scheduler` | Scheduled task executor | — |
| `subscription-reportgen` | PDF report generator | 5002 |
| `subscription-integration` | External API integration | 5003 |

### Infrastructure Services

| Service | Description | Host Port |
|---------|-------------|-----------|
| `postgres` | PostgreSQL 16 database | 5432 |
| `activemq` | ActiveMQ Artemis message broker | 61616, 8161 |
| `seq` | Centralized logging | 5341, 8082 |
| `keycloak` | Identity and access management | 8081 |
| `clamav` | Antivirus scanning | — |

## Production Deployment

For production deployments with a custom domain and automatic TLS certificates, use the production overlay:

### 1. Configure Domain Settings

Add these to your `.env` file:

```bash
FLARELIGHT_DOMAIN=example.com
TRAEFIK_ACME_EMAIL=admin@example.com
```

### 2. Configure DNS

Configure the following DNS records pointing to your server:

| Record | Type | Value |
|--------|------|-------|
| `app.your-domain.com` | A | `<server-ip>` |
| `admin.your-domain.com` | A | `<server-ip>` |
| `api.your-domain.com` | A | `<server-ip>` |
| `auth.your-domain.com` | A | `<server-ip>` |
| `logs.your-domain.com` | A | `<server-ip>` |

Or use a wildcard record:

| Record | Type | Value |
|--------|------|-------|
| `*.your-domain.com` | A | `<server-ip>` |

### 3. Start with Production Overlay

```bash
docker compose -f docker-compose.yml -f docker-compose.production.yml up -d
```

This adds a Traefik reverse proxy with automatic Let's Encrypt SSL certificates and routes traffic by subdomain:

| Service | URL |
|---------|-----|
| Subscription App | `https://app.your-domain.com` |
| Control Centre | `https://admin.your-domain.com` |
| API | `https://api.your-domain.com` |
| Authentication | `https://auth.your-domain.com` |
| Logs | `https://logs.your-domain.com` |

## Configuration Reference

### Environment Variables

See `.env.example` for all available configuration options.

#### Database

| Variable | Description |
|----------|-------------|
| `POSTGRES_USER` | PostgreSQL username |
| `POSTGRES_PASSWORD` | PostgreSQL password |

#### Authentication

| Variable | Description |
|----------|-------------|
| `KC_BOOTSTRAP_ADMIN_USERNAME` | Keycloak admin username |
| `KC_BOOTSTRAP_ADMIN_PASSWORD` | Keycloak admin password |
| `KEYCLOAK_CLIENT_SECRET` | OAuth client secret |
| `NEXTAUTH_SECRET` | NextAuth session secret |

#### Email (SMTP)

| Variable | Description |
|----------|-------------|
| `FLARELIGHT_EMAIL_PROVIDER` | `SMTP` or `AzureCommunicationServices` |
| `FLARELIGHT_EMAIL_SMTP_HOST` | SMTP server hostname |
| `FLARELIGHT_EMAIL_SMTP_PORT` | SMTP server port (usually 587) |
| `FLARELIGHT_EMAIL_SMTP_USER` | SMTP username |
| `FLARELIGHT_EMAIL_SMTP_PASSWORD` | SMTP password |
| `FLARELIGHT_EMAIL_SENDER` | From email address |

#### Production Only

| Variable | Description |
|----------|-------------|
| `FLARELIGHT_DOMAIN` | Your domain name (e.g., `example.com`) |
| `TRAEFIK_ACME_EMAIL` | Email for Let's Encrypt certificates |

## Operations

### Viewing Logs

```bash
# All services
docker compose logs -f

# Specific service
docker compose logs -f subscription-api

# SEQ web interface
# Visit http://localhost:8082
```

### Backup

```bash
# Run backup script
./scripts/backup.sh

# Backup with cleanup (remove backups older than 7 days)
./scripts/backup.sh ./backups --cleanup
```

### Updating

```bash
# Pull latest images
docker compose pull

# Restart with new images
docker compose up -d
```

### Stopping

```bash
# Stop all services (preserves data)
docker compose down

# Stop and remove volumes (WARNING: deletes all data)
docker compose down -v
```

## Troubleshooting

### Services Won't Start

1. Check Docker is running: `docker info`
2. Check logs: `docker compose logs`
3. Verify .env configuration
4. Ensure required ports are available

### Database Connection Issues

1. Check PostgreSQL is running: `docker compose ps postgres`
2. Verify password in .env
3. Check logs: `docker compose logs postgres`

### Authentication Issues

1. Verify Keycloak is running: `docker compose ps keycloak`
2. Check redirect URIs in Keycloak admin console
3. Verify KEYCLOAK_CLIENT_SECRET matches realm configuration

### SSL Certificate Issues (Production Only)

1. Ensure DNS is properly configured
2. Check Traefik logs: `docker compose logs traefik`
3. Verify ACME email is set in .env
4. Wait for Let's Encrypt rate limits to reset

### Can't Pull Images

1. Login to Azure Container Registry:
   ```bash
   az acr login --name flarelightio
   # or
   docker login flarelightio.azurecr.io
   ```

## Data Locations

| Data | Location |
|------|----------|
| PostgreSQL data | `./volumes/postgres-data/` |
| ActiveMQ data | `./volumes/activemq-data/` |
| SEQ logs | `./volumes/seq-data/` |
| ClamAV signatures | `./volumes/clamav-data/` |
| Uploaded files | `./volumes/uploads/` |
| SSL certificates (production) | `traefik-certs` Docker volume |

## Security Considerations

1. **Change all default passwords** before deployment
2. **Keep .env secure** - never commit to version control
3. **Regular backups** - use the backup script
4. **Update regularly** - pull latest images monthly
5. **Firewall** - in production, only expose ports 80 and 443
6. **Network isolation** - services communicate via internal Docker network

## Support

- Documentation: https://docs.flarelight.cloud
- Email: support@flarelight.io
- Issues: https://github.com/flarelight-io/flarelight-onprem-docker/issues

## License

Flarelight is proprietary software. Use requires a valid licence key.
Contact sales@flarelight.io for licensing information.
