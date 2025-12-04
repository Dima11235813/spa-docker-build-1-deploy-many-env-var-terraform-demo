# Build stage
FROM node:alpine AS build

WORKDIR /web

# Copy package files
COPY tsconfig.json tsconfig.node.json package*.json ./

# Install dependencies
RUN npm install

# Copy source files
COPY . .

# Build the application
# VITE_BASE_PATH will be set at build time
ARG VITE_BASE_PATH=apps/env-var-demo
ENV VITE_BASE_PATH=$VITE_BASE_PATH

RUN npm run build

# Production stage
FROM nginx:alpine

# Install gettext package which provides envsubst command
# envsubst is used to replace ${VARIABLE} placeholders in template files
# with values from Terraform-passed environment variables at container startup
RUN apk update && \
    apk upgrade && \
    apk add --no-cache gettext && \
    rm -rf /var/cache/apk/* 

# Copy nginx configuration template
COPY nginx/nginx.conf /etc/nginx/conf.d/default.conf.template

# Copy built files from build stage
# The base path determines where files are placed
ARG VITE_BASE_PATH=apps/env-var-demo
ENV VITE_BASE_PATH=$VITE_BASE_PATH

# ============================================================================
# Terraform-passed environment variables
# ============================================================================
# These environment variables are expected to be passed by Terraform during
# the container deployment/build process. Defaults are provided for local
# testing and development purposes.
#
# Terraform would typically set these via:
#   docker build --build-arg VAR_NAME=value ...
#   or
#   docker run -e VAR_NAME=value ...
#
# The envsubst command in init_env.sh will replace ${VAR_NAME} placeholders
# in template files (config.json.template, index.html.template, nginx.conf)
# ============================================================================

# Application metadata
ENV VITE_APP_NAME=${VITE_APP_NAME:-my-app}
ENV VITE_APP_TITLE=${VITE_APP_TITLE:-my-app}
ENV VITE_APP_DESCRIPTION=${VITE_APP_DESCRIPTION:-"My Application"}
ENV VITE_VERSION=${VITE_VERSION:-1.0.0}

# Environment configuration
ENV VITE_ENVIRONMENT=${VITE_ENVIRONMENT:-production}
ENV VITE_ENV_NAME=${VITE_ENV_NAME:-production}

# API configuration
ENV VITE_API_URL=${VITE_API_URL:-https://api.example.com}

# Feature flags and application settings
ENV VITE_FEATURE_FLAGS=${VITE_FEATURE_FLAGS:-feature1,feature2,feature3}
ENV VITE_MAX_RETRIES=${VITE_MAX_RETRIES:-3}
ENV VITE_ENABLE_LOGGING=${VITE_ENABLE_LOGGING:-true}
ENV VITE_ALLOWED_ORIGINS=${VITE_ALLOWED_ORIGINS:-https://example.com,https://app.example.com}

# HTML metadata
ENV VITE_HTML_LANG=${VITE_HTML_LANG:-en}

# Copy the dist files to a temporary location first
COPY --from=build /web/dist /tmp/dist

# Copy config.json template from build stage
COPY --from=build /web/public/config.json /tmp/config.template.json

# Copy the built index.html - it will have Vite's processed script tags but our tokens preserved
# We'll use it as a template and process it at runtime
COPY --from=build /web/dist/index.html /tmp/index.template.html

# Create the directory structure based on base path and move files
# Get base path without leading slash for directory structure
RUN BASE_PATH=$(echo "${VITE_BASE_PATH}" | sed 's|^/||') && \
    if [ -n "$BASE_PATH" ]; then \
        mkdir -p /usr/share/nginx/html/${BASE_PATH} && \
        cp -r /tmp/dist/* /usr/share/nginx/html/${BASE_PATH}/ && \
        cp /tmp/config.template.json /usr/share/nginx/html/${BASE_PATH}/config.json && \
        cp /tmp/index.html /usr/share/nginx/html/${BASE_PATH}/index.html; \
    else \
        cp -r /tmp/dist/* /usr/share/nginx/html/ && \
        cp /tmp/config.json /usr/share/nginx/html/config.json && \
        cp /tmp/index.html /usr/share/nginx/html/index.html; \
    fi && \
    rm -rf /tmp/dist /tmp/config.json /tmp/index.html

# Note: The built index.html from dist/ will be replaced by the processed template at runtime

# Copy startup scripts
# COPY nginx/entrypoint.sh /entrypoint.sh
# COPY nginx/init_env.sh /init_env.sh

# Make scripts executable
# RUN chmod +x /entrypoint.sh /init_env.sh
COPY --chmod=755 nginx/init_env.sh /docker-entrypoint.d/init_env.sh

# Optional: you can override this to customize which files get token-replaced
# ENV TEMPLATE_FILES="/usr/share/nginx/html/index.html /usr/share/nginx/html/config.template.json"

# Expose port 80
EXPOSE 80

# Set the entrypoint to our env-injection script
# It will:
#   - run init_env.sh to process config.json template with envsubst
#   - process nginx config template
#   - then exec nginx
# ENTRYPOINT ["/entrypoint.sh"]

# Default command starts nginx in foreground
CMD ["nginx", "-g", "daemon off;"]