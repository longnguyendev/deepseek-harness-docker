#!/bin/bash
set -euo pipefail

DSH_HOME="${DSH_HOME:-/dsh-home}"
PROFILE_NAME="web"
PROFILE_DIR="${DSH_HOME}/profiles/${PROFILE_NAME}"
PATCH_FILE="${PROFILE_DIR}/cordis.patch.yml"
BUNDLE_SRC="${PLAYWRIGHT_BUNDLE_SRC:-/opt/playwright-mcp-bundle}"
BUNDLE_NAME="@local/dsh-playwright-mcp"
MARKER="${PROFILE_DIR}/.playwright-mcp-bundle-seeded"

mkdir -p "$PROFILE_DIR"

# Remove inline mcp-playwright insert blocks left by earlier image versions.
# Only "insert" blocks are touched; other settings and id-targeted overrides stay.
if [ -f "$PATCH_FILE" ]; then
    node - "$PATCH_FILE" <<'NODE'
const fs = require("fs");
const file = process.argv[2];
const lines = fs.readFileSync(file, "utf8").split("\n");
const out = [];
let i = 0;

while (i < lines.length) {
    if (lines[i].startsWith("- insert:")) {
        let j = i + 1;
        while (j < lines.length && (lines[j] === "" || /^[ \t]/.test(lines[j]))) j += 1;
        const block = lines.slice(i, j);
        if (block.some((line) => /^\s+- id:\s*["']?mcp-playwright["']?\s*$/.test(line))) {
            i = j;
            if (i < lines.length && out.length > 0 && out[out.length - 1] !== "") out.push("");
            continue;
        }
        out.push(...block);
        i = j;
        continue;
    }
    out.push(lines[i]);
    i += 1;
}

while (out.length > 0 && out[out.length - 1].trim() === "") out.pop();
fs.writeFileSync(file, out.length > 0 ? out.join("\n") + "\n" : "");
NODE
fi

if [ ! -e "$MARKER" ]; then
    if dsh plugin --profile "$PROFILE_NAME" add "link:${BUNDLE_SRC}"; then
        if node - "$PROFILE_DIR/package.json" "$BUNDLE_NAME" <<'NODE'
const fs = require("fs");
const [file, bundleName] = process.argv.slice(2);
const manifest = JSON.parse(fs.readFileSync(file, "utf8"));
manifest.dsh ??= {};
manifest.dsh.profile ??= {};
manifest.dsh.profile.bundles ??= [];
if (!Array.isArray(manifest.dsh.profile.bundles)) {
    throw new Error(`${file}: dsh.profile.bundles must be an array`);
}
if (!manifest.dsh.profile.bundles.includes(bundleName)) {
    manifest.dsh.profile.bundles.push(bundleName);
}
fs.writeFileSync(file, JSON.stringify(manifest, null, 2) + "\n");
NODE
        then
            if [ -f "${PROFILE_DIR}/node_modules/${BUNDLE_NAME}/package.json" ]; then
                touch "$MARKER"
                echo "[Playwright] Bundle @local/dsh-playwright-mcp seeded and enabled. Toggle it in Plugins."
            else
                echo "[Playwright] WARNING: bundle dependency is missing from the profile node_modules; DSH will start without it and seeding will retry next boot." >&2
            fi
        else
            echo "[Playwright] WARNING: failed to add the bundle to dsh.profile.bundles; DSH will start without it and seeding will retry next boot." >&2
        fi
    else
        echo "[Playwright] WARNING: failed to install the Playwright MCP bundle; DSH will start without it and seeding will retry next boot." >&2
    fi
else
    echo "[Playwright] Bundle already seeded; keeping the Plugins selection."
fi

echo "[Playwright] Profile synchronization finished."
