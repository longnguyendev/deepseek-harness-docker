
FROM node:24-bookworm-slim

ARG DSH_VERSION=0.3.0-rc.3

ENV NODE_ENV=production \
    TZ=Asia/Ho_Chi_Minh \
    DSH_HOME=/dsh-home \
    HOME=/home/node \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

# Install Bash
RUN apt-get update \
    && apt-get install -y --no-install-recommends bash \
    && rm -rf /var/lib/apt/lists/*

# Install DeepSeek Harness, Playwright and Chromium
RUN npm install -g "@deepseek-ai/dsh@${DSH_VERSION}" pnpm playwright @playwright/mcp \
    && playwright install --with-deps chromium \
    && npm cache clean --force \
    && mkdir -p /dsh-home /workspace /app /ms-playwright \
    && chown -R node:node /dsh-home /workspace /app /ms-playwright

# Copy application files
COPY --chown=node:node docker-entrypoint.sh /app/docker-entrypoint.sh
COPY --chown=node:node proxy.mjs /app/proxy.mjs
COPY --chown=node:node init-playwright.sh /app/init-playwright.sh
COPY --chown=node:node playwright.patch.yml /app/playwright.patch.yml

# Set executable permissions
RUN chmod +x \
    /app/docker-entrypoint.sh \
    /app/init-playwright.sh

WORKDIR /workspace

USER node

EXPOSE 3080

# Explicitly use Bash for entrypoint
ENTRYPOINT ["/bin/bash", "/app/docker-entrypoint.sh"]
