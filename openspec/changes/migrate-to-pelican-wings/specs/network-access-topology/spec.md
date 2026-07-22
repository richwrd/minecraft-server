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

### Requirement: Panel HTTPS access model defaults to WireGuard-only with an opt-in hybrid mode
`docker/README.md` SHALL document two access options for the panel: (A) WireGuard-only, the default; and (B) hybrid public HTTPS via an external reverse proxy, explicitly opt-in — matching the Notion "modo híbrido é o padrão recomendado: painel público somente se clientes precisarem acessá-lo" guidance.

#### Scenario: README documents both panel access options
- **WHEN** `docker/README.md` is read
- **THEN** it describes option A (WireGuard-only administration, no public `80`/`443`) as the default and option B (public HTTPS via reverse proxy, WireGuard still required for SSH/Wings/DB/cache) as an explicit opt-in

### Requirement: Compose default port bindings do not contradict the documented topology
The panel service's port bindings SHALL be consistent with the WireGuard-first default: any public HTTPS binding must be presented as an opt-in override, not the unconditional default in the checked-in Compose file.

#### Scenario: Panel Compose file matches documented default
- **WHEN** `docker/services/panel/docker-compose.yml`'s default `ports:`/network configuration is compared against `docker/README.md`
- **THEN** the default behavior matches what the README documents as the default access mode (WireGuard-only), with any public exposure clearly marked as an opt-in variant in both files
