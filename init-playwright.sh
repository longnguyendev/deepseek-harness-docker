
#!/bin/bash
set -euo pipefail

PROFILE_DIR="/dsh-home/profiles/web"
PATCH_FILE="$PROFILE_DIR/cordis.patch.yml"
PLAYWRIGHT_PATCH="/app/playwright.patch.yml"

mkdir -p "$PROFILE_DIR"
touch "$PATCH_FILE"

TEMP_FILE="$(mktemp)"

# Remove the existing top-level MCP Playwright patch.
node - "$PATCH_FILE" "$TEMP_FILE" <<'NODE'
const fs = require("fs");

const [input, output] = process.argv.slice(2);
const content = fs.readFileSync(input, "utf8");

const blocks = content.split(/(?=^- )/m);

const filtered = blocks.filter(block =>
  !/^\s*id:\s*mcp-playwright\s*$/m.test(block)
);

fs.writeFileSync(output, filtered.join(""));
NODE

# Preserve all other profile settings and append the latest MCP config.
{
    cat "$TEMP_FILE"
    echo ""
    cat "$PLAYWRIGHT_PATCH"
} > "$PATCH_FILE"

rm -f "$TEMP_FILE"

echo "[Playwright] MCP configuration synchronized."
