#!/usr/bin/env bash
# ------------------------------------------------------------------------------------------
# Firewall (ufw) — game-01, nó de jogos ARM64 (Wings)
#
# Pré-requisito: WireGuard já ativo neste host (fora do escopo deste script).
# Rode com console/acesso fora de banda disponível — se WG_INTERFACE estiver errado, este
# script pode derrubar seu próprio acesso administrativo.
#
# Wings SFTP (2022/tcp) e o backend Fabric (25566/tcp) não recebem nenhuma regra de
# liberação — ficam bloqueados pela política padrão de negar entrada.
#
# Uso:
#   sudo WG_INTERFACE=wg0 bash firewall/game-01.sh
# ------------------------------------------------------------------------------------------
set -euo pipefail

WG_INTERFACE="${WG_INTERFACE:-wg0}"

echo "== Firewall game-01 =="
echo "Interface WireGuard: ${WG_INTERFACE}"
echo
echo "Política padrão: negar toda entrada, permitir toda saída."
echo
echo "Regras a aplicar:"
echo "  - 22/tcp    (SSH)         somente via ${WG_INTERFACE}"
echo "  - 8080/tcp  (Wings API)   somente via ${WG_INTERFACE}"
echo "  - 25565/tcp (Velocity)    público (única porta de jogo aberta à internet)"
echo
echo "Sem regra para 2022/tcp (Wings SFTP, desativado) nem 25566/tcp (Fabric backend, privado)."
echo
read -r -p "Confirma a aplicação dessas regras em ${WG_INTERFACE}? [y/N] " confirm
if [[ "${confirm}" != "y" && "${confirm}" != "Y" ]]; then
  echo "Cancelado."
  exit 1
fi

ufw default deny incoming
ufw default allow outgoing

ufw allow in on "${WG_INTERFACE}" to any port 22 proto tcp comment 'SSH via WireGuard'
ufw allow in on "${WG_INTERFACE}" to any port 8080 proto tcp comment 'Wings API via WireGuard'
ufw allow 25565/tcp comment 'Velocity - publico'

echo
echo "Regras adicionadas. Revise com 'ufw status verbose' antes de confirmar o enable."
echo "Lembrete: depois que Wings/eggs estiverem no ar, confirme que 25566/tcp (Fabric) e"
echo "2022/tcp (SFTP) realmente não respondem pela internet — containers Docker podem"
echo "manipular iptables por conta própria e contornar o ufw (ver firewall/README.md)."
read -r -p "Habilitar o ufw agora (ufw enable)? [y/N] " enable_confirm
if [[ "${enable_confirm}" == "y" || "${enable_confirm}" == "Y" ]]; then
  ufw enable
else
  echo "ufw não habilitado. Rode 'sudo ufw enable' manualmente quando estiver pronto."
fi
