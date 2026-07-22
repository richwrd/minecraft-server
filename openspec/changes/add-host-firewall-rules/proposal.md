## Why

The docker migration (`migrate-to-pelican-wings`) defined and documented which ports must be public vs. WireGuard-only vs. disabled, but nothing in the repository actually enforces that at the host firewall level. Step 03 of the Notion runbook ("Firewall e exposição") requires this before the hosts are considered ready — without it, Docker's own port publishing is the only thing standing between an exposed port and the internet.

## What Changes

- Add a `ufw`-based firewall script for `panel-01` (control plane): default deny incoming, allow WireGuard admin access to SSH/Postgres/Redis, allow the panel publicly on `80`/`443` (its bundled Caddy terminates TLS, no external proxy — see `migrate-to-pelican-wings` decision 6). *(Revised after this proposal was first written and applied, when the panel's access model changed from WireGuard-only to public.)*
- Add a separate `ufw`-based firewall script for `game-01` (game node): default deny incoming, allow WireGuard admin access to SSH/Wings API, allow public `25565/tcp` (Velocity) only, Wings SFTP (`2022/tcp`) and the Fabric backend (`25566/tcp`) not opened.
- Document, in a new `firewall/README.md`, which script runs on which host, the order of operations (WireGuard must already be up), and how to verify the rules match the ports table.
- No automation to apply these remotely — scripts are meant to be reviewed and run manually (or via the operator's own provisioning tool) on each host, consistent with the runbook's "instalação manual" decision.

## Capabilities

### New Capabilities
- `host-firewall-rules`: ufw configuration for `panel-01` and `game-01` enforcing the documented exposure model (WireGuard-only admin/backend ports; the panel's `80`/`443` and `25565/tcp` Velocity as the public ports; SFTP and Fabric backend closed).

### Modified Capabilities
_None._

## Impact

- **Affected files (new)**: `firewall/panel-01.sh`, `firewall/game-01.sh`, `firewall/README.md`.
- **Out of scope**: firewall rules for Velocity/VeloAuth/NanoLimbo/Fabric containers themselves (handled by Docker/Wings networking, not the host firewall, beyond the `25565/tcp` allow already covered); remote/automated apply of these scripts; any pending runbook values (public IPs, domains, provider) — left as placeholders, not guessed.
- **Depends on**: WireGuard already being active on both hosts (confirmed done outside this repo) — the scripts assume a WireGuard interface exists and allow admin traffic scoped to it.
