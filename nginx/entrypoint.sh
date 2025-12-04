#!/bin/sh
set -e

echo "Starting entrypoint script..."

# Run init_env.sh to process template files
if [ -f /init_env.sh ]; then
    echo "Running init_env.sh..."
    /init_env.sh
else
    echo "Warning: /init_env.sh not found, skipping environment variable processing"
fi

# Start nginx in foreground
echo "Starting nginx..."
exec nginx -g "daemon off;"

