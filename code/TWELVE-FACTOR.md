# The Twelve Factors in Our Example

This page goes through the [twelve factors](https://12factor.net) one by one on
the setup in [`compose-spring.yaml`](compose-spring.yaml):

```text
browser ──► frontend ──► proxy ──► backend ×2 ──► db
            Flask        Traefik    Spring Boot    PostgreSQL
            :5000        :8000                     (volume db-data)
```

For each factor: what the Python code, the Spring Boot code and Docker / Compose
contribute, how to see it, and where the example falls short. An example does
not have to follow every factor – but you should know which ones it breaks,
and why.

The FastAPI backend in [`backend-fastapi/`](backend-fastapi/) is the
same API in Python. [`compose-lb.yaml`](compose-lb.yaml) is the same setup with
it, without a database.

## Run it

From the `code/` folder. `COMPOSE_FILE` saves the `-f compose-spring.yaml` in
every command – itself a piece of configuration from the environment:

```bash
cd code
export COMPOSE_FILE=compose-spring.yaml
docker compose up -d --build
docker compose ps
```

The first build takes a minute or two – Maven downloads its dependencies.

| Port | What |
|---|---|
| 5000 | Web UI (frontend) |
| 8000 | API through the load balancer, e.g. `curl localhost:8000/hello` |
| 8080 | Traefik dashboard |

At the end, `docker compose down` stops everything and keeps the data;
`docker compose down -v` removes the volume too. `unset COMPOSE_FILE` brings
back the default `compose.yaml`.

---

## I. Codebase – one codebase, many deploys

- **Repository:** everything is in one Git repository. The same commit runs in
  your codespace, on my laptop and on every other machine that clones it –
  one codebase, many deploys.
- **Python and Spring Boot:** each service is a folder of its own with its own
  `Dockerfile` and its own dependency file. The folder is the build context;
  nothing is shared between the services.
- **Compose:** `build: ./backend-spring` and `build: ./frontend-flask` point
  into the repository – the deployment description is versioned together with
  the code.

**See it**

```bash
git log --oneline -- backend-spring
git log --oneline -- frontend-flask
```

**Falls short:** twelve-factor says *one app – one codebase*. Several apps in
one repository form a distributed system, and each of them should be an app
with a codebase of its own. This repository holds a frontend, two backends, a
toolbox image – and the lecture material. For a lecture that is practical. In a
real project: one repository per service, or a monorepo in which every folder
is built, versioned and deployed on its own.

## II. Dependencies – explicitly declare and isolate

- **Python:** [`requirements.txt`](frontend-flask/requirements.txt) lists
  Flask, gunicorn and requests; `pip install -r requirements.txt` in the
  Dockerfile installs them.
- **Spring Boot:** [`pom.xml`](backend-spring/pom.xml) lists the starters and
  both database drivers. The versions come from one place: the parent
  `spring-boot-starter-parent` 4.2.0 fixes the versions of all the Spring and
  third-party libraries it manages – `pom.xml` itself names none.
- **Docker:** the base image declares the system level too – `python:3.12-slim`,
  `eclipse-temurin:25-jre`. Every container has its own dependencies; there is
  no virtualenv and no system-wide Java to keep in sync.

**See it**

```bash
docker compose exec frontend pip freeze
docker compose exec backend java -version
```

**Falls short:** `Flask>=3.0,<4.0` is a range. A build today and a build in
three months can get different versions – declared, but not reproducible. A lock
file (`pip freeze > requirements.lock`, `uv.lock`) fixes the exact versions.
Image tags move as well: `python:3.12-slim` and `postgres:18` get updates under
the same tag; only a digest (`postgres:18@sha256:…`) is fixed.

## III. Config – store config in the environment

- **Python:** [`frontend-flask/app.py`](frontend-flask/app.py) reads
  `BACKEND_URL` and `FLASK_SECRET_KEY` from the environment, with a default
  for local development.
- **Spring Boot:**
  [`application.properties`](backend-spring/src/main/resources/application.properties)
  holds the defaults (H2 in memory). The profile `postgres` switches to
  PostgreSQL:
  [`application-postgres.properties`](backend-spring/src/main/resources/application-postgres.properties)
  contains only the URL. `SPRING_PROFILES_ACTIVE=postgres` activates it – the
  same jar runs with H2 or PostgreSQL, no rebuild, no code change.
- **Spring Boot, environment variables:** Spring maps every environment
  variable to a property – `SPRING_DATASOURCE_PASSWORD` sets
  `spring.datasource.password`, `SPRING_DATASOURCE_URL` would override the URL
  of the profile. Username and password are never in a properties file.
- **Profiles and twelve-factor:** the profile is named after the backing
  service, not after an environment. Twelve-factor warns against config grouped
  into environments such as `dev`, `test` and `prod` – with every new deploy,
  there is one more group to maintain.
- **Compose:** the `environment:` blocks set `BACKEND_URL`,
  `SPRING_PROFILES_ACTIVE`, `SPRING_DATASOURCE_*` and `POSTGRES_*`. Traefik is
  configured entirely by command-line flags and by labels on the backend – no
  config file.

**See it**

```bash
docker compose config
docker compose exec backend env
docker compose logs backend | grep "profile is active"
curl localhost:8000/hello
```

`docker compose config` shows the configuration as Compose resolves it.
`/hello` names the database in use: `PostgreSQL`. Set
`SPRING_PROFILES_ACTIVE: default` in `compose-spring.yaml`, run
`docker compose up -d` again – the backends are recreated, the log says
`The following 1 profile is active: "default"`, and `/hello` says `H2`.

**Falls short:** the litmus test of twelve-factor – *could the codebase be made
open source at any moment without exposing credentials?* This repository *is*
public, and the database password is in the compose file. Acceptable here: the
password only opens a container on your own machine. In a real project: a
`.env` file that is not committed, `${POSTGRES_PASSWORD}` in the compose file,
or Docker secrets. Also: the ports of the Python services are fixed in their
Dockerfiles (`--port 8000`, `--bind 0.0.0.0:5000`); Spring's port could be
changed with `SERVER_PORT`.

## IV. Backing services – treat backing services as attached resources

- **Spring Boot:** PostgreSQL is attached by a URL. Another container, a
  managed database in the cloud – a different URL, the same code.
- **Python:** for the frontend, the backend is a backing service as well:
  `BACKEND_URL`. Whether a FastAPI or a Spring Boot backend answers, and
  whether a load balancer is in between, the frontend does not know.
- **Compose:** `compose-lb.yaml` and `compose-spring.yaml` swap the backend –
  the frontend image stays the same.

**See it**

```bash
curl localhost:8000/hello
docker compose exec frontend env
```

**Falls short:** H2 in memory is not an attached resource – it runs inside the
backend process. That is the point of the H2 mode: it shows what happens when
state is *not* moved out.

## V. Build, release, run – strictly separate build and run stages

- **Build:** `docker compose build` turns the code into images. The
  [Spring Dockerfile](backend-spring/Dockerfile) has two stages: Maven and the
  JDK build the jar, the final image only contains the Java runtime and the jar.
- **Release:** image plus the configuration of an environment – what
  `docker compose config` shows.
- **Run:** `docker compose up` starts containers from it. Code is never changed
  in a running container; a change means a new build.

**See it**

```bash
docker compose build
docker images
docker history shopping-backend-spring
```

**Falls short:** there is no release with an identity. The images are called
`shopping-backend-spring` and `shopping-frontend`, tag `latest`, and
`pull_policy: build` rebuilds the backend on every `up`. Which version is
running, and what to roll back to? An image with a version (`image: …:v2`, see
[`compose-build-image.yaml`](compose-build-image.yaml)) pushed to a registry
is a release you can name.

This factor is about versioning and CI/CD: a pipeline builds an image once,
gives it a version, and deploys that same image with the configuration of each
environment. The setup is prepared for it – Dockerfiles, configuration kept
apart from the image – but there is no registry and no pipeline in this
example yet, so it cannot be shown here.

## VI. Processes – execute the app as one or more stateless processes

- **FastAPI backend:** `shopping_list: dict = {}` – the state lives in the
  process. This breaks the factor, on purpose: see
  [tutorial 07](../tutorials/07-scaling.md).
- **Spring Boot with H2:** the same violation, hidden behind JPA.
- **Spring Boot with PostgreSQL:** stateless. Any instance can answer any
  request, any instance can disappear.
- **Frontend:** stores no data. Flash messages are kept in a signed cookie in
  the browser, not on the server.

**See it**

```bash
curl -X POST localhost:8000/shopping-list -H 'Content-Type: application/json' -d '{"name":"apples","amount":3}'
curl localhost:8000/kill
curl localhost:8000/shopping-list
```

The killed request answers `Bad Gateway`. The list is still there – with every
instance and after the kill. In H2 mode it is not.

**Falls short:** without `FLASK_SECRET_KEY`, every frontend process creates a
random key. A second frontend instance cannot read the cookies signed by the
first one – flash messages would get lost. A process that generates part of its
own configuration is a small piece of state, too.

## VII. Port binding – export services via port binding

- **Python:** gunicorn (frontend) and uvicorn (FastAPI) are part of the
  application – it brings its own web server.
- **Spring Boot:** Tomcat is embedded in the jar. The classic Java way – a WAR
  file deployed into an application server – is exactly what this factor
  replaces.
- **Compose:** `ports:` publishes only the frontend and the proxy. The backends
  and the database are reachable inside the Compose network only.

**See it**

```bash
docker compose logs frontend backend | grep -E "Listening at|Tomcat started"
docker compose ps
```

## VIII. Concurrency – scale out via the process model

- **Compose:** each component scales on its own – one frontend, two backends,
  one database. `--scale` starts more processes of one type; Traefik finds them
  through their labels.
- **Inside a process:** gunicorn runs one worker, uvicorn one process with an
  event loop, Tomcat a pool of threads. Twelve-factor scales by adding
  processes, not by making one process bigger.

**See it**

```bash
docker compose up -d --scale backend=4
for i in 1 2 3 4 5 6; do curl -s localhost:8000/hello; echo; done
```

**Falls short:** the frontend cannot be scaled.

```bash
docker compose up -d --scale frontend=2
```

The second instance fails with `port is already allocated` – only one container
can bind host port 5000. The fix is in the setup, not in the code: put the
frontend behind the load balancer as well.

## IX. Disposability – fast startup and graceful shutdown

- **Startup:** the Python services are up in under a second, Spring Boot in
  about two seconds.
- **Shutdown:** `docker stop` sends `SIGTERM`. All three applications finish
  open requests and stop within a fraction of a second – Spring Boot logs
  `Graceful shutdown complete`, gunicorn `Handling signal: term`. The
  Dockerfiles use the exec form `CMD ["java", "-jar", "app.jar"]`: the
  application itself is process 1 in the container and gets the signal.
- **Sudden death:** `/kill` ends the process with exit code 1, without any
  shutdown. `restart: on-failure` starts it again; the database keeps the
  data.

**See it**

```bash
docker compose logs backend | grep "Started ShoppingBackendApplication"
docker compose stop backend
docker compose logs backend | tail -5
docker compose start backend
```

**Falls short:** every backend instance runs `schema.sql` at startup and needs
the database for it – the backend cannot start without it. Compose waits for
the database (`depends_on` with `condition: service_healthy`); in production
the backend should survive a database that comes later.

## X. Dev/prod parity – keep development and production as similar as possible

- **Docker:** the same images and the same compose file run on a Mac, in a
  codespace and on a server. Docker closes the tools gap: the same Python, the
  same Java, the same PostgreSQL everywhere.

**Falls short:** the H2 default is exactly what twelve-factor warns against – a
lightweight database for development, a different one in production. H2 and
PostgreSQL differ in SQL details, data types and locking; something that works
on H2 can fail on PostgreSQL. In the H2 mode it is there for the state demo;
for development, run PostgreSQL locally – which Compose makes easy. A second
gap: the images are built on the machine they run on, `arm64` on a Mac and
`amd64` in a codespace.

## XI. Logs – treat logs as event streams

- **All three applications** write to stdout and stderr – uvicorn, gunicorn and
  Spring Boot alike. No log files, no log rotation in the application.
- **Docker** collects the streams; `docker compose logs` merges them and puts
  the instance in front of every line (`backend-1 |`, `backend-2 |`).

**See it**

```bash
docker compose logs -f
```

**Falls short:** gunicorn and Spring Boot do not log individual requests by
default – you see the startup, but not who called what (uvicorn does). And each
component has its own format, which makes the merged stream hard to search.
Structured logs (JSON) and tracing come later in the semester with
OpenTelemetry.

## XII. Admin processes – run admin tasks as one-off processes

- **One-off processes in the same environment:** `docker compose exec` runs a
  command in a running container – with the same image, the same configuration,
  the same network.
- **Schema:** the table definition is code in the repository
  ([`schema.sql`](backend-spring/src/main/resources/schema.sql)) and ships with
  the application.

**See it**

```bash
docker compose exec db psql -U shopping -d shopping -c 'select * from shopping_item'
docker compose exec frontend flask --app app routes
```

The first one looks into the database, the second lists the routes of the
frontend – both without installing anything locally.

**Falls short:** `schema.sql` runs on every start of every instance – not as a
one-off process. `CREATE TABLE IF NOT EXISTS` makes that harmless, but it does
not change a table that already exists. Tools such as Flyway or Liquibase run
migrations in order, once, and remember what has been applied.

---

## Summary

| Factor | In the example | Falls short |
|---|---|---|
| I Codebase | Git, one repository, many deploys | several apps in one repository |
| II Dependencies | `requirements.txt`, `pom.xml`, base image | version ranges, moving image tags |
| III Config | environment variables, profile named after the backing service | password in the public repository |
| IV Backing services | database and backend by URL | H2 runs inside the process |
| V Build, release, run | build images, add config, run | no versioned release |
| VI Processes | stateless with PostgreSQL | FastAPI and H2 hold state; random secret key |
| VII Port binding | embedded web servers, only two ports published | – |
| VIII Concurrency | `--scale backend=4` behind Traefik | frontend bound to one host port |
| IX Disposability | fast start, graceful stop, restart on failure | startup depends on the database |
| X Dev/prod parity | same images everywhere | H2 as the default database |
| XI Logs | stdout, `docker compose logs` | no request logs, mixed formats |
| XII Admin processes | `docker compose exec`, schema in the repo | schema on every start, no migrations |

## As a template for a project

What this example consists of could be the skeleton of a project:

- a repository with a compose file and the services underneath, each
  containerized with its own Dockerfile
- at least two components in different languages that talk to each other
  over the network
- a README that says how to run it, which ports to open and what to look at
- a page like this one: which factors the project follows, where to see it,
  and which ones it deliberately breaks
