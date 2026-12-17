# DeepSeek Harness for Coolify + Cloudflare Tunnel

Docker packaging template for DeepSeek Harness (DSH), intended to run behind Coolify's reverse proxy and an existing Cloudflare Tunnel.

## Files

- `Dockerfile` — installs the DSH npm package
- `docker-entrypoint.sh` — starts DSH on loopback and the local proxy
- `proxy.mjs` — forwards HTTP and WebSocket traffic to DSH
- `docker-compose.yml` — persistent volumes and health check

## Coolify deployment

1. Push these files to a Git repository.
2. In Coolify, create a Docker Compose resource and connect the repository.
3. Set these environment variables:
   - `PUBLIC_HOST`: your public hostname, e.g. `ai.example.com`
   - Optional `DSH_VERSION`: pinned DSH npm version (default `0.3.0-rc.3`)
4. Deploy.
5. Configure Coolify's domain/routing to send requests to the app's internal port `3080`.
6. In the existing Cloudflare Tunnel, add a Public Hostname for `ai.example.com` and route it to the Coolify reverse proxy/domain setup you already use.

## Important

- This is a packaging template, not a verified build artifact. Confirm the selected DSH version and CLI flags against the DSH release/docs before deploying.
- The proxy forwards HTTP and WebSocket connections but does not add authentication itself.
- Protect the public hostname with Cloudflare Access or another access-control layer.
- DSH may be able to execute commands and modify files in its workspace. Do not mount sensitive host paths.
- Keep the DSH config and workspace in persistent volumes.
