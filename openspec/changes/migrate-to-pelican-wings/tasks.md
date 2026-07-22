## 1. Panel service — Pelican Panel

- [x] 1.1 Replace `docker/services/panel/docker-compose.yml` image from `ghcr.io/blueprintframework/hydrodactyl:latest` to the official Pelican Panel image, tag driven by a required `${PELICAN_PANEL_VERSION}` env var (no default of `latest`)
- [x] 1.2 Update the panel's database environment variables from MariaDB (`DB_CONNECTION: mariadb`, port `3306`) to PostgreSQL (port `5432`, `pelican` database/user)
- [x] 1.3 Update volume host paths from `/srv/pterodactyl` to `/srv/pelican` (default), keeping `${DATA_PATH}` overridable
- [x] 1.4 Remove any remaining `pterodactyl`/`hydrodactyl` default values from the panel service environment (e.g. `DB_USERNAME` default)
- [x] 1.5 Confirm/document panel's Redis-backed cache/session/queue env vars still point at the `cache` service (host name unchanged)

## 2. Database service — PostgreSQL 16 Alpine

- [x] 2.1 Replace `docker/services/database/docker-compose.yml` image `mariadb:10.5` with `postgres:16-alpine`
- [x] 2.2 Provision the `pelican` database and user via `POSTGRES_DB`/`POSTGRES_USER`/`POSTGRES_PASSWORD` (or init script), sourced from `.env`
- [x] 2.3 Add a commented-out placeholder for the future `veloauth` database/user (out of scope to provision now — VeloAuth deploys later as a Wings-managed egg)
- [x] 2.4 Update the volume mount from `/var/lib/mysql` to Postgres's data directory (`/var/lib/postgresql/data`), under the renamed `/srv/pelican` base path

## 3. Cache service — Redis 7 Alpine

- [x] 3.1 Pin `docker/services/cache/docker-compose.yml` image from `redis:alpine` to `redis:7-alpine`

## 4. Wings service — new

- [x] 4.1 Create `docker/services/wings/docker-compose.yml` with a `wings` service, image tag driven by a required `${WINGS_VERSION}` env var
- [x] 4.2 Configure Wings without publishing `8080/tcp` on a public bind — scope any port binding to the WireGuard interface/IP (e.g. `${WIREGUARD_IP}:8080:8080`)
- [x] 4.3 Leave SFTP (`2022/tcp`) unpublished/disabled by default
- [x] 4.4 Mount Wings config/data volumes keeping secrets/config out of the image — implemented using Wings' own upstream-documented host paths (`/etc/pelican`, `/var/lib/pelican`, `/var/log/pelican`, `/tmp/pelican`) rather than `/srv/pelican`, since that's what the official Wings Docker install expects; deviation from the literal task wording, documented in the compose file and README
- [x] 4.5 Do not add this service to the root `docker/docker-compose.yml` `include:` list — it belongs on the separate game-node host; document how to run it standalone

## 5. Root orchestrator and env

- [x] 5.1 Update `docker/docker-compose.yml`: rename Compose project `name:` from `pterodactyl` to `pelican`
- [x] 5.2 Rewrite `docker/.env.example`: remove MariaDB vars (`MYSQL_PASSWORD`, `MYSQL_ROOT_PASSWORD`), add PostgreSQL vars (`POSTGRES_PASSWORD`, etc.), add `PELICAN_PANEL_VERSION`, add `WINGS_VERSION` and `WIREGUARD_IP` (documented as node-host-only vars), update `DATA_PATH` default to `/srv/pelican`, update `DB_USERNAME` default to `pelican`
- [x] 5.3 Add inline comments in `.env.example` marking the still-pending values from Notion (exact pinned versions, domains, backup/SMTP/monitoring config) as "TODO: confirm before production" rather than guessing values

## 6. Documentation — docker/README.md

- [x] 6.1 Update the structure diagram and prose to describe Pelican/PostgreSQL/Redis/Wings instead of Pterodactyl/Hydrodactyl/MariaDB
- [x] 6.2 Document the two-host topology: `panel-01` (panel + database + cache) vs. `game-01` (wings only), and that Velocity/VeloAuth/NanoLimbo/Fabric are deployed as Pelican eggs through Wings, not as compose services in this repo
- [x] 6.3 Document access option A (WireGuard-only, default) and option B (hybrid public HTTPS via external reverse proxy, opt-in), matching the panel service's default port configuration
- [x] 6.4 List the WireGuard-only ports (SSH `22`, Wings API `8080`, PostgreSQL `5432`, Redis `6379`) and the sole public game port (Velocity `25565`), and note Fabric `25566` and Wings SFTP `2022` stay private/disabled
- [x] 6.5 Carry over the Pelican-beta caution from Notion (pin versions, validate on ARM64 homologation, test restore before production) — plus an added caution specific to Postgres support maturity in Pelican, found while verifying image references against upstream

## 7. Verification

- [x] 7.1 Run `docker compose config` (or equivalent) against the root `docker/docker-compose.yml` to confirm it still resolves after the `include:` and env var changes
- [x] 7.2 Run `docker compose -f docker/services/wings/docker-compose.yml config` standalone to confirm the Wings service is independently valid
- [x] 7.3 Re-check each requirement in `openspec/changes/migrate-to-pelican-wings/specs/*/spec.md` against the final files (no `pterodactyl`/`hydrodactyl` naming, no floating tags, no public Wings/SSH/DB/cache ports)
- [x] 7.4 Run `openspec validate migrate-to-pelican-wings` before archiving

## 8. Revert panel to public HTTPS (no WireGuard restriction, no external proxy)

- [x] 8.1 `docker/services/panel/docker-compose.yml`: change `ports:` from `${WIREGUARD_IP}:80:80` / `${WIREGUARD_IP}:443:443` back to plain `80:80` / `443:443`, remove the now-inapplicable WireGuard-binding comment
- [x] 8.2 `firewall/panel-01.sh`: add public (unscoped) `ufw allow` rules for `80/tcp` and `443/tcp`; keep `22/tcp`, `5432/tcp`, `6379/tcp` scoped to `$WG_INTERFACE`; update the printed rule summary and comments accordingly
- [x] 8.3 `docker/README.md`: rewrite the "Acesso administrativo" section — panel is public via its own bundled Caddy (no external reverse proxy), WireGuard still exclusive for SSH/Wings API/PostgreSQL/Redis; update the ports table's "Painel HTTPS" row to "Internet"; remove/replace the now-obsolete "opção B com proxy reverso" instructions
- [x] 8.4 `docker/.env.example`: update the `APP_URL`/`LE_EMAIL` comments to state the domain must resolve publicly and port `80` must be reachable for Let's Encrypt HTTP-01 to succeed; remove any comment implying WireGuard-only is the default for the panel
- [x] 8.5 Re-validate `docker compose config` (root) reflects public `80`/`443` for the panel service
- [x] 8.6 Re-check the revised requirements in `specs/network-access-topology/spec.md` against the final files
- [x] 8.7 Run `openspec validate migrate-to-pelican-wings` again before committing
