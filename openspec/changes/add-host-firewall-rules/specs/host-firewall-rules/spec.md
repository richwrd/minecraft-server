## ADDED Requirements

### Requirement: panel-01 firewall denies by default, scopes admin/backend traffic to WireGuard, and allows the panel publicly
The `firewall/panel-01.sh` script SHALL set a default-deny-incoming policy; allow SSH (`22/tcp`), PostgreSQL (`5432/tcp`), and Redis (`6379/tcp`) only on the WireGuard interface; and allow the panel's `80/tcp` and `443/tcp` publicly (unscoped), since the panel is exposed to the internet with TLS terminated by its own bundled Caddy (Let's Encrypt HTTP-01) — no external reverse proxy.

*(Revised: an earlier version of this requirement also scoped `443/tcp` to the WireGuard interface, matching a WireGuard-only panel design that was superseded — see `openspec/changes/migrate-to-pelican-wings/design.md`, decision 6.)*

#### Scenario: Default policy is deny incoming
- **WHEN** `firewall/panel-01.sh` is inspected
- **THEN** it sets `ufw default deny incoming` before adding any allow rules

#### Scenario: Admin and backend ports are scoped to the WireGuard interface
- **WHEN** `firewall/panel-01.sh` is inspected
- **THEN** the rules for `22/tcp`, `5432/tcp`, and `6379/tcp` are all scoped to the WireGuard interface variable (e.g. `ufw allow in on "$WG_INTERFACE" ...`) and none of them is a bare/global allow

#### Scenario: Panel ports are public
- **WHEN** `firewall/panel-01.sh` is inspected
- **THEN** it contains unscoped (public) `ufw allow` rules for `80/tcp` and `443/tcp`, and no other port has an unscoped rule

### Requirement: game-01 firewall allows only Velocity publicly, everything else via WireGuard or closed
The `firewall/game-01.sh` script SHALL set a default-deny-incoming policy, allow SSH (`22/tcp`) and the Wings API (`8080/tcp`) only on the WireGuard interface, allow Velocity (`25565/tcp`) publicly, and add no rule for Wings SFTP (`2022/tcp`) or the Fabric backend (`25566/tcp`).

#### Scenario: Default policy is deny incoming
- **WHEN** `firewall/game-01.sh` is inspected
- **THEN** it sets `ufw default deny incoming` before adding any allow rules

#### Scenario: SSH and Wings API are WireGuard-scoped
- **WHEN** `firewall/game-01.sh` is inspected
- **THEN** the rules for `22/tcp` and `8080/tcp` are scoped to the WireGuard interface variable, not globally allowed

#### Scenario: Velocity is the only public port
- **WHEN** `firewall/game-01.sh` is inspected
- **THEN** exactly one globally-allowed (non-interface-scoped) rule exists, for `25565/tcp`

#### Scenario: SFTP and Fabric backend are not opened
- **WHEN** `firewall/game-01.sh` is inspected
- **THEN** it contains no `ufw allow` rule for `2022/tcp` or `25566/tcp`

### Requirement: Scripts require explicit confirmation before applying
Both firewall scripts SHALL display the rules to be applied and require the operator to confirm before enabling `ufw`, to avoid accidentally locking out admin access.

#### Scenario: Script pauses for confirmation
- **WHEN** either `firewall/panel-01.sh` or `firewall/game-01.sh` is inspected
- **THEN** it prints the WireGuard interface name and the rules to be applied, then prompts for confirmation before running `ufw enable`/reload

### Requirement: Firewall documentation matches the ports table
`firewall/README.md` SHALL document which script runs on which host, the prerequisite that WireGuard is already active, and how the resulting rules map to the exposure table already published in `docker/README.md`.

#### Scenario: README maps scripts to hosts
- **WHEN** `firewall/README.md` is read
- **THEN** it states `panel-01.sh` runs on the control-plane host and `game-01.sh` runs on the game-node host, and cross-references the same ports/exposure table as `docker/README.md`
