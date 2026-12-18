
#!/bin/bash
set -euo pipefail

PROFILE_DIR="/dsh-home/profiles/web"
PATCH_FILE="$PROFILE_DIR/cordis.patch.yml"
PLAYWRIGHT_PATCH="/app/playwright.patch.yml"

mkdir -p "$PROFILE_DIR"
touch "$PATCH_FILE"

TEMP_FILE="$(mktemp)"

# Remove the previous managed Playwright insertion block.
awk '
  /^- insert:$/ {
    in_insert = 1
    insert_block = $0 ORS
    next
  }

  in_insert {
    insert_block = insert_block $0 ORS

    if ($0 ~ /^        failOnStartupError:/) {
      if (insert_block ~ /id: mcp-playwright/) {
        in_insert = 0
        insert_block = ""
      } else {
        printf "%s", insert_block
        insert_block = ""
        in_insert = 0
      }
    }
    next
  }

  { print }
  END {
    if (insert_block != "") printf "%s", insert_block
  }
' "$PATCH_FILE" > "$TEMP_FILE"

# Append the current Docker image configuration.
{
  cat "$TEMP_FILE"
  echo ""
  cat "$PLAYWRIGHT_PATCH"
} > "$PATCH_FILE"

rm -f "$TEMP_FILE"

echo "[Playwright] MCP configuration synchronized."
