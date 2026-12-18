# DeepSeek Harness for Coolify + Cloudflare Tunnel

Docker packaging template for DeepSeek Harness (DSH), intended to run behind Coolify's reverse proxy and an existing Cloudflare Tunnel.

## Files

- `Dockerfile` — installs the DSH npm package and Playwright MCP server, installs its Chromium, and copies the Playwright MCP bundle
- `docker-entrypoint.sh` — starts DSH on loopback and the local proxy
- `init-playwright.sh` — migrates old inline Playwright config and seeds the Playwright MCP bundle once
- `playwright-mcp-bundle/` — DSH bundle that makes the Playwright MCP server available as a switch on the Plugins page
- `proxy.mjs` — forwards HTTP and WebSocket traffic to DSH
- `docker-compose.yml` — persistent volumes and health check

## Coolify deployment

1. Push these files to a Git repository.
2. In Coolify, create a Docker Compose resource and connect the repository.
3. Set these environment variables:
   - `PUBLIC_HOST`: your public hostname, e.g. `ai.example.com`
   - Optional `DSH_VERSION`: pinned DSH npm version (default `0.3.0-rc.3`)
   - Optional `PLAYWRIGHT_MCP_VERSION`: pinned `@playwright/mcp` version (default `0.0.88`)
4. Deploy.
5. Configure Coolify's domain/routing to send requests to the app's internal port `3080`.
6. In the existing Cloudflare Tunnel, add a Public Hostname for `ai.example.com` and route it to the Coolify reverse proxy/domain setup you already use.

## Playwright MCP bundle

The Playwright MCP server is packaged as the DSH bundle `@local/dsh-playwright-mcp` instead of being written into the profile's `cordis.patch.yml` on every boot.

- On first boot, `init-playwright.sh` installs the bundle from `/opt/playwright-mcp-bundle` into the `web` profile with `dsh plugin --profile web add link:/opt/playwright-mcp-bundle`, adds the bundle to `dsh.profile.bundles`, and writes the marker `/dsh-home/profiles/web/.playwright-mcp-bundle-seeded`.
- On later boots, the entrypoint leaves the bundle's Plugins selection untouched. Turning the bundle off or removing it in Plugins therefore survives restarts.
- On first boot after an upgrade from an older image, the entrypoint removes inline `mcp-playwright` insert blocks from the profile patch. Other profile settings and id-targeted overrides are preserved.
- If first-boot seeding fails, DSH still starts and the warning is logged; seeding is retried on the next boot. The marker is only written after the bundle is installed.
- Turning the switch off makes the `mcp__playwright__*` tools disappear from every session in this profile and no Chromium process is started. Turning it on makes the tools available again; Chromium starts on the first Playwright tool call and runs headless without the Chromium sandbox.
- All sessions share the MCP server's browser connection, so page and tab state can carry over between sessions.
- If the bundle is removed from Plugins after it has been seeded, the marker prevents an automatic reinstall on restart. To reinstall it, delete the marker and restart the container, or install the bundle again from the source path.

The Dockerfile installs Chromium with the Playwright that ships inside `@playwright/mcp` (via `/usr/local/lib/node_modules/@playwright/mcp/node_modules/playwright/cli.js`). The bundle omits `--executable-path` and passes `--browser chromium`, so the MCP server uses the installed Chromium instead of looking for a Google Chrome channel; no Chromium revision is hardcoded. Without `--browser chromium`, the MCP server defaults to the Chrome channel and fails when Chrome is not installed. The Dockerfile checks that the nested CLI path exists before installing, which fails early if the npm layout changes.

The bundle declares `engines.dsh: ^0.3.0-rc.3`. DSH refuses to load it on a DSH version outside that range and reports the skipped bundle at startup. Widen the range only after testing the new DSH release. To upgrade:

- DSH: change `DSH_VERSION`, read the new release's upgrade guides for the bundle, MCP config and Plugins surfaces, rebuild, then check the startup log for skipped bundles and run the toggle test below.
- Playwright MCP: change `PLAYWRIGHT_MCP_VERSION` and rebuild; the matching Chromium is installed from the new package automatically.

## Important

- This is a packaging template, not a verified build artifact. Confirm the selected DSH version and CLI flags against the DSH release/docs before deploying.
- The proxy forwards HTTP and WebSocket connections but does not add authentication itself.
- Protect the public hostname with Cloudflare Access or another access-control layer.
- DSH may be able to execute commands and modify files in its workspace. Do not mount sensitive host paths.
- Keep the DSH config and workspace in persistent volumes.
- The first-boot bundle install writes to the `dsh_config` volume; the volume must be writable by the `node` user.
