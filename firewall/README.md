# firewall/

Scripts `ufw` para os dois hosts do runbook "Pelican + Wings [ARM64]" — etapa 03 (Firewall e
exposição). Aplicam a mesma tabela de portas já documentada em `docker/README.md`.

| Script | Host | O que faz |
|---|---|---|
| `panel-01.sh` | Plano de controle (painel + banco + cache) | Nega tudo por padrão; libera SSH, PostgreSQL e Redis só pela WireGuard; libera `80/tcp`/`443/tcp` (painel) publicamente |
| `game-01.sh` | Nó de jogos ARM64 (Wings) | Nega tudo por padrão; libera SSH e API do Wings só pela WireGuard; libera `25565/tcp` (Velocity) publicamente; não libera SFTP (`2022/tcp`) nem o backend Fabric (`25566/tcp`) |

## Pré-requisitos

- WireGuard já configurado e ativo no host (feito fora deste repositório).
- Saber o nome da interface WireGuard no host (padrão assumido: `wg0`; ajuste com a variável
  `WG_INTERFACE` se for diferente).
- **Acesso de console ou fora de banda disponível** antes de rodar — se a interface errada for
  usada, o script pode bloquear o próprio acesso administrativo.

## Uso

```bash
# no host panel-01
sudo WG_INTERFACE=wg0 bash firewall/panel-01.sh

# no host game-01
sudo WG_INTERFACE=wg0 bash firewall/game-01.sh
```

Cada script mostra as regras antes de aplicá-las e pede confirmação antes de habilitar o
`ufw`. Depois de rodar, confira com:

```bash
sudo ufw status verbose
```

## Tabela de exposição (mesma de `docker/README.md`)

| Serviço | Porta | Host | Exposição |
|---|---|---|---|
| SSH | `22/tcp` | ambos | WireGuard |
| Painel HTTPS | `443/tcp` | panel-01 | público (Caddy embutido, sem proxy externo) |
| Painel HTTP | `80/tcp` | panel-01 | público (só desafio Let's Encrypt HTTP-01) |
| PostgreSQL | `5432/tcp` | panel-01 | WireGuard |
| Redis | `6379/tcp` | panel-01 | WireGuard |
| Wings API | `8080/tcp` | game-01 | WireGuard |
| Wings SFTP | `2022/tcp` | game-01 | desativado |
| Velocity | `25565/tcp` | game-01 | público |
| Fabric backend | `25566/tcp` | game-01 | privado (só Velocity) |

## Ressalva Docker + ufw

Containers Docker manipulam `iptables`/`nftables` diretamente e podem, em certas
configurações, tornar uma porta publicada acessível mesmo com regra de `ufw` negando —
`ufw` sozinho não é garantia contra isso. Depois que Wings e os eggs (Velocity, Fabric etc.)
estiverem no ar, valide de fora da WireGuard que só `25565/tcp` responde em `game-01` e que
só `80/tcp`/`443/tcp` respondem em `panel-01` (nada de `5432`/`6379`/`22` público) — isso faz
parte da etapa 08 (Hardening e validação) do runbook, não deste script.

## Fora de escopo

- Regras internas para os containers do Wings (Velocity, VeloAuth, NanoLimbo, Fabric) — isso é
  redes Docker/Wings, não firewall de host, além da liberação de `25565/tcp` já coberta aqui.
- Aplicação remota/automatizada — os scripts são para rodar manualmente em cada host,
  seguindo a decisão de instalação manual do runbook.
- Regras de security group do provedor de nuvem — depende do provedor ainda pendente de
  definição (ver `docker/.env.example`).
