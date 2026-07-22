## ADDED Requirements

### Requirement: Wings daemon has a dedicated Compose service definition
The repository SHALL define a `docker/services/wings/docker-compose.yml` service for the Wings daemon, intended to run on the ARM64 game-node host separately from the panel host.

#### Scenario: Wings service file exists and is independently composable
- **WHEN** `docker/services/wings/docker-compose.yml` is inspected
- **THEN** it defines a `wings` service that can be brought up on its own (e.g. `docker compose -f services/wings/docker-compose.yml up -d`) without requiring the panel, database, or cache services on the same host

### Requirement: Wings API is not exposed on the public interface
The Wings service SHALL NOT publish its API port (`8080/tcp`) to the host's public interface; it must only be reachable via the WireGuard-bound address.

#### Scenario: No public port publish for Wings API
- **WHEN** `docker/services/wings/docker-compose.yml` is inspected
- **THEN** it does not publish `8080/tcp` on a public/all-interfaces bind (e.g. no bare `8080:8080` or `0.0.0.0:8080:8080`); any bind is scoped to the WireGuard interface/IP

### Requirement: Wings SFTP is disabled by default
The Wings service SHALL ship with SFTP (`2022/tcp`) disabled by default, matching the "manter Wings SFTP desativado inicialmente" decision.

#### Scenario: SFTP port not published by default
- **WHEN** `docker/services/wings/docker-compose.yml` is inspected in its default configuration
- **THEN** port `2022/tcp` is not published/enabled

### Requirement: Wings image version is pinned
The Wings image tag SHALL be driven by an explicit environment variable, not a floating tag, consistent with "fixar versões ... e imagens Docker."

#### Scenario: Wings image tag is configurable and non-floating
- **WHEN** `docker/services/wings/docker-compose.yml` is inspected
- **THEN** the `image:` tag is set via an environment variable with no default of `latest`
