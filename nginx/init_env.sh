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
VITE_VARS=$(env | grep '^VITE_' | sort)
if [ -z "$VITE_VARS" ]; then
    echo "  (none found - using Dockerfile ENV defaults)"
    echo "[init_env] ⚠ WARNING: No VITE_* variables found in environment!"
    echo "[init_env] Using default values from Dockerfile ENV statements."
else
    echo "$VITE_VARS" | while IFS='=' read -r key value; do
        echo "  $key=$value"
    done
    echo "[init_env] Found VITE_* variables - these will be used for substitution"
fi
echo "-----------------------------------------"
echo "[init_env] Variables are already in environment (from Dockerfile ENV or Terraform -e flags)"
echo "[init_env] envsubst will use these automatically - no explicit export needed"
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

    # Use a temporary file to avoid truncation when input and output are the same
    # envsubst will substitute any ${VAR} encountered in the template
    if [ "$input" = "$output" ]; then
        # If input and output are the same, use a temp file
        temp_output="${output}.tmp"
        envsubst < "$input" > "$temp_output"
        mv "$temp_output" "$output"
    else
        # If they're different, we can write directly
        envsubst < "$input" > "$output"
    fi

    echo "[init_env] ✓ Rendered → $output"
    
    # Log rendered content preview (first 10 lines)
    echo "[init_env] Rendered preview (first 10 lines):"
    head -n 10 "$output" | sed 's/^/  | /'
    echo
}

###############################################################################
# Render each template
###############################################################################

render_file "$TEMPLATE_DIR/config.json" "$TEMPLATE_DIR/config.json"
render_file "$TEMPLATE_DIR/index.html" "$TEMPLATE_DIR/index.html"

###############################################################################
# Completion
###############################################################################

echo "[init_env] Initialization complete. Nginx will now start."
echo "[init_env] ==============================================================="
echo
