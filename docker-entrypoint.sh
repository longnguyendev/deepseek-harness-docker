
#!/bin/bash
set -e

: "${PUBLIC_HOST:?PUBLIC_HOST is required}"

# Initialize Playwright MCP configuration
/app/init-playwright.sh

# Start DeepSeek Harness
dsh web \
  --no-open \
  --host 127.0.0.1 \
  --port 3081 \
  --public-url "https://${PUBLIC_HOST}/" \
  --trusted-host "${PUBLIC_HOST}" &

DSH_PID=$!

# Start reverse proxy
node /app/proxy.mjs &
PROXY_PID=$!

cleanup() {
  kill "$DSH_PID" "$PROXY_PID" 2>/dev/null || true
  wait || true
}

trap cleanup SIGTERM SIGINT

wait -n "$DSH_PID" "$PROXY_PID"
STATUS=$?

cleanup
exit "$STATUS"
