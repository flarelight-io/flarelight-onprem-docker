#!/bin/bash
# Flarelight On-Prem Setup Script (Linux/Mac)
# ============================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"

echo "============================================"
echo "Flarelight On-Prem Setup"
echo "============================================"
echo ""

# Check for Docker
if ! command -v docker &> /dev/null; then
    echo "ERROR: Docker is not installed. Please install Docker first."
    echo "Visit: https://docs.docker.com/get-docker/"
    exit 1
fi

# Check for Docker Compose
if ! docker compose version &> /dev/null; then
    echo "ERROR: Docker Compose is not installed or not available."
    echo "Please ensure you have Docker Compose V2 installed."
    exit 1
fi

echo "Docker version: $(docker --version)"
echo "Docker Compose version: $(docker compose version)"
echo ""

# Check for .env file
if [ ! -f "$PROJECT_DIR/.env" ]; then
    echo "No .env file found. Creating from .env.example..."
    cp "$PROJECT_DIR/.env.example" "$PROJECT_DIR/.env"
    echo ""
    echo "IMPORTANT: Please edit .env and configure your settings before continuing."
    echo "At minimum, you must set:"
    echo "  - FLARELIGHT_LICENCE"
    echo "  - All passwords (replace CHANGE_ME values)"
    echo ""
    echo "After editing .env, run this script again."
    exit 0
fi

# Validate required variables
source "$PROJECT_DIR/.env"

MISSING_VARS=()
[ -z "$FLARELIGHT_LICENCE" ] && MISSING_VARS+=("FLARELIGHT_LICENCE")
[ -z "$POSTGRES_PASSWORD" ] || [ "$POSTGRES_PASSWORD" = "CHANGE_ME_GENERATE_SECURE_PASSWORD" ] && MISSING_VARS+=("POSTGRES_PASSWORD")
[ -z "$KC_BOOTSTRAP_ADMIN_PASSWORD" ] || [ "$KC_BOOTSTRAP_ADMIN_PASSWORD" = "CHANGE_ME_GENERATE_SECURE_PASSWORD" ] && MISSING_VARS+=("KC_BOOTSTRAP_ADMIN_PASSWORD")
[ -z "$ACTIVEMQ_PASSWORD" ] || [ "$ACTIVEMQ_PASSWORD" = "CHANGE_ME_GENERATE_SECURE_PASSWORD" ] && MISSING_VARS+=("ACTIVEMQ_PASSWORD")
[ -z "$NEXTAUTH_SECRET" ] || [ "$NEXTAUTH_SECRET" = "CHANGE_ME_GENERATE_RANDOM_SECRET" ] && MISSING_VARS+=("NEXTAUTH_SECRET")

if [ ${#MISSING_VARS[@]} -gt 0 ]; then
    echo "ERROR: The following required variables are not configured in .env:"
    for var in "${MISSING_VARS[@]}"; do
        echo "  - $var"
    done
    echo ""
    echo "Please edit .env and configure these values."
    exit 1
fi

echo "Configuration validated."
echo ""

# Create volume directories
echo "Creating volume directories..."
mkdir -p "$PROJECT_DIR/volumes/postgres-data"
mkdir -p "$PROJECT_DIR/volumes/activemq-data"
mkdir -p "$PROJECT_DIR/volumes/seq-data"
mkdir -p "$PROJECT_DIR/volumes/clamav-data"
mkdir -p "$PROJECT_DIR/volumes/uploads"

# Set permissions
chmod 755 "$PROJECT_DIR/volumes"
chmod -R 755 "$PROJECT_DIR/volumes/"

echo "Volume directories created."
echo ""

# Login to ACR if needed
echo "Checking Azure Container Registry access..."
if ! docker pull flarelightio.azurecr.io/flarelight/clamav:latest &> /dev/null; then
    echo ""
    echo "Unable to pull images from Azure Container Registry."
    echo "Please login to ACR first:"
    echo ""
    echo "  Option 1 (Azure CLI):"
    echo "    az acr login --name flarelightio"
    echo ""
    echo "  Option 2 (Docker login):"
    echo "    docker login flarelightio.azurecr.io -u <username> -p <password>"
    echo ""
    echo "After logging in, run this script again."
    exit 1
fi
echo "ACR access confirmed."
echo ""

# Pull images
echo "Pulling Docker images (this may take a while)..."
cd "$PROJECT_DIR"
docker compose pull

echo ""
echo "============================================"
echo "Setup Complete!"
echo "============================================"
echo ""
echo "Your Flarelight instance will be available at:"
echo "  - App:            http://localhost:6100"
echo "  - Control Centre: http://localhost:4000"
echo "  - Keycloak:       http://localhost:8081"
echo "  - Seq Logs:       http://localhost:8082"
echo "  - ActiveMQ:       http://localhost:8161"
echo ""
echo "To start Flarelight:"
echo "  cd $PROJECT_DIR"
echo "  docker compose up -d"
echo ""
echo "To view logs:"
echo "  docker compose logs -f"
echo ""
echo "To stop Flarelight:"
echo "  docker compose down"
echo ""
echo "For production deployment with a custom domain and TLS, see:"
echo "  docker compose -f docker-compose.yml -f docker-compose.production.yml up -d"
echo ""
