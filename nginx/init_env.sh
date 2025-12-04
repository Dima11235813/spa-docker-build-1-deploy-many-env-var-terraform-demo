#!/bin/sh
set -e

###############################################################################
# init_env.sh
#
# This script runs automatically *before nginx starts* because the base nginx
# image's ENTRYPOINT executes all executable scripts in:
#
#     /docker-entrypoint.d/*.sh
#
# Purpose:
#   - Take template files containing ${VAR} placeholders
#   - Substitute values from environment variables using envsubst
#   - Write final files served by nginx (config.json, index.html)
#   - Log environment variables for debugging
#
# Template Examples:
#   config.template.json → config.json
#   index.template.html  → index.html
#
###############################################################################

# Get base path from environment variable (default to apps/env-var-demo)
BASE_PATH="${VITE_BASE_PATH:-apps/env-var-demo}"

# Remove leading slash if present and ensure it starts with /
BASE_PATH=$(echo "$BASE_PATH" | sed 's|^/||')
if [ "$BASE_PATH" != "" ]; then
    BASE_PATH="/${BASE_PATH}"
else
    BASE_PATH="/"
fi

TEMPLATE_DIR="/usr/share/nginx/html${BASE_PATH}"

echo
echo "[init_env] ==============================================================="
echo "[init_env] Starting initialization"
echo "[init_env] Base path: $BASE_PATH"
echo "[init_env] Template directory: $TEMPLATE_DIR"
echo "[init_env] ==============================================================="
echo

###############################################################################
# Log environment variables (sorted)
###############################################################################
echo "[init_env] Dumping environment variables:"
echo "-----------------------------------------"
env | sort
echo "-----------------------------------------"
echo "[init_env] End of environment variable dump"
echo

###############################################################################
# Log Terraform-passed VITE_* variables with their values
###############################################################################
echo "[init_env] Terraform-passed variables (VITE_*):"
echo "-----------------------------------------"
env | grep '^VITE_' | sort | while IFS='=' read -r key value; do
    echo "  $key=$value"
done
echo "-----------------------------------------"
echo "[init_env] Exporting VITE_* variables for envsubst..."
export $(env | grep '^VITE_' | xargs)
echo "[init_env] Variables exported"
echo

###############################################################################
# Helper: render a template file using envsubst
#
# Usage: render_file input_path output_path
###############################################################################
render_file() {
    input="$1"
    output="$2"

    if [ ! -f "$input" ]; then
        echo "[init_env] SKIP: $input (not found)"
        return
    fi

    echo "[init_env] Rendering:"
    echo "  input : $input"
    echo "  output: $output"

    # Log template content before substitution (first 10 lines)
    echo "[init_env] Template preview (first 10 lines):"
    head -n 10 "$input" | sed 's/^/  | /'
    echo

    # envsubst will substitute any ${VAR} encountered in the template
    envsubst < "$input" > "$output"

    echo "[init_env] ✓ Rendered → $output"
    
    # Log rendered content preview (first 10 lines)
    echo "[init_env] Rendered preview (first 10 lines):"
    head -n 10 "$output" | sed 's/^/  | /'
    echo
}

###############################################################################
# Render each template
###############################################################################

# config.json (optional)
render_file "$TEMPLATE_DIR/config.template.json" "$TEMPLATE_DIR/config.json"

# index.html (optional)
render_file "$TEMPLATE_DIR/index.template.html" "$TEMPLATE_DIR/index.html"

###############################################################################
# Process nginx config template if it exists
###############################################################################
NGINX_CONF_TEMPLATE="/etc/nginx/conf.d/default.conf.template"
NGINX_CONF="/etc/nginx/conf.d/default.conf"

if [ -f "$NGINX_CONF_TEMPLATE" ]; then
    echo "[init_env] Processing nginx config template..."
    echo "  input : $NGINX_CONF_TEMPLATE"
    echo "  output: $NGINX_CONF"
    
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
    echo "[init_env] ✓ Nginx config processed (base path: $NGINX_BASE_PATH)"
    echo
fi

###############################################################################
# Completion
###############################################################################

echo "[init_env] Initialization complete. Nginx will now start."
echo "[init_env] ==============================================================="
echo
