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

WireGuard já está configurado e é o caminho exclusivo para SSH, API do Wings, PostgreSQL e
Redis — isso não muda independente do modo de acesso do painel.

O **painel é público** (opção B do runbook): `80`/`443` ficam publicados na interface pública
do host, e o Caddy já embutido na imagem oficial do Pelican termina o TLS automaticamente via
Let's Encrypt (desafio HTTP-01) — sem proxy reverso externo na frente.

Pré-requisitos para o certificado sair certo:
- `APP_URL` precisa ser um domínio público de verdade, resolvendo para o IP público deste
  host (domínio ainda pendente — ver `.env.example`).
- A porta `80/tcp` precisa estar alcançável pela internet tanto na emissão quanto em cada
  renovação do certificado (o desafio HTTP-01 não funciona sem isso).

> Alternativa não usada aqui: manter o painel só na WireGuard (opção A do runbook) exigiria
> DNS-01 ou uma CA privada, já que o HTTP-01 não funciona sem exposição pública — isso foi
> avaliado e descartado por complexidade (DNS-01 exigiria compilar um Caddy customizado com
> plugin de DNS). Ver `openspec/changes/migrate-to-pelican-wings/design.md`, decisão 6.

## Portas e exposição

| Serviço | Porta | Exposição |
|---|---|---|
| WireGuard | `51820/udp` | Internet, com chaves autorizadas (já configurado, fora deste repo) |
| Painel HTTPS | `443/tcp` | Internet — Caddy embutido no painel, sem proxy externo |
| Painel HTTP | `80/tcp` | Internet — só para o desafio Let's Encrypt HTTP-01 |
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
# edite .env: POSTGRES_PASSWORD, PELICAN_PANEL_VERSION, APP_URL (domínio público real), etc.
# WIREGUARD_IP não é usado pelo painel (agora público) — só pelo Wings, no game-01.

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
