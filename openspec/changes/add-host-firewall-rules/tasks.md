## 1. panel-01 firewall script

- [x] 1.1 Create `firewall/panel-01.sh`: `set -euo pipefail`, `WG_INTERFACE` variable (default `wg0`, overridable via env)
- [x] 1.2 Set `ufw default deny incoming` / `ufw default allow outgoing`
- [x] 1.3 Allow `22/tcp`, `443/tcp`, `5432/tcp`, `6379/tcp` scoped to `$WG_INTERFACE` only
- [x] 1.4 Print the interface name and full rule set, then prompt for confirmation before `ufw enable`/reload

## 2. game-01 firewall script

- [x] 2.1 Create `firewall/game-01.sh`: same `set -euo pipefail` / `WG_INTERFACE` pattern as panel-01.sh
- [x] 2.2 Set `ufw default deny incoming` / `ufw default allow outgoing`
- [x] 2.3 Allow `22/tcp` and `8080/tcp` scoped to `$WG_INTERFACE` only
- [x] 2.4 Allow `25565/tcp` globally (public) — the only unscoped allow rule
- [x] 2.5 Add no rule for `2022/tcp` (Wings SFTP) or `25566/tcp` (Fabric backend)
- [x] 2.6 Print the interface name and full rule set, then prompt for confirmation before `ufw enable`/reload

## 3. Documentation

- [x] 3.1 Create `firewall/README.md`: which script runs on which host, prerequisite that WireGuard is already active, console-access warning before running
- [x] 3.2 Cross-reference the same ports/exposure table already in `docker/README.md`
- [x] 3.3 Note the Docker/ufw interaction caveat (containers can bypass ufw via Docker's own iptables rules) and point to runbook step 08 (hardening e validação) for external verification

## 4. Verification

- [x] 4.1 Shellcheck (or manual review) both scripts for syntax errors — ran `shellcheck`, no warnings
- [x] 4.2 Re-check each requirement in `openspec/changes/add-host-firewall-rules/specs/host-firewall-rules/spec.md` against the final scripts
- [x] 4.3 Run `openspec validate add-host-firewall-rules` before archiving
