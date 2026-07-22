# docker/

Orquestração Docker Compose do **Pelican Panel** + **Wings**, conforme o runbook "🎮 Pelican +
Wings [ARM64]" (fonte de verdade em produção). Substitui o scaffold antigo baseado em
Pterodactyl/Hydrodactyl + MariaDB.

> ⚠️ O Pelican Panel ainda está em beta, e o suporte a PostgreSQL especificamente é mais novo
> e menos testado que MySQL/MariaDB. Fixe as versões, valide em homologação ARM64 e teste a
> restauração de backup antes de ir para produção.

## Topologia — dois hosts

- **panel-01** (plano de controle): `docker-compose.yml` raiz — painel, banco, cache.
- **game-01** (nó de jogos ARM64): `services/wings/docker-compose.yml` — só o Wings, subido
  separadamente nesse host.

Velocity, VeloAuth, NanoLimbo, FabricProxy-Lite e o backend Cobbleverse Fabric **não** são
serviços deste repositório: são eggs/servidores gerenciados pelo Wings através do painel,
seguindo o catálogo `pelican-eggs/minecraft`.

## Estrutura

```
docker/
├── docker-compose.yml              # orquestrador do panel-01 — inclui database, cache, panel
├── .env.example                    # modelo de variáveis (copiar para .env em cada host)
├── .env                            # segredos reais (git-ignored, criar localmente)
└── services/
    ├── database/docker-compose.yml   # PostgreSQL 16 Alpine
    ├── cache/docker-compose.yml      # Redis 7 Alpine
    ├── panel/docker-compose.yml      # Pelican Panel
    └── wings/docker-compose.yml      # Wings — sobe isolado no game-01, não incluído acima
```

## Acesso administrativo

WireGuard já está configurado e é o único caminho de administração. Duas opções para o
painel:

### A. Somente WireGuard (padrão deste compose)
- O serviço `panel` publica `80`/`443` **apenas** no IP WireGuard do host (`WIREGUARD_IP`
  no `.env`), nunca na interface pública.
- HTTPS usa certificado por DNS-01, CA privada ou certificado previamente emitido.
- Menor superfície de ataque — use esta opção a menos que clientes precisem acessar o
  painel diretamente.

### B. HTTPS público com proxy reverso (opt-in)
- Rode um NGINX/Caddy **fora deste compose**, na interface pública do host, encaminhando
  para `${WIREGUARD_IP}:443`.
- Não altere o bind do serviço `panel` para `0.0.0.0` — mantenha-o restrito à WireGuard e
  deixe o proxy reverso ser a única borda pública.
- Wings, SSH, PostgreSQL e Redis continuam acessíveis somente pela WireGuard em qualquer
  um dos dois modos.

## Portas e exposição

| Serviço | Porta | Exposição |
|---|---|---|
| WireGuard | `51820/udp` | Internet, com chaves autorizadas (já configurado, fora deste repo) |
| Painel HTTPS | `443/tcp` | WireGuard (padrão) ou Internet via proxy reverso, opção B |
| SSH | `22/tcp` | WireGuard |
| Wings API | `8080/tcp` | WireGuard |
| Wings SFTP | `2022/tcp` | Desativado por padrão |
| Velocity | `25565/tcp` | Internet — única entrada dos jogadores |
| Fabric backend | `25566/tcp` | Privado, só acessível pelo Velocity |
| PostgreSQL 16 | `5432/tcp` | Local/WireGuard — bancos `pelican` (e futuramente `veloauth`) |
| Redis 7 | `6379/tcp` | Local — cache, sessões e filas do Pelican |

A senha do banco (`POSTGRES_PASSWORD`) é definida uma única vez no `.env` e reutilizada tanto
pelo serviço `database` quanto pelo `panel` (`DB_PASSWORD`) — YAML anchors não funcionam entre
arquivos separados, então a variável de ambiente assume esse papel.

## Uso

### panel-01 (painel + banco + cache)
```bash
cd docker
cp .env.example .env
# edite .env: WIREGUARD_IP, POSTGRES_PASSWORD, PELICAN_PANEL_VERSION, APP_URL, etc.

docker compose up -d
```

### game-01 (Wings)
```bash
cd docker/services/wings
# reaproveite o mesmo .env preenchido (WIREGUARD_IP deste host, WINGS_VERSION, etc.)
cp ../../.env.example ../../.env   # se ainda não existir um .env neste host

docker compose up -d
```

O serviço `mail` referenciado por `MAIL_HOST` (padrão `mail`) não está incluído aqui —
aponte para um servidor SMTP externo (pendente — ver `.env.example`), ou use `MAIL_DRIVER=log`
enquanto isso (padrão atual, não envia e-mails de verdade).

## Pendências antes de produção

Ver a lista completa em `.env.example`. Resumo: versões fixas do Pelican/Wings, provedor e
domínios, quantidade de servidores e faixas de porta por jogo, destino/retenção de backup,
SMTP e monitoramento.
