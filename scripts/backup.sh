#!/bin/bash
# Flarelight Database Backup Script
# ==================================

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="${1:-$PROJECT_DIR/backups}"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Load environment variables
if [ -f "$PROJECT_DIR/.env" ]; then
    source "$PROJECT_DIR/.env"
else
    echo "ERROR: .env file not found"
    exit 1
fi

echo "============================================"
echo "Flarelight Database Backup"
echo "============================================"
echo ""
echo "Backup directory: $BACKUP_DIR"
echo "Timestamp: $TIMESTAMP"
echo ""

# Create backup directory
mkdir -p "$BACKUP_DIR"

# Check if postgres container is running
if ! docker ps --format '{{.Names}}' | grep -q "flarelight-postgres"; then
    echo "ERROR: PostgreSQL container is not running"
    exit 1
fi

# Backup each database
DATABASES=("controlcentre" "schedulerdb" "keycloak")

for DB in "${DATABASES[@]}"; do
    echo "Backing up database: $DB"
    BACKUP_FILE="$BACKUP_DIR/${DB}_${TIMESTAMP}.sql.gz"

    docker exec flarelight-postgres pg_dump \
        -U "$POSTGRES_USER" \
        -d "$DB" \
        --no-owner \
        --no-acl \
        | gzip > "$BACKUP_FILE"

    if [ $? -eq 0 ]; then
        SIZE=$(ls -lh "$BACKUP_FILE" | awk '{print $5}')
        echo "  -> $BACKUP_FILE ($SIZE)"
    else
        echo "  -> ERROR: Failed to backup $DB"
    fi
done

# Also backup tenant databases (list from controlcentre)
echo ""
echo "Checking for tenant databases..."
TENANT_DBS=$(docker exec flarelight-postgres psql \
    -U "$POSTGRES_USER" \
    -d "controlcentre" \
    -t \
    -c "SELECT \"DatabaseName\" FROM \"Subscriptions\" WHERE \"DatabaseName\" IS NOT NULL AND \"DatabaseName\" != '';" 2>/dev/null || echo "")

if [ -n "$TENANT_DBS" ]; then
    for TENANT_DB in $TENANT_DBS; do
        TENANT_DB=$(echo "$TENANT_DB" | tr -d ' ')
        if [ -n "$TENANT_DB" ]; then
            echo "Backing up tenant database: $TENANT_DB"
            BACKUP_FILE="$BACKUP_DIR/${TENANT_DB}_${TIMESTAMP}.sql.gz"

            docker exec flarelight-postgres pg_dump \
                -U "$POSTGRES_USER" \
                -d "$TENANT_DB" \
                --no-owner \
                --no-acl \
                2>/dev/null | gzip > "$BACKUP_FILE"

            if [ $? -eq 0 ] && [ -s "$BACKUP_FILE" ]; then
                SIZE=$(ls -lh "$BACKUP_FILE" | awk '{print $5}')
                echo "  -> $BACKUP_FILE ($SIZE)"
            else
                rm -f "$BACKUP_FILE"
                echo "  -> Skipped (database may not exist)"
            fi
        fi
    done
else
    echo "No tenant databases found."
fi

echo ""
echo "============================================"
echo "Backup Complete!"
echo "============================================"
echo ""
echo "Backups saved to: $BACKUP_DIR"
echo ""

# Optional: Clean up old backups (keep last 7 days)
if [ "$2" = "--cleanup" ]; then
    echo "Cleaning up backups older than 7 days..."
    find "$BACKUP_DIR" -name "*.sql.gz" -mtime +7 -delete
    echo "Done."
fi
