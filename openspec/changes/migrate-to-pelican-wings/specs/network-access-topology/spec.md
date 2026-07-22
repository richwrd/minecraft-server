## ADDED Requirements

### Requirement: Administrative and backend ports are documented as WireGuard-only
`docker/README.md` SHALL document that SSH, the Wings API, PostgreSQL, and Redis are reachable only via WireGuard, never over the public internet, matching the Notion services/exposure table.

#### Scenario: README states WireGuard-only services
- **WHEN** `docker/README.md` is read
- **THEN** it lists SSH (`22/tcp`), Wings API (`8080/tcp`), PostgreSQL (`5432/tcp`), and Redis (`6379/tcp`) as WireGuard-only / not publicly exposed

### Requirement: Only Velocity is documented as the public game entrypoint
`docker/README.md` SHALL document that `25565/tcp` (Velocity) is the sole public game port, and that the Fabric backend port `25566/tcp` is private, reachable only from Velocity.

#### Scenario: README states Velocity as sole public game port
- **WHEN** `docker/README.md` is read
- **THEN** it states `25565/tcp` is the only publicly exposed game port and that `25566/tcp` (Fabric backend) is private/internal-only

### Requirement: Panel HTTPS is public via the panel's own bundled Caddy, with no external reverse proxy
`docker/README.md` SHALL document that the panel's `80`/`443` are published on the host's public interface, with TLS terminated automatically by the Caddy webserver bundled in the official Pelican Panel image — no separate/external reverse proxy service is used. WireGuard remains the exclusive path for SSH, the Wings API, PostgreSQL, and Redis.

#### Scenario: README documents public panel access with no external proxy
- **WHEN** `docker/README.md` is read
- **THEN** it states the panel is reachable publicly on `80`/`443`, TLS is handled by the panel container's own built-in Caddy (automatic Let's Encrypt via HTTP-01), and no external NGINX/Caddy reverse-proxy service fronts it

#### Scenario: README documents the domain/DNS prerequisite for HTTP-01
- **WHEN** `docker/README.md` is read
- **THEN** it states that `APP_URL`'s domain must resolve publicly to the panel host and that port `80` must be reachable for Let's Encrypt's HTTP-01 challenge to succeed at issuance and renewal

### Requirement: Compose default port bindings match the public-panel topology
The panel service's port bindings SHALL publish `80/tcp` and `443/tcp` on the host by default, consistent with the documented public-access model — these are not restricted to the WireGuard interface.

#### Scenario: Panel Compose file matches documented default
- **WHEN** `docker/services/panel/docker-compose.yml`'s default `ports:` configuration is compared against `docker/README.md`
- **THEN** both show `80/tcp` and `443/tcp` published on the host's public interface (not scoped to a WireGuard-only IP), matching what the README documents as the default access mode
