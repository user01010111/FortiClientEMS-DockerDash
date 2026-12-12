# FortiClient EMS 7.4.7 monitoring

Use this branch with **EMS 7.4.7.2194 and local PostgreSQL 15**. For PostgreSQL 18 see [EMS 8.0.1](https://github.com/user01010111/FortiClientEMS-DockerDash/tree/ems-8.0).

## Grafana database access

Use a dedicated PostgreSQL login for the two SQL datasources. [Review the column grants](grafana/reader.sql) against your EMS schema first. They cover the supplied dashboard queries in `fcm` and `fcm_default` with no database prefix. The dashboard site filter does not limit the rows a data source user can query.

For a new reader, run `docker compose -f docker-compose.yaml exec db psql -X -U postgres -d fcm` from the EMS directory **before linking the override**. In psql, create the login and set its password at the prompt.

```sql
CREATE ROLE grafana_reader LOGIN;
\password grafana_reader
\q
```

Skip login creation for an existing reader. Apply the reviewed grants from the EMS directory. Each database has its own transaction.

```bash
docker compose -f docker-compose.yaml exec -T db psql -X -U postgres -d fcm < FortiClientEMS-DockerDash/grafana/reader.sql
```

Merge [the four settings](.env.example) into the existing EMS `.env`. Set `GRAFANA_DB_PASSWORD` to the reader password. Existing DockerDash installations also need this setting. Keep the vendor `POSTGRES_PASSWORD` unchanged. `GF_ADMIN_PASSWORD` sets the initial Grafana password only.

The PostgreSQL exporter uses the existing lab database account unless you set both `PG_EXPORTER_USER` and `PG_EXPORTER_PASSWORD`. For a separate statistics login, check database access and statistics permissions against the enabled collectors. The PgBouncer exporter uses the EMS credentials separately.

## Install

1. Back up the EMS Compose files, `.env` and Grafana state. Clone `ems-7.4` as `FortiClientEMS-DockerDash` beside `docker-compose.yaml`. Prepare the [Grafana reader](#grafana-database-access).
2. Compare [nginx.conf](nginx/nginx.conf) with your running EMS configuration. Replace the example certificate and key paths for **both 443 and 10443**. Keep the vendor routes and match the status listener’s allow-list to the exporter network. The Grafana locations, WebSocket proxy, metrics denial and status listener are already present.
3. From the EMS directory, link the override if none exists. Otherwise merge it. Keep existing volume names. The monitoring images are pinned by digest. The PgBouncer image is Linux/amd64. cAdvisor runs privileged and reads host mounts.

```bash
ln -s FortiClientEMS-DockerDash/docker-compose.override.yml docker-compose.override.yml
docker compose config --quiet
```

Follow the [7.4.7 guide](https://forti.blog/guides/forticlient-ems-7-4-observability-guide#installation) to start the services. Prometheus now reads [a static configuration](prometheus/prometheus.yml) and scrapes Grafana directly. Remove any local override that still references the old template or entrypoint.

## Verify and maintain

- Check `nginx -t` in the EMS nginx container. Open `https://<fqdn>/grafana/`. The external `/grafana/metrics` path should return 403.
- Expect 13 dashboards and four working datasources. On the dedicated Prometheus instance, `sum(up)` should be 15 and `sum(probe_success)` should be 4. HTTPS probes use Docker names and skip certificate verification.
- Scope the Compose project filter to the project you want. Business queries use `vdom_id = 1`. Endpoint counts deduplicate client-user reports by client ID.
- Edit dashboard JSON in Git. Grafana polls it every 30 seconds. Before an EMS upgrade, compare the vendor nginx template and database schema with this version.
- To roll back monitoring, stop the added services and restore your previous configuration and Grafana state. Recreate the affected services with their existing volumes. Avoid `docker compose down -v`.

## Screenshot Gallery

Representative screenshots from the working stack are included under [`docs/screenshots/`](docs/screenshots/). Log-heavy views are intentionally omitted or redacted where they would otherwise expose request details or client addresses.

<details>
<summary>View dashboard screenshots</summary>

### EMS views

![EMS Fleet Overview](docs/screenshots/ems-fleet-overview.png)
![EMS Security Posture](docs/screenshots/ems-security-posture.png)
![EMS Policies & ZTNA](docs/screenshots/ems-policies-ztna.png)
![EMS Admin & Licensing](docs/screenshots/ems-admin-licensing.png)

### Platform views

![EMS Stack Overview](docs/screenshots/ems-stack-overview.png)
![EMS Host Health](docs/screenshots/ems-host-health.png)
![EMS Datastores](docs/screenshots/ems-datastores.png)
![EMS Containers](docs/screenshots/ems-containers.png)

### Control plane views

![EMS Control Plane](docs/screenshots/ems-control-plane.png)
![EMS Reverse Proxy](docs/screenshots/ems-reverse-proxy.png)

</details>

## EMS service maps

The 7.4.7.2194 bundle declares 30 services and 83 startup dependencies. Arrows in the service maps point from each prerequisite to its dependant. The port map shows host bindings. Firewall rules determine which clients can connect.

<details>
<summary>1. All startup dependencies</summary>

```mermaid
flowchart TD
  subgraph Edge["Published entry points"]
    nginx["nginx
80, 443, 10443"]
    fos["fos
8015, 50000"]
    ecsocksrv["ecsocksrv
8013"]
    adevtsrv["adevtsrv
8871"]
    scep["scep
4001, 4002"]
    chromebook["chromebook
8443"]
  end

  subgraph Platform["Core platform"]
    db["db"]
    redis["redis"]
    consul["consul"]
    deploy["deploy"]
    pgbouncer["pgbouncer"]
    ws_pgbouncer["ws_pgbouncer"]
    das["das"]
    dbop["dbop"]
    daemons["daemons"]
    webserver["webserver"]
    monitor["monitor"]
    adconnector["adconnector"]
    ztna["ztna"]
    mdmproxy["mdmproxy"]
  end

  subgraph Workers["Worker services"]
    probe["probe"]
    reg["reg"]
    tag["tag"]
    ka["ka"]
    upload["upload"]
    event["event"]
    forensics["forensics"]
  end

  subgraph BuiltInObs["Bundled observability"]
    promtail["promtail"]
    loki["loki"]
    grafana["grafana"]
  end

  deploy --> db
  promtail --> db
  promtail --> webserver
  redis --> webserver

  db --> pgbouncer
  db --> ws_pgbouncer
  db --> consul
  db --> redis
  deploy --> redis

  db --> das
  redis --> das

  das --> fos
  db --> fos

  db --> ecsocksrv
  consul --> ecsocksrv
  fos --> ecsocksrv

  db --> adevtsrv
  fos --> adevtsrv
  consul --> adevtsrv
  redis --> adevtsrv

  db --> probe
  das --> probe
  fos --> probe
  consul --> probe
  redis --> probe

  db --> reg
  das --> reg
  fos --> reg
  consul --> reg
  redis --> reg

  db --> tag
  das --> tag
  fos --> tag
  consul --> tag
  redis --> tag

  db --> ka
  das --> ka
  fos --> ka
  consul --> ka
  redis --> ka

  db --> upload
  das --> upload
  fos --> upload
  consul --> upload
  redis --> upload

  db --> event
  das --> event
  fos --> event
  consul --> event
  redis --> event

  db --> forensics
  das --> forensics
  fos --> forensics
  consul --> forensics
  redis --> forensics

  db --> dbop
  das --> dbop
  fos --> dbop
  consul --> dbop
  redis --> dbop

  db --> ztna
  das --> ztna
  redis --> ztna

  promtail --> mdmproxy
  pgbouncer --> mdmproxy
  nginx --> mdmproxy
  webserver --> mdmproxy

  pgbouncer --> scep
  nginx --> scep
  webserver --> scep
  mdmproxy --> scep

  das --> chromebook

  ztna --> nginx

  db --> daemons
  das --> daemons
  redis --> daemons
  fos --> daemons

  das --> monitor
  redis --> monitor

  db --> adconnector
  das --> adconnector
  redis --> adconnector

  loki --> promtail
```

</details>

<details>
<summary>2. Published TCP ports</summary>

```mermaid
flowchart LR
  Internet["Host TCP bindings"]

  subgraph EMS["Vanilla EMS published services"]
    nginx["nginx
80, 443, 10443"]
    fos["fos
8015, 50000"]
    ecsocksrv["ecsocksrv
8013"]
    adevtsrv["adevtsrv
8871"]
    scep["scep
4001, 4002"]
    chromebook["chromebook
8443"]
  end

  Internet --> nginx
  Internet --> fos
  Internet --> ecsocksrv
  Internet --> adevtsrv
  Internet --> scep
  Internet --> chromebook
```

</details>

<details>
<summary>3. Selected startup dependencies by function</summary>

```mermaid
flowchart TB
  subgraph Public["Published services"]
    PublicWeb["Web entry
(nginx)"]
    FOS["Core EMS network service
(fos)"]
    ECSock["Endpoint socket service
(ecsocksrv)"]
    ADEvents["AD event listener
(adevtsrv)"]
    SCEP["Certificate enrolment service
(scep)"]
    Chromebook["Chromebook service
(chromebook)"]
  end

  subgraph App["Application and control plane"]
    WebUI["EMS web application
(webserver)"]
    Bootstrap["Deployment/bootstrap
(deploy)"]
    DAS["Core backend service
(das)"]
    DBOP["Database operations
(dbop)"]
    Daemons["Shared background daemons
(daemons)"]
    Monitor["Monitoring worker
(monitor)"]
    ADConnector["Active Directory connector
(adconnector)"]
    ZTNA["ZTNA service
(ztna)"]
    MDM["MDM proxy
(mdmproxy)"]
  end

  subgraph Data["Data and coordination"]
    Postgres["PostgreSQL
(db)"]
    PgBouncer["PgBouncer
(pgbouncer)"]
    WsPgBouncer["Webserver PgBouncer
(ws_pgbouncer)"]
    Redis["Redis cache / queue
(redis)"]
    Consul["Service coordination
(consul)"]
  end

  subgraph Workers["Background workers"]
    Probe["Probe worker
(probe)"]
    Register["Register worker
(reg)"]
    Tag["Tag worker
(tag)"]
    KeepAlive["Keepalive worker
(ka)"]
    Upload["Upload worker
(upload)"]
    Event["Event worker
(event)"]
    Forensics["Forensics worker
(forensics)"]
  end

  subgraph Logs["Bundled logging and dashboards"]
    Promtail["Promtail"]
    Loki["Loki"]
    Grafana["Grafana"]
  end

  Promtail --> WebUI
  Redis --> WebUI
  PublicWeb --> MDM
  PublicWeb --> SCEP
  ZTNA --> PublicWeb

  Bootstrap --> Postgres
  Promtail --> Postgres
  Bootstrap --> Redis
  Postgres --> PgBouncer
  Postgres --> WsPgBouncer
  Postgres --> DAS
  Postgres --> DBOP
  Postgres --> Daemons
  Postgres --> ADConnector

  Redis --> DAS
  Redis --> Daemons
  Redis --> Monitor
  Redis --> ADConnector
  Redis --> ZTNA

  DAS --> FOS
  DAS --> Probe
  DAS --> Register
  DAS --> Tag
  DAS --> KeepAlive
  DAS --> Upload
  DAS --> Event
  DAS --> Forensics
  DAS --> Chromebook

  Consul --> Probe
  Consul --> Register
  Consul --> Tag
  Consul --> KeepAlive
  Consul --> Upload
  Consul --> Event
  Consul --> Forensics

  Loki --> Promtail
```

</details>

## Offline checks

With Python 3, PyYAML and `promtool` on your path, run `python3 tests/check_monitoring.py`. The test checks each configured scrape target and simulates a failed probe while its scrape still succeeds.
