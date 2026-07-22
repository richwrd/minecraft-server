## Why

The current `docker/` stack (`ghcr.io/blueprintframework/hydrodactyl:latest` panel + `mariadb:10.5`) is a leftover Pterodactyl-style scaffold that never matched the architecture decided in the "Pelican + Wings [ARM64]" Notion runbook. WireGuard administrative access has now been fully configured outside this repo, so that runbook is the confirmed, up-to-date production design — the docker IaC needs to catch up before the panel-01/game-01 hosts are provisioned for real.

## What Changes

- Replace the panel image `ghcr.io/blueprintframework/hydrodactyl:latest` with **Pelican Panel**, pinned to a fixed version. **BREAKING**: different panel product; no data migration path from Hydrodactyl/Pterodactyl is provided.
- Replace `mariadb:10.5` with `postgres:16-alpine`, provisioning **separate databases and users** for `pelican` and `veloauth`.
- Pin the cache image from the floating `redis:alpine` to `redis:7-alpine`.
- Add a new `wings` service definition for the ARM64 game-node host: API bound to the WireGuard interface only, SFTP (`2022/tcp`) disabled by default, no ports published to the host's public interface.
- Remove all `pterodactyl` naming left over from the old stack (compose project name, `/srv/pterodactyl` volume paths, `DB_USERNAME=pterodactyl` default) — rename to `pelican`.
- Rewrite `docker/README.md` to document the two-host topology (panel-01 control plane vs. game-01 game node). Panel HTTPS is public by default (`80`/`443` on the host, TLS terminated by the Caddy webserver bundled in the official Pelican Panel image, no external reverse proxy) — WireGuard remains the exclusive path for SSH, the Wings API, PostgreSQL, and Redis. *(Revised after this change had already landed: WireGuard-only panel access was tried first, but the runbook's own "06. DNS, TLS e modos de acesso" page confirmed Let's Encrypt's HTTP-01 challenge can't work without public exposure, and DNS-01 would have required a custom Caddy build. The operator decided public exposure via the panel's built-in Caddy is simpler and sufficient.)*
- Update `docker/.env.example` for Postgres credentials and separate DB users/passwords per service; remove MariaDB-specific variables.
- Pin every image to an explicit version (no `:latest`, no floating tags anywhere in the stack), consistent with the "no auto-update initially" decision.

## Capabilities

### New Capabilities
- `pelican-panel-stack`: Docker Compose service definitions for the control-plane host — Pelican Panel, PostgreSQL 16, Redis 7 — replacing the Hydrodactyl/MariaDB stack.
- `wings-node-stack`: Docker Compose/service definition for the Wings daemon on the ARM64 game-node host, network-bound to WireGuard, with SFTP disabled and no public ports.
- `network-access-topology`: The enforced/documented exposure model — what is public (Velocity `25565/tcp`; panel HTTPS `80`/`443` via the panel's built-in Caddy, no external proxy) vs. WireGuard-only (SSH, Wings API, PostgreSQL, Redis) vs. disabled by default (Wings SFTP).

### Modified Capabilities
_None — no specs exist yet in `openspec/specs/`._

## Impact

- **Affected files**: `docker/docker-compose.yml`, `docker/services/panel/*`, `docker/services/database/*`, `docker/services/cache/*`, new `docker/services/wings/*`, `docker/.env.example`, `docker/README.md`.
- **Out of scope**: Velocity, VeloAuth, NanoLimbo, FabricProxy-Lite, and the Cobbleverse Fabric backend are deployed as Pelican eggs/game servers *managed through* Wings and the panel itself — they are not static docker-compose services and are not part of this IaC change.
- **Pending external data** (per Notion "Dados pendentes" — not guessed, called out as open in design/tasks): provider/region, panel and node domains, number of game servers, per-game port ranges, backup destination/retention/encryption, SMTP service, monitoring/alerting tooling, and the exact pinned versions for Pelican, Wings, Velocity, VeloAuth, NanoLimbo, FabricProxy-Lite, and CrossStitch.
