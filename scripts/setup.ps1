# Flarelight On-Prem Setup Script (Windows)
# ==========================================

$ErrorActionPreference = "Stop"

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$ProjectDir = Split-Path -Parent $ScriptDir

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "Flarelight On-Prem Setup" -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan
Write-Host ""

# Check for Docker
try {
    $dockerVersion = docker --version
    Write-Host "Docker version: $dockerVersion"
} catch {
    Write-Host "ERROR: Docker is not installed. Please install Docker Desktop first." -ForegroundColor Red
    Write-Host "Visit: https://docs.docker.com/desktop/install/windows-install/"
    exit 1
}

# Check for Docker Compose
try {
    $composeVersion = docker compose version
    Write-Host "Docker Compose version: $composeVersion"
} catch {
    Write-Host "ERROR: Docker Compose is not available." -ForegroundColor Red
    Write-Host "Please ensure Docker Desktop is installed with Compose V2."
    exit 1
}

Write-Host ""

# Check for .env file
$envFile = Join-Path $ProjectDir ".env"
$envExampleFile = Join-Path $ProjectDir ".env.example"

if (-not (Test-Path $envFile)) {
    Write-Host "No .env file found. Creating from .env.example..."
    Copy-Item $envExampleFile $envFile
    Write-Host ""
    Write-Host "IMPORTANT: Please edit .env and configure your settings before continuing." -ForegroundColor Yellow
    Write-Host "At minimum, you must set:" -ForegroundColor Yellow
    Write-Host "  - FLARELIGHT_LICENCE"
    Write-Host "  - All passwords (replace CHANGE_ME values)"
    Write-Host ""
    Write-Host "After editing .env, run this script again."
    exit 0
}

# Load and validate .env
$envVars = @{}
Get-Content $envFile | ForEach-Object {
    if ($_ -match "^\s*([^#][^=]+)=(.*)$") {
        $envVars[$matches[1].Trim()] = $matches[2].Trim()
    }
}

$missingVars = @()

if (-not $envVars["FLARELIGHT_LICENCE"]) { $missingVars += "FLARELIGHT_LICENCE" }
if (-not $envVars["POSTGRES_PASSWORD"] -or $envVars["POSTGRES_PASSWORD"] -eq "CHANGE_ME_GENERATE_SECURE_PASSWORD") { $missingVars += "POSTGRES_PASSWORD" }
if (-not $envVars["KC_BOOTSTRAP_ADMIN_PASSWORD"] -or $envVars["KC_BOOTSTRAP_ADMIN_PASSWORD"] -eq "CHANGE_ME_GENERATE_SECURE_PASSWORD") { $missingVars += "KC_BOOTSTRAP_ADMIN_PASSWORD" }
if (-not $envVars["ACTIVEMQ_PASSWORD"] -or $envVars["ACTIVEMQ_PASSWORD"] -eq "CHANGE_ME_GENERATE_SECURE_PASSWORD") { $missingVars += "ACTIVEMQ_PASSWORD" }
if (-not $envVars["NEXTAUTH_SECRET"] -or $envVars["NEXTAUTH_SECRET"] -eq "CHANGE_ME_GENERATE_RANDOM_SECRET") { $missingVars += "NEXTAUTH_SECRET" }

if ($missingVars.Count -gt 0) {
    Write-Host "ERROR: The following required variables are not configured in .env:" -ForegroundColor Red
    foreach ($var in $missingVars) {
        Write-Host "  - $var" -ForegroundColor Red
    }
    Write-Host ""
    Write-Host "Please edit .env and configure these values."
    exit 1
}

Write-Host "Configuration validated." -ForegroundColor Green
Write-Host ""

# Create volume directories
Write-Host "Creating volume directories..."
$volumeDirs = @(
    "volumes\postgres-data",
    "volumes\activemq-data",
    "volumes\seq-data",
    "volumes\clamav-data",
    "volumes\uploads"
)

foreach ($dir in $volumeDirs) {
    $fullPath = Join-Path $ProjectDir $dir
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
    }
}

Write-Host "Volume directories created." -ForegroundColor Green
Write-Host ""

# Check ACR access
Write-Host "Checking Azure Container Registry access..."
$pullResult = docker pull flarelightio.azurecr.io/flarelight/clamav:latest 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "Unable to pull images from Azure Container Registry." -ForegroundColor Yellow
    Write-Host "Please login to ACR first:" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "  Option 1 (Azure CLI):"
    Write-Host "    az acr login --name flarelightio"
    Write-Host ""
    Write-Host "  Option 2 (Docker login):"
    Write-Host "    docker login flarelightio.azurecr.io -u <username> -p <password>"
    Write-Host ""
    Write-Host "After logging in, run this script again."
    exit 1
}
Write-Host "ACR access confirmed." -ForegroundColor Green
Write-Host ""

# Pull images
Write-Host "Pulling Docker images (this may take a while)..."
Set-Location $ProjectDir
docker compose pull

Write-Host ""
Write-Host "============================================" -ForegroundColor Green
Write-Host "Setup Complete!" -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Green
Write-Host ""
Write-Host "Your Flarelight instance will be available at:"
Write-Host "  - App:            http://localhost:6100"
Write-Host "  - Control Centre: http://localhost:4000"
Write-Host "  - Keycloak:       http://localhost:8081"
Write-Host "  - Seq Logs:       http://localhost:8082"
Write-Host "  - ActiveMQ:       http://localhost:8161"
Write-Host ""
Write-Host "To start Flarelight:"
Write-Host "  cd $ProjectDir"
Write-Host "  docker compose up -d"
Write-Host ""
Write-Host "To view logs:"
Write-Host "  docker compose logs -f"
Write-Host ""
Write-Host "To stop Flarelight:"
Write-Host "  docker compose down"
Write-Host ""
Write-Host "For production deployment with a custom domain and TLS, see:"
Write-Host "  docker compose -f docker-compose.yml -f docker-compose.production.yml up -d"
Write-Host ""
