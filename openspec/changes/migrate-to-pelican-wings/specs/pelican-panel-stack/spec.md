## ADDED Requirements

### Requirement: Panel service runs Pelican, not Pterodactyl/Hydrodactyl
The `docker/services/panel` Compose service SHALL run a Pelican Panel image, pinned to an explicit version via environment variable, with no `pterodactyl`- or `hydrodactyl`-named image, volume path, or default value remaining anywhere in the panel service definition.

#### Scenario: Panel image is Pelican and version-pinned
- **WHEN** `docker/services/panel/docker-compose.yml` is inspected
- **THEN** the `image:` references a Pelican Panel image and its tag is driven by an environment variable (not `latest`) that must be set for the stack to start

#### Scenario: No leftover Pterodactyl naming
- **WHEN** `docker/docker-compose.yml`, `docker/services/panel/docker-compose.yml`, and `docker/.env.example` are inspected
- **THEN** none of them reference `pterodactyl` or `hydrodactyl` in image names, the Compose project name, volume host paths, or default environment values

### Requirement: Panel is backed by PostgreSQL 16 and Redis 7, not MariaDB
The panel's database backend SHALL be `postgres:16-alpine` with a dedicated `pelican` database and user, and its cache/session/queue backend SHALL be `redis:7-alpine`.

#### Scenario: Database service uses Postgres 16 Alpine
- **WHEN** `docker/services/database/docker-compose.yml` is inspected
- **THEN** the `image:` is `postgres:16-alpine` and a `pelican` database/user is provisioned via environment variables

#### Scenario: Cache service is pinned to Redis 7 Alpine
- **WHEN** `docker/services/cache/docker-compose.yml` is inspected
- **THEN** the `image:` is exactly `redis:7-alpine` (not the floating `redis:alpine` tag)

#### Scenario: Panel points at Postgres, not MariaDB
- **WHEN** the panel service's database environment variables are inspected
- **THEN** they configure a PostgreSQL connection (host, port `5432`, `pelican` database/user) and no MariaDB/MySQL-specific variable remains

### Requirement: No floating image tags in the control-plane stack
Every image used by the panel, database, and cache services SHALL be pinned to an explicit, non-floating version tag.

#### Scenario: All control-plane images are version-pinned
- **WHEN** the `image:` field of the panel, database, and cache services is inspected
- **THEN** none of them is `latest`, a bare `alpine`, or otherwise unpinned to a specific version
