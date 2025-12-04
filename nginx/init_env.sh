#!/bin/sh
set -e

echo "=========================================="
echo "init_env.sh - Starting environment variable processing"
echo "=========================================="

# Get base path from environment variable (default to apps/env-var-demo)
BASE_PATH="${VITE_BASE_PATH:-apps/env-var-demo}"

# Remove leading slash if present and ensure it starts with /
BASE_PATH=$(echo "$BASE_PATH" | sed 's|^/||')
if [ "$BASE_PATH" != "" ]; then
    BASE_PATH="/${BASE_PATH}"
fi

echo "Base path: $BASE_PATH"

# Export all VITE_* variables so envsubst can use them
echo ""
echo "Environment variables (VITE_*):"
echo "----------------------------------------"
env | grep '^VITE_' | sort | while IFS='=' read -r key value; do
    # Mask sensitive values if needed (optional)
    echo "  $key=$value"
done
export $(env | grep '^VITE_' | xargs)
echo "----------------------------------------"
echo ""

# Process config.json template
CONFIG_INPUT="/usr/share/nginx/html${BASE_PATH}/config.json.template"
CONFIG_OUTPUT="/usr/share/nginx/html${BASE_PATH}/config.json"

if [ -f "$CONFIG_INPUT" ]; then
    echo "Processing config.json template..."
    echo "  Input:  $CONFIG_INPUT"
    echo "  Output: $CONFIG_OUTPUT"
    envsubst < "$CONFIG_INPUT" > "$CONFIG_OUTPUT"
    echo "✓ Config.json processed successfully"
    echo ""
    echo "Final config.json content:"
    echo "----------------------------------------"
    cat "$CONFIG_OUTPUT"
    echo "----------------------------------------"
    echo ""
else
    echo "⚠ Warning: Config template not found at $CONFIG_INPUT"
fi

# Process index.html template
INDEX_INPUT="/usr/share/nginx/html${BASE_PATH}/index.html.template"
INDEX_OUTPUT="/usr/share/nginx/html${BASE_PATH}/index.html"

if [ -f "$INDEX_INPUT" ]; then
    echo "Processing index.html template..."
    echo "  Input:  $INDEX_INPUT"
    echo "  Output: $INDEX_OUTPUT"
    envsubst < "$INDEX_INPUT" > "$INDEX_OUTPUT"
    echo "✓ Index.html processed successfully"
    echo ""
    echo "Final index.html (first 20 lines):"
    echo "----------------------------------------"
    head -n 20 "$INDEX_OUTPUT"
    echo "... (truncated)"
    echo "----------------------------------------"
    echo ""
else
    echo "⚠ Warning: Index.html template not found at $INDEX_INPUT"
    # If template doesn't exist, check if there's a built index.html we should keep
    if [ ! -f "/usr/share/nginx/html${BASE_PATH}/index.html" ]; then
        echo "⚠ Error: No index.html found at all!"
    fi
fi

# Process nginx config if it has template variables
NGINX_CONF_TEMPLATE="/etc/nginx/conf.d/default.conf.template"
NGINX_CONF="/etc/nginx/conf.d/default.conf"

if [ -f "$NGINX_CONF_TEMPLATE" ]; then
    echo "Processing nginx config template..."
    # Ensure VITE_BASE_PATH starts with / for nginx location blocks
    NGINX_BASE_PATH="${VITE_BASE_PATH:-apps/env-var-demo}"
    NGINX_BASE_PATH=$(echo "$NGINX_BASE_PATH" | sed 's|^/||')
    if [ -n "$NGINX_BASE_PATH" ]; then
        NGINX_BASE_PATH="/${NGINX_BASE_PATH}"
    else
        NGINX_BASE_PATH="/"
    fi
    export VITE_BASE_PATH="$NGINX_BASE_PATH"
    envsubst < "$NGINX_CONF_TEMPLATE" > "$NGINX_CONF"
    echo "✓ Nginx config processed with base path: $NGINX_BASE_PATH"
    echo ""
fi

echo "=========================================="
echo "init_env.sh - Environment processing complete"
echo "=========================================="
echo ""

