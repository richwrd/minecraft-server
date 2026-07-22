## Context

`docker/` currently ships a single-host Docker Compose stack (`hydrodactyl` panel + `mariadb:10.5` + `redis:alpine`) that predates the architecture decision recorded in the Notion runbook "🎮 Pelican + Wings [ARM64]". That runbook is now the confirmed production design: WireGuard administrative access has already been deployed and finalized outside this repository, so the remaining gap is purely in this repo's IaC.

Source of truth (Notion, RICHWRD Studio / APLICATIVOS / Pelican + Wings [ARM64]):
- Panel: Pelican Panel (not Pterodactyl/Hydrodactyl).
- Node daemon: Wings.
- Two logical hosts: `panel-01` (control plane: Pelican Panel, PostgreSQL 16, Redis 7) and `game-01` (ARM64 game node: Wings, and — as Wings-managed servers, not static compose services — Velocity, VeloAuth, NanoLimbo, Cobbleverse Fabric).
- OS: Ubuntu Server 24.04 LTS, arm64.
- Admin access: WireGuard only (already live). SSH and the Wings API must never respond on the public interface.
- Game exposure: only Velocity `25565/tcp` is public; the Fabric backend `25566/tcp` is private, reachable only from Velocity.
- Manual installation per official docs, fixed versions, no auto-update initially.
- This repo's job stops at the docker-compose layer for the panel host and the Wings daemon on the node host — Velocity/VeloAuth/NanoLimbo/Fabric are deployed *through* Wings as Pelican eggs, not hand-written here.

## Goals / Non-Goals

**Goals:**
- Replace the panel/database/cache services in `docker/` with Pelican Panel + `postgres:16-alpine` + `redis:7-alpine`, matching the Notion decisions table exactly.
- Add a Wings service definition for the game-node host, network-scoped to WireGuard, matching the Notion services/ports table.
- Remove every `pterodactyl`-named artifact (compose project name, volume paths, env defaults) left over from the old scaffold.
- Make the exposure model explicit in `docker/README.md`: what is public, what is WireGuard-only, what is disabled by default.
- Pin every image version; stop using floating tags (`:latest`, `:alpine`).

**Non-Goals:**
- Standing up Velocity, VeloAuth, NanoLimbo, FabricProxy-Lite, or the Cobbleverse Fabric server as docker-compose services. Per the Notion topology, Wings manages these as Pelican eggs/game servers, not this repo's static IaC.
- Configuring WireGuard itself — already finished outside this repository.
- Choosing the still-pending values called out in Notion "Dados pendentes" (hosting provider/region, domains, exact pinned versions of each component, backup destination, SMTP, monitoring). These are left as explicit placeholders/env vars to fill in later, not guessed here.
- Automating panel↔Wings node registration, DNS/TLS issuance, or firewall rules — those are the follow-up runbook steps (02–11) linked from the Notion page, outside this change's scope.

## Decisions

### 1. Split `docker/services/` into `panel` host and `wings` node, each independently composable
The Notion topology is explicitly two hosts (`panel-01`, `game-01`). Keeping `docker-compose.yml`'s `include:` pattern, but grouping `panel` + `database` + `cache` as the control-plane bundle and adding a separate `wings` service that is meant to run on the other host. Operators bring up only the subset relevant to a given host (e.g. `docker compose -f services/wings/docker-compose.yml up -d` on `game-01`).
Alternative considered: a single compose file assuming co-located panel+Wings on one host. Rejected — contradicts the explicit "separar o plano de controle dos nós de jogos sempre que houver recursos" decision.

### 2. PostgreSQL 16 Alpine replaces MariaDB, with separate `pelican` and `veloauth` databases/users
Notion decision table is explicit: `postgres:16-alpine`, shared instance, separate databases and users per consumer. Since VeloAuth deployment itself is out of scope (Wings-managed egg), this change provisions the Postgres service plus the `pelican` database/user only, and documents (via `.env.example` comments) the second `veloauth` database/user as a placeholder to be created when VeloAuth is actually deployed — so the schema is ready without inventing a service this repo doesn't own.

### 3. No `:latest` or other floating tags anywhere
Notion: "Fixar versões do painel, Wings e imagens Docker" and "Não habilitar atualização automática inicialmente." `redis:alpine` → `redis:7-alpine`. The Pelican Panel and Wings image tags are left as an explicit `${PELICAN_PANEL_VERSION}` / Wings version placeholder in `.env.example` with a comment pointing at the pending-versions item, rather than hardcoding a guessed release — the exact versions are one of Notion's listed "Dados pendentes."

### 4. Rename everything away from `pterodactyl`
Compose `name:`, default `DATA_PATH` (`/srv/pterodactyl` → `/srv/pelican`), `DB_USERNAME` default (`pterodactyl` → `pelican`). Notion decision: "Usar Pelican com Wings, em vez do Pterodactyl Panel original com Wings" — the naming should reflect that, not just the image.

### 5. Wings service has no published host ports by default
Per the ports table, Wings API (`8080/tcp`) is WireGuard-reachable only and SFTP (`2022/tcp`) starts disabled. The compose service binds Wings to the container network without a `ports:` publish; the operator relies on the WireGuard interface routing directly to the host, consistent with WireGuard being the exclusive administrative path for SSH, the Wings API, PostgreSQL, and Redis. This part of the decision is unchanged by decision #6 below — only the panel's own HTTPS port is affected.

### 6. Panel HTTPS is public via its own bundled Caddy, not WireGuard-only, and not behind an external proxy
*(Revised after the change below had already landed and been applied.)* The original version of this design bound the panel's `80`/`443` to the WireGuard IP by default (WireGuard-only, "option A"), with public hybrid HTTPS documented as an opt-in external-reverse-proxy variant ("option B") that was never actually implemented.

While working through TLS for that WireGuard-only setup, the runbook's own "06. DNS, TLS e modos de acesso" page surfaced a hard blocker: the official `ghcr.io/pelican-dev/panel` image runs Caddy internally, which attempts Let's Encrypt via the **HTTP-01** challenge as soon as `LE_EMAIL` is set — and per the runbook itself, "o desafio HTTP-01 não funciona se o painel não estiver acessível pela Internet." The documented alternatives for staying WireGuard-only were DNS-01 (which, for Cloudflare, would require compiling a custom Caddy binary with the `caddy-dns/cloudflare` plugin via `xcaddy` and switching the panel service from `image:` to a local `build:`), a private CA, or an existing corporate certificate.

Faced with that complexity, the operator chose the simpler path: expose the panel publicly (option B) and let the panel's own bundled Caddy handle HTTPS automatically via standard HTTP-01 — no DNS-01, no custom image build, no separate reverse-proxy service. WireGuard remains the exclusive path for SSH, the Wings API, PostgreSQL, and Redis; only the panel's web port changes.

Alternative considered and rejected: adding a separate external reverse proxy (NGINX/Caddy) in front of the panel. Rejected as redundant — the vendor image's own Caddy already terminates TLS and serves the app in one process; a second proxy would add a component to maintain without adding capability.

## Risks / Trade-offs

- **[Risk]** Pelican Panel is still in beta (explicit Notion warning) → **Mitigation**: pin the version via env var, require homologation on ARM64 before production, and call this out again in `docker/README.md`.
- **[Risk]** Leaving Pelican/Wings versions as unset placeholders means `docker compose up` fails fast if the operator hasn't filled `.env` → **Mitigation**: intentional — matches the existing pattern in this repo (`MYSQL_PASSWORD:?defina...`) of required, non-defaulted env vars for anything security- or version-sensitive.
- **[Risk]** Wings requires more than a simple container in real deployments (privileged access to run game-server containers, Docker socket access) → **Mitigation**: out of scope to fully productionize in this change; the Wings compose service is scaffolded per official docs' Docker install method and flagged for hardening in step "08. Hardening e validação" of the runbook, not solved here.
- **[Risk]** No automated way to keep this docker/ IaC in sync with the Notion page if it changes again → **Mitigation**: none automated; rely on periodic manual re-checks (as done in this conversation) since Notion is the declared source of truth for production.
- **[Risk]** Publishing `80`/`443` publicly means the panel — still beta software — is directly internet-reachable, a larger attack surface than WireGuard-only → **Mitigation**: this is an explicit, informed trade-off the operator chose over the added complexity of DNS-01/custom builds; WireGuard still gates everything else (SSH, Wings API, DB, cache), limiting blast radius if the panel itself is compromised. Revisit if/when DNS-01 or a private CA becomes worth the effort.
- **[Risk]** Let's Encrypt's HTTP-01 challenge requires `APP_URL`'s domain to resolve publicly to this host and port `80` to be reachable at issuance/renewal time → **Mitigation**: document this requirement plainly in `docker/README.md`; domain/DNS setup is still one of the pending runbook items and must be resolved before the panel can obtain a certificate.

## Migration Plan

1. Land the new `docker/services/{panel,database,cache,wings}/docker-compose.yml` and updated root `docker-compose.yml`/`​.env.example`/`README.md` in this repo (no live host affected yet — this is IaC only).
2. Operator provisions `panel-01` (Ubuntu 24.04 LTS arm64), copies `docker/`, sets `.env` (Postgres creds, Pelican version, `APP_URL`, etc.), brings up `panel` + `database` + `cache`.
3. Operator provisions `game-01`, brings up only the `wings` service, binds it to the WireGuard interface, registers the node from the panel.
4. No rollback of data is needed since there is no production Hydrodactyl/MariaDB data to migrate — this is a pre-production swap of the target stack, not a live cutover.

## Open Questions

- Exact pinned versions: Pelican Panel, Wings, and (later, out of scope here) Velocity/VeloAuth/NanoLimbo/FabricProxy-Lite/CrossStitch — Notion lists these as pending.
- Hosting provider/region and public IPs for `panel-01`/`game-01`.
- Panel and node domain names (affects `APP_URL`, TLS/DNS-01 setup in a later change).
- Backup destination, retention, and encryption approach.
- SMTP provider for panel mail.
- Monitoring/alerting tool choice.
