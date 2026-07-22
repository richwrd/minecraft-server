#!/usr/bin/env bash
# ------------------------------------------------------------------------------------------
# Firewall (ufw) — panel-01, host do plano de controle (Pelican Panel + PostgreSQL + Redis)
#
# Pré-requisito: WireGuard já ativo neste host (fora do escopo deste script).
# Rode com console/acesso fora de banda disponível — se WG_INTERFACE estiver errado, este
# script pode derrubar seu próprio acesso administrativo.
#
# Uso:
#   sudo WG_INTERFACE=wg0 bash firewall/panel-01.sh
# ------------------------------------------------------------------------------------------
set -euo pipefail

WG_INTERFACE="${WG_INTERFACE:-wg0}"

echo "== Firewall panel-01 =="
echo "Interface WireGuard: ${WG_INTERFACE}"
echo
echo "Política padrão: negar toda entrada, permitir toda saída."
echo
echo "Regras a aplicar:"
echo "  - 22/tcp   (SSH)        somente via ${WG_INTERFACE}"
echo "  - 5432/tcp (PostgreSQL) somente via ${WG_INTERFACE}"
echo "  - 6379/tcp (Redis)      somente via ${WG_INTERFACE}"
echo "  - 80/tcp   (Painel)     público (desafio Let's Encrypt HTTP-01)"
echo "  - 443/tcp  (Painel)     público (HTTPS)"
echo
read -r -p "Confirma a aplicação dessas regras em ${WG_INTERFACE}? [y/N] " confirm
if [[ "${confirm}" != "y" && "${confirm}" != "Y" ]]; then
  echo "Cancelado."
  exit 1
fi

ufw default deny incoming
ufw default allow outgoing

ufw allow in on "${WG_INTERFACE}" to any port 22 proto tcp comment 'SSH via WireGuard'
ufw allow in on "${WG_INTERFACE}" to any port 5432 proto tcp comment 'PostgreSQL via WireGuard'
ufw allow in on "${WG_INTERFACE}" to any port 6379 proto tcp comment 'Redis via WireGuard'
ufw allow 80/tcp comment 'Painel - Let''s Encrypt HTTP-01'
ufw allow 443/tcp comment 'Painel - HTTPS publico'

echo
echo "Regras adicionadas. Revise com 'ufw status verbose' antes de confirmar o enable."
read -r -p "Habilitar o ufw agora (ufw enable)? [y/N] " enable_confirm
if [[ "${enable_confirm}" == "y" || "${enable_confirm}" == "Y" ]]; then
  ufw enable
else
  echo "ufw não habilitado. Rode 'sudo ufw enable' manualmente quando estiver pronto."
fi
