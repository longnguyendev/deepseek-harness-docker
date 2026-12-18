
#!/bin/bash
set -euo pipefail

PROFILE_DIR="/dsh-home/profiles/web"
PATCH_FILE="$PROFILE_DIR/cordis.patch.yml"
PLAYWRIGHT_PATCH="/app/playwright.patch.yml"

mkdir -p "$PROFILE_DIR"
touch "$PATCH_FILE"

if grep -q 'id: mcp-playwright' "$PATCH_FILE"; then
    echo "[Playwright] MCP configuration already exists."
else
    echo "[Playwright] Adding MCP configuration..."

    {
        echo ""
        cat "$PLAYWRIGHT_PATCH"
    } >> "$PATCH_FILE"

    echo "[Playwright] Configuration added successfully."
fi
