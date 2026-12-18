
FROM node:24-bookworm-slim

ARG DSH_VERSION=0.3.0-rc.3

ENV NODE_ENV=production \
    TZ=Asia/Ho_Chi_Minh \
    DSH_HOME=/dsh-home \
    HOME=/home/node \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright

RUN npm install -g "@deepseek-ai/dsh@${DSH_VERSION}" pnpm playwright @playwright/mcp \
    && playwright install --with-deps chromium \
    && npm cache clean --force \
    && mkdir -p /dsh-home /workspace /app /ms-playwright \
    && chown -R node:node /dsh-home /workspace /app /ms-playwright

COPY --chown=node:node docker-entrypoint.sh /app/docker-entrypoint.sh
COPY --chown=node:node proxy.mjs /app/proxy.mjs
COPY --chown=node:node init-playwright.sh /app/init-playwright.sh
COPY --chown=node:node playwright.patch.yml /app/playwright.patch.yml

RUN chmod +x \
    /app/docker-entrypoint.sh \
    /app/init-playwright.sh

WORKDIR /workspace

USER node

EXPOSE 3080

ENTRYPOINT ["/app/docker-entrypoint.sh"]
