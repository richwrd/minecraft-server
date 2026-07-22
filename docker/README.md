# docker/

Orquestração Docker Compose do Pterodactyl Panel (imagem `hydrodactyl`), segmentada por serviço.

## Estrutura

```
docker/
├── docker-compose.yml          # orquestrador — apenas inclui os serviços abaixo
├── .env.example                # modelo de variáveis (copiar para .env)
├── .env                         # segredos reais (git-ignored, criar localmente)
└── services/
    ├── database/docker-compose.yml   # MariaDB
    ├── cache/docker-compose.yml      # Redis
    └── panel/docker-compose.yml      # Painel Pterodactyl/Hydrodactyl
```

Cada serviço vive em seu próprio arquivo, mantido independente. O `docker-compose.yml` raiz
usa o recurso `include:` do Compose (requer Docker Compose v2.20+) para juntá-los e definir a
rede compartilhada.

A senha do banco (`MYSQL_PASSWORD`) é definida uma única vez no `.env` e reutilizada tanto pelo
serviço `database` quanto pelo `panel` (`DB_PASSWORD`) — YAML anchors não funcionam entre
arquivos separados, então a variável de ambiente assume esse papel.

## Uso

```bash
cd docker
cp .env.example .env
# edite .env: defina MYSQL_PASSWORD, MYSQL_ROOT_PASSWORD, APP_URL, etc.

docker compose up -d
```

O serviço `mail` referenciado por `MAIL_HOST` (padrão `mail`) não está incluído aqui — aponte
para um servidor SMTP externo, ou adicione seu próprio serviço de mail (ex.: MailHog) em
`services/mail/docker-compose.yml` e inclua-o no orquestrador.
