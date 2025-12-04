FROM node:alpine AS build
WORKDIR /web
COPY tsconfig.json tsconfig.app.json tsconfig.node.json package*.json ./
RUN npm install
COPY src ./src
COPY public ./public
COPY index.html ./index.html
COPY vite.config.ts ./vite.config.ts

ENV VITE_BASE_PATH=/apps/env-var-demo
RUN NODE_OPTIONS=--max_old_space_size=4096 npm run build
RUN chmod -R +r dist


FROM nginx:alpine
RUN apk update && \
    apk upgrade && \
    apk add --no-cache gettext && \
    rm -rf /var/cache/apk/* 

COPY nginx/nginx.conf /etc/nginx/conf.d/default.conf.template

# ============================================================================
# Terraform-passed environment variables
# ============================================================================
# These environment variables are expected to be passed by Terraform at runtime
# via docker run -e or container environment configuration.
# Defaults are provided for local testing. Terraform will override these values.
# ============================================================================

# Application metadata
ENV VITE_APP_NAME=my-app
ENV VITE_APP_TITLE=my-app
ENV VITE_APP_DESCRIPTION="My Application"
ENV VITE_VERSION=1.0.0

# Environment configuration
ENV VITE_ENVIRONMENT=production
ENV VITE_ENV_NAME=production

# API configuration
ENV VITE_API_URL=https://api.example.com

# Feature flags and application settings
ENV VITE_FEATURE_FLAGS=feature1,feature2,feature3
ENV VITE_MAX_RETRIES=3
ENV VITE_ENABLE_LOGGING=true
ENV VITE_ALLOWED_ORIGINS=https://example.com,https://app.example.com

# HTML metadata
ENV VITE_HTML_LANG=en

COPY --from=build /web/dist /usr/share/nginx/html/apps/env-var-demo

COPY --chmod=755 nginx/init_env.sh /docker-entrypoint.d/init_env.sh

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]