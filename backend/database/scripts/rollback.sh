#!/bin/bash

###############################################################################
# Database Rollback Script
# Convenience wrapper for rolling back migrations
###############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo -e "${YELLOW}CompanyCam Database Rollback Tool${NC}"
echo "===================================="
echo ""

# Default rollback count
ROLLBACK_COUNT=1
DRY_RUN=false

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --count)
            ROLLBACK_COUNT="$2"
            shift 2
            ;;
        --all)
            ROLLBACK_COUNT="all"
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        --help)
            echo "Usage: ./rollback.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --count N       Rollback N migrations (default: 1)"
            echo "  --all           Rollback all migrations"
            echo "  --dry-run       Show what would be executed without running"
            echo "  --help          Show this help message"
            echo ""
            echo "Examples:"
            echo "  ./rollback.sh                 # Rollback last migration"
            echo "  ./rollback.sh --count 3       # Rollback last 3 migrations"
            echo "  ./rollback.sh --all           # Rollback all migrations"
            echo "  ./rollback.sh --dry-run       # Preview rollback"
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Confirm rollback
if [ "$DRY_RUN" = false ]; then
    if [ "$ROLLBACK_COUNT" = "all" ]; then
        echo -e "${RED}WARNING: This will rollback ALL migrations!${NC}"
    else
        echo -e "${YELLOW}This will rollback the last $ROLLBACK_COUNT migration(s)${NC}"
    fi
    echo ""
    read -p "Are you sure you want to continue? (yes/no): " -r
    echo ""
    if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
        echo "Rollback cancelled."
        exit 0
    fi
fi

# Build command
CMD="$SCRIPT_DIR/migrate.sh --down"

if [ "$ROLLBACK_COUNT" != "all" ]; then
    CMD="$CMD --count $ROLLBACK_COUNT"
fi

if [ "$DRY_RUN" = true ]; then
    CMD="$CMD --dry-run"
fi

# Execute rollback
echo -e "${GREEN}Executing rollback...${NC}"
echo ""

exec $CMD
