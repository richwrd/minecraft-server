## Context

Both hosts run Ubuntu Server 24.04 LTS (arm64), whose standard firewall tool is `ufw` (a wrapper over nftables/iptables). WireGuard is already configured and finalized outside this repository — these scripts assume a WireGuard interface already exists on each host and don't configure WireGuard itself, only reference its interface name to scope rules.

The exposure model these scripts must enforce is already documented in `docker/README.md`'s ports table (from the `migrate-to-pelican-wings` change):

| Serviço | Porta | Host | Exposição |
|---|---|---|---|
| SSH | 22/tcp | ambos | WireGuard |
| Painel HTTPS | 443/tcp | panel-01 | público (Caddy embutido, sem proxy externo) |
| Painel HTTP | 80/tcp | panel-01 | público (só desafio Let's Encrypt HTTP-01) |
| PostgreSQL | 5432/tcp | panel-01 | WireGuard |
| Redis | 6379/tcp | panel-01 | WireGuard |
| Wings API | 8080/tcp | game-01 | WireGuard |
| Wings SFTP | 2022/tcp | game-01 | desativado |
| Velocity | 25565/tcp | game-01 | público |
| Fabric backend | 25566/tcp | game-01 | privado (só Velocity) |

> Nota: `docker/README.md` mudou depois que este documento foi escrito pela primeira vez —
> o painel deixou de ser WireGuard-only e passou a ser público (ver
> `openspec/changes/migrate-to-pelican-wings/design.md`, decisão 6). A tabela acima e as
> regras abaixo já refletem essa mudança.

## Goals / Non-Goals

**Goals:**
- Provide a reviewable, idempotent `ufw` script per host that matches the ports table exactly.
- Default-deny incoming traffic; only allow what's explicitly documented.
- Scope WireGuard-only rules to the WireGuard interface, not just "allow from WireGuard subnet" by IP (interface-scoped is more robust if the subnet ever changes).

**Non-Goals:**
- Configuring WireGuard itself (already done).
- Firewalling container-to-container traffic (Docker manages its own bridge networks; `25566/tcp` staying unreachable from the internet is achieved by never publishing it in the Wings/egg container config, not by host firewall rules on a port that's never bound to the host in the first place).
- Remote/automated deployment of these scripts (SSH orchestration, Ansible, etc.) — out of scope, manual install per the runbook's own "instalação manual" decision.
- Cloud-provider-level security groups/ACLs — those depend on the still-pending hosting provider choice and are a separate concern layered on top of the host firewall.

## Decisions

### 1. One script per host, not one parameterized script
`panel-01` and `game-01` have different rule sets (different ports, different public exposure). Two small, readable scripts are easier to audit against the ports table than one script with host-detection branching. Mirrors the two-host separation already established in `docker/`.

### 2. `ufw allow in on <iface>` for WireGuard-scoped rules, not `--from <subnet>`
Interface-based rules (`ufw allow in on wg0 to any port 22 proto tcp`) keep working even if the WireGuard subnet is renumbered, and make the intent ("this is the admin tunnel") obvious to a reader. The interface name is a variable (`WG_INTERFACE`, default `wg0`) at the top of each script, not hardcoded inline, since the actual name wasn't confirmed as part of the WireGuard setup done outside this repo.

### 3. Default deny incoming, default allow outgoing
Standard `ufw` baseline (`ufw default deny incoming`, `ufw default allow outgoing`) — matches "liberar só o necessário" from the runbook rather than an allow-by-default posture.

### 4. Scripts are reviewed/run manually, not auto-applied
Consistent with the runbook's "instalação manual, conforme documentação oficial" decision already applied to Pelican/Wings. Each script prints the rules it's about to apply and requires the operator to run it directly on the target host (`sudo bash firewall/panel-01.sh`) — no remote execution, no CI hook.

### 5. SFTP (2022/tcp) and Fabric backend (25566/tcp) get no `ufw allow` rule at all
Rather than an explicit `ufw deny`, simply not adding an allow rule is sufficient given the default-deny incoming policy. This also makes re-enabling SFTP later (per the runbook's "inicialmente" wording) a one-line addition instead of removing a deny rule first.

## Risks / Trade-offs

- **[Risk]** Wrong `WG_INTERFACE` value locks out admin access if run carelessly → **Mitigation**: script echoes the interface name and full rule set before applying and pauses for confirmation (`read -p`) rather than applying silently.
- **[Risk]** `ufw` alone doesn't protect against a container publishing a port directly via Docker's iptables manipulation, which can bypass `ufw` rules on some configurations → **Mitigation**: call this out explicitly in `firewall/README.md` as a known Docker/ufw interaction to verify during "08. Hardening e validação" (e.g. confirm `25566/tcp` truly isn't reachable externally after Wings/eggs are running, not just after this script runs).
- **[Risk]** Running the script over an SSH session on the WireGuard interface itself could still drop the connection if `ufw enable` briefly resets state → **Mitigation**: documented in the README as a "have console/out-of-band access before running" warning.

## Migration Plan

1. Land the two scripts and README in this repository (no live host affected).
2. Operator reviews `firewall/panel-01.sh`, confirms `WG_INTERFACE` matches the real interface name, runs it on `panel-01` with console access available as a fallback.
3. Operator repeats for `firewall/game-01.sh` on `game-01`.
4. Verification (runbook step 08): from outside WireGuard, confirm only `25565/tcp` responds on `game-01`, and only `80/tcp`+`443/tcp` respond on `panel-01`; from inside WireGuard, confirm SSH/PostgreSQL/Redis on `panel-01` and SSH/Wings API on `game-01` all respond as expected.

## Open Questions

- Real WireGuard interface name on each host (assumed `wg0`, overridable via `WG_INTERFACE`).
- Whether the hosting provider adds its own security-group layer that needs separate configuration (pending provider choice, per Notion "Dados pendentes").
