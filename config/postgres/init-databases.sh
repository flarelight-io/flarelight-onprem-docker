#!/bin/bash
# PostgreSQL Multiple Database Initialization Script
# ==================================================
# This script creates multiple databases on first startup.
# Place in /docker-entrypoint-initdb.d/ directory.

set -e

# Function to create database if it doesn't exist
create_database() {
    local database=$1
    echo "Creating database: $database"
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" <<-EOSQL
        CREATE DATABASE $database;
EOSQL
}

# Parse the POSTGRES_MULTIPLE_DATABASES environment variable
# Expected format: db1,db2,db3
if [ -n "$POSTGRES_MULTIPLE_DATABASES" ]; then
    echo "============================================"
    echo "Creating multiple databases..."
    echo "============================================"

    for db in $(echo $POSTGRES_MULTIPLE_DATABASES | tr ',' ' '); do
        create_database $db
    done

    echo "============================================"
    echo "Database initialization complete!"
    echo "============================================"
fi
