# Rolling Update: from Python to Spring Boot – Step by Step

## 1. About

In [07 – Scaling](07-scaling.md), several instances of one backend ran behind Traefik. In this walkthrough you **replace** the backend while it is running: the FastAPI backend in Python makes way for the same API in Java with Spring Boot – one instance at a time, with requests running all the time. That is a **rolling update**, the way Kubernetes rolls out a new version of a Deployment. Here you do it by hand, so you see every step.

On the way you look at a **multi-stage build**, and at what goes wrong when a new instance gets requests before it is ready.

The shopping list does not survive the switch – each instance keeps its own list in memory. That is fine here: this walkthrough is about the switch, not about the data.

Every code block contains **exactly one command**. IDs in the outputs are examples; yours will differ.

### 1.1 Prerequisites

- [07 – Scaling](07-scaling.md) – Traefik, labels, `--scale`, the request loop in a second terminal
- A GitHub Codespace on this repository

> **On a Mac:** port 5000 is often taken by the AirPlay Receiver – change `"5000:5000"` to `"5001:5000"` in the Compose file and use port 5001.

## 2. The Spring Boot backend

Change into the `code` folder:

```bash
cd code
```

The Spring Boot backend is already there. Look at its files:

```bash
git ls-files backend-spring
```

> **Output**
> ```text
> backend-spring/.dockerignore
> backend-spring/.gitignore
> backend-spring/Dockerfile
> backend-spring/pom.xml
> backend-spring/src/main/java/de/hft/shopping/HelloController.java
> backend-spring/src/main/java/de/hft/shopping/ShoppingBackendApplication.java
> backend-spring/src/main/java/de/hft/shopping/ShoppingItem.java
> backend-spring/src/main/java/de/hft/shopping/ShoppingItemRepository.java
> backend-spring/src/main/java/de/hft/shopping/ShoppingListController.java
> backend-spring/src/main/resources/application-postgres.properties
> backend-spring/src/main/resources/application.properties
> backend-spring/src/main/resources/schema.sql
> ```

More files than `main.py` – but the same API: `/hello`, `/crash`, `/kill` and the `/shopping-list` endpoints, the same JSON, port 8000. That is what makes the switch possible: the frontend and Traefik do not notice which language answers.

| FastAPI | Spring Boot |
|---|---|
| `main.py` – everything in one file | `HelloController.java` (`/hello`, `/crash`, `/kill`), `ShoppingListController.java` (`/shopping-list`) |
| `ShoppingItem` (Pydantic) | `ShoppingItem.java` |
| a `dict` in memory | `ShoppingItemRepository.java` – a database through JPA, by default H2 in memory |
| `requirements.txt` | `pom.xml` |

One difference you will see in a moment: Spring's `/hello` also returns the database it uses, `"database":"H2"`. More about the backend and its PostgreSQL mode in [`code/README.md`](../code/README.md#spring-boot-backend).

## 3. The multi-stage build

Python is interpreted: the Dockerfile of the FastAPI backend copies `main.py` into an image with Python, and that is it. Java is compiled – something has to turn the source code into a jar first. Look at the Dockerfile:

```bash
cat backend-spring/Dockerfile
```

```dockerfile
# Stage 1: build the jar with Maven
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /src
COPY pom.xml .
# Download the dependencies in a layer of their own – it is reused as long as pom.xml does not change
RUN mvn -q dependency:go-offline
COPY src src
RUN mvn -q package

# Stage 2: only the Java runtime and the jar
FROM eclipse-temurin:25-jre
WORKDIR /app
COPY --from=build /src/target/app.jar app.jar
EXPOSE 8000
CMD ["java", "-jar", "app.jar"]
```

Two `FROM` lines – two **stages**:

- **Stage 1, `build`:** an image with Maven and the full JDK. It copies `pom.xml` first and downloads all dependencies, then copies the source code and builds `target/app.jar`. The order matters: as long as `pom.xml` does not change, the dependency layer comes from the cache – a code change only repeats the last two steps.
- **Stage 2:** a fresh image with only the Java **runtime** (JRE). `COPY --from=build` takes exactly one file from stage 1: the jar. Maven, the JDK, the source code and the downloaded dependencies stay behind.

The result: the build tools are not in the image that runs – smaller, and less that can be attacked. You do not need Java or Maven on your machine; Docker brings them for the build.

Build it. The first time takes a minute or two – Maven downloads its dependencies:

```bash
docker build -t shopping-backend-spring backend-spring
```

In the output, the steps of the two stages are labeled `[build 4/6]` and `[stage-1 3/3]`. Look at the image:

```bash
docker images shopping-backend-spring
```

> **Output**
> ```text
> IMAGE                            ID             DISK USAGE   CONTENT SIZE   EXTRA
> shopping-backend-spring:latest   254c5eeb9c33        413MB             0B
> ```

And at its layers:

```bash
docker history shopping-backend-spring
```

> **Output**
> ```text
> IMAGE          CREATED         CREATED BY                                      SIZE      COMMENT
> 254c5eeb9c33   2 minutes ago   CMD ["java" "-jar" "app.jar"]                   0B        buildkit.dockerfile.v0
> <missing>      2 minutes ago   EXPOSE 8000/tcp                                 0B        buildkit.dockerfile.v0
> <missing>      2 minutes ago   COPY /src/target/app.jar app.jar # buildkit     56MB      buildkit.dockerfile.v0
> <missing>      2 minutes ago   WORKDIR /app                                    0B        buildkit.dockerfile.v0
> <missing>      37 hours ago    ENTRYPOINT ["/__cacert_entrypoint.sh"]          0B        buildkit.dockerfile.v0
> ...
> ```

The top four layers are stage 2 of your Dockerfile, everything below comes from `eclipse-temurin:25-jre`. No `mvn`, no `COPY src` – stage 1 left no trace in the image. The jar alone is 56 MB: it contains the application *and* all its dependencies, including the web server.

Build again:

```bash
docker build -t shopping-backend-spring backend-spring
```

A few seconds – every step says `CACHED`.

### 3.1 Run it on its own

```bash
docker run -d --name spring-test -p 8001:8000 shopping-backend-spring
```

```bash
docker logs spring-test
```

Wait for the line `Started ShoppingBackendApplication in … seconds` – about two seconds – then call it (run `docker logs` again if it is not there yet):

```bash
curl localhost:8001/hello
```

> **Output**
> ```text
> {"message":"Good Morning!","hostname":"8d2f0c1a7b3e","database":"H2"}
> ```

Remove it again:

```bash
docker rm -f spring-test
```

## 4. The Compose file

```bash
cat compose-rolling.yaml
```

```yaml
name: shopping

# Both backends carry the same labels – Traefik puts all their containers
# into one load balancer, no matter which service they belong to.
x-backend-labels: &backend-labels
  - traefik.enable=true
  - traefik.http.routers.backend.rule=PathPrefix(`/`)
  - traefik.http.services.backend.loadbalancer.server.port=8000

services:
  proxy:
    image: traefik:v3.6
    command:
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --entrypoints.web.address=:80
      - --api.insecure=true
    ports:
      - "8000:80"
      - "8080:8080"
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
  backend-python:
    build: ./backend-fastapi
    deploy:
      replicas: 2
    labels: *backend-labels
  backend-spring:
    build: ./backend-spring
    deploy:
      replicas: 0
    labels: *backend-labels
  frontend:
    build: ./frontend-flask
    ports:
      - "5000:5000"
    environment:
      BACKEND_URL: http://proxy:80
    depends_on:
      - proxy
```

Compared with `compose-lb.yaml`:

- **Two backend services:** `backend-python` with 2 replicas, `backend-spring` with **0** – it exists, but no container runs.
- **The same labels for both.** `x-backend-labels` is not a service: Compose ignores top-level keys starting with `x-`. `&backend-labels` gives the list a name, `*backend-labels` inserts it – a YAML *anchor*, so the labels are written only once. Traefik sees containers with the router `backend` and the service `backend` – from two Compose services, but one load balancer.
- **Why two services and not one with a new `build:`?** If you change the image of a service and run `docker compose up`, Compose replaces its containers – each old one is stopped before its new one runs. No phase in which old and new run side by side, and a gap in between. With two services, you decide when which instance starts and stops.

```text
                                       ┌──> backend-python-1
browser ──5000──> frontend ──> proxy ──┼──> backend-python-2
curl ─────8000──────────────> proxy ───┘    backend-spring (0)
```

## 5. Start with the Python backend

```bash
docker compose -f compose-rolling.yaml up -d
```

```bash
docker compose -f compose-rolling.yaml ps
```

> **Output**
> ```text
> NAME                        IMAGE                     COMMAND                  SERVICE          CREATED         STATUS         PORTS
> shopping-backend-python-1   shopping-backend-python   "uvicorn main:app --…"   backend-python   4 seconds ago   Up 3 seconds   8000/tcp
> shopping-backend-python-2   shopping-backend-python   "uvicorn main:app --…"   backend-python   4 seconds ago   Up 3 seconds   8000/tcp
> shopping-frontend-1         shopping-frontend         "gunicorn --bind 0.0…"   frontend         4 seconds ago   Up 3 seconds   0.0.0.0:5000->5000/tcp, [::]:5000->5000/tcp
> shopping-proxy-1            traefik:v3.6              "/entrypoint.sh --pr…"   proxy            4 seconds ago   Up 3 seconds   0.0.0.0:8000->80/tcp, [::]:8000->80/tcp, 0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp
> ```

Two Python backends, no Spring backend. Look at the images:

```bash
docker images --filter "reference=shopping-*"
```

> **Output**
> ```text
> IMAGE                            ID             DISK USAGE   CONTENT SIZE   EXTRA
> shopping-backend-python:latest   1f0f82f22cd2        169MB             0B   U
> shopping-backend-spring:latest   254c5eeb9c33        413MB             0B
> shopping-frontend:latest         8e5ee44c10d8        163MB             0B   U
> ```

Compose names the images `<project>-<service>` – `shopping-backend-spring` is exactly the name you built in section 3, so Compose did not build it again. `U` marks the images in use; the Spring image is not, yet.

Open a **second terminal**, change into `code`, and start the request loop from tutorial 07. Leave it running:

```bash
cd code
```

```bash
while true; do curl -s localhost:8000/hello; echo; sleep 1; done
```

> **Output**
> ```text
> {"message":"Good Morning!","hostname":"e721c76f3293"}
> {"message":"Good Morning!","hostname":"4c3a0fea5b09"}
> {"message":"Good Morning!","hostname":"e721c76f3293"}
> ```

Two hostnames, no `database` – that is the Python backend. Open port 5000 in the **Ports** tab and add an item to the shopping list.

## 6. The rolling update

Everything happens in the **first terminal**; watch the second one after each step.

**Step 1 – start one Spring instance:**

```bash
docker compose -f compose-rolling.yaml scale backend-spring=1
```

> **Output**
> ```text
>  Container shopping-backend-spring-1 Creating
>  Container shopping-backend-spring-1 Created
>  Container shopping-backend-spring-1 Starting
>  Container shopping-backend-spring-1 Started
> ```

The loop now shows lines like these:

> **Output**
> ```text
> {"message":"Good Morning!","hostname":"e721c76f3293"}
> Bad Gateway
> {"message":"Good Morning!","hostname":"4c3a0fea5b09"}
> {"message":"Good Morning!","hostname":"53608b84c493","database":"H2"}
> {"message":"Good Morning!","hostname":"e721c76f3293"}
> ```

Old and new answer side by side – the Spring instance is recognizable by `"database":"H2"`. Sending a small part of the traffic to a new version first is called a **canary** release. And maybe one or two `Bad Gateway` – keep them in mind, section 8 is about them. Look:

```bash
docker compose -f compose-rolling.yaml ps backend-python backend-spring
```

> **Output**
> ```text
> NAME                        IMAGE                     COMMAND                  SERVICE          CREATED         STATUS         PORTS
> shopping-backend-python-1   shopping-backend-python   "uvicorn main:app --…"   backend-python   9 seconds ago   Up 9 seconds   8000/tcp
> shopping-backend-python-2   shopping-backend-python   "uvicorn main:app --…"   backend-python   9 seconds ago   Up 8 seconds   8000/tcp
> shopping-backend-spring-1   shopping-backend-spring   "/__cacert_entrypoin…"   backend-spring   5 seconds ago   Up 5 seconds   8000/tcp
> ```

Three backends of two kinds behind one load balancer.

> **`scale` and not `up --scale`:** `docker compose scale` changes only the services you name. `up` brings *all* services in line with the file – the next `up` would set `backend-python` back to `replicas: 2` and `backend-spring` back to `0`.

**Step 2 – a second Spring instance:**

```bash
docker compose -f compose-rolling.yaml scale backend-spring=2
```

Four backends now, two of each kind.

**Step 3 – remove one Python instance:**

```bash
docker compose -f compose-rolling.yaml scale backend-python=1
```

> **Output**
> ```text
>  Container shopping-backend-python-1 Running
>  Container shopping-backend-python-2 Stopping
>  Container shopping-backend-python-2 Stopped
>  Container shopping-backend-python-2 Removing
>  Container shopping-backend-python-2 Removed
> ```

Compose stops the container and removes it; Traefik takes it out of the rotation. One Python hostname is left in the loop.

**Step 4 – remove the last Python instance:**

```bash
docker compose -f compose-rolling.yaml scale backend-python=0
```

The loop shows only `"database":"H2"` now. Look:

```bash
docker compose -f compose-rolling.yaml ps -a
```

> **Output**
> ```text
> NAME                        IMAGE                     COMMAND                  SERVICE          CREATED          STATUS          PORTS
> shopping-backend-spring-1   shopping-backend-spring   "/__cacert_entrypoin…"   backend-spring   9 seconds ago    Up 8 seconds    8000/tcp
> shopping-backend-spring-2   shopping-backend-spring   "/__cacert_entrypoin…"   backend-spring   3 seconds ago    Up 3 seconds    8000/tcp
> shopping-frontend-1         shopping-frontend         "gunicorn --bind 0.0…"   frontend         13 seconds ago   Up 12 seconds   0.0.0.0:5000->5000/tcp, [::]:5000->5000/tcp
> shopping-proxy-1            traefik:v3.6              "/entrypoint.sh --pr…"   proxy            13 seconds ago   Up 12 seconds   0.0.0.0:8000->80/tcp, [::]:8000->80/tcp, 0.0.0.0:8080->8080/tcp, [::]:8080->8080/tcp
> ```

Even with `-a`: no Python container left – scaling down removes them. The backend is now Java, the frontend and the proxy kept running all the time. Click **Check backend** in the browser: a Spring hostname.

And the item you added in section 5? Gone – it lived in the memory of a Python instance. Add one now: as in tutorial 07, it ends up in the H2 database of *one* of the two Spring instances. With a shared database ([`compose-spring.yaml`](../code/compose-spring.yaml)), all Spring instances would see the same list – but the Python backend has no database, so during the switch the data could not be shared anyway.

## 7. Roll back

The new version has a problem? Rolling back is the same in the other direction. First the old instances:

```bash
docker compose -f compose-rolling.yaml scale backend-python=2
```

The loop shows both kinds again. Then remove the new ones:

```bash
docker compose -f compose-rolling.yaml scale backend-spring=0
```

Back where you started – the Python backend, two instances, and no moment without a backend.

## 8. Readiness

Look back at step 1: `Bad Gateway`, right after the Spring instance started. Why?

- Traefik adds a container to the rotation **as soon as it runs**.
- But a running container is not a running application: Spring Boot needs about two seconds until it accepts requests. In that time, every request Traefik sends there fails.

The Python backend starts so fast that you hardly notice. What is missing is a way for the container to say **"I am ready"**. Docker has one: a **health check**, a command that Docker runs inside the container again and again. While it has not succeeded, the container is `starting`; after that, `healthy`. And Traefik ignores containers that have a health check but are not `healthy`.

Open the Compose file:

```bash
code compose-rolling.yaml
```

Add a `healthcheck` to **both** backend services, below `labels:` (same indentation), and save:

```yaml
  backend-python:
    build: ./backend-fastapi
    deploy:
      replicas: 2
    labels: *backend-labels
    healthcheck:
      test: ["CMD", "bash", "-c", "echo > /dev/tcp/localhost/8000"]
      interval: 1s
  backend-spring:
    build: ./backend-spring
    deploy:
      replicas: 0
    labels: *backend-labels
    healthcheck:
      test: ["CMD", "bash", "-c", "echo > /dev/tcp/localhost/8000"]
      interval: 1s
```

The images contain no `curl` – but `bash`, and bash can open a TCP connection through the special path `/dev/tcp/<host>/<port>`. The command succeeds as soon as the application listens on port 8000. Docker runs it every second.

Apply the change:

```bash
docker compose -f compose-rolling.yaml up -d
```

Compose recreates the two Python containers, because their configuration changed. The loop shows `Bad Gateway` and then `404 page not found` for a moment: the new containers are `starting`, and Traefik has no backend it accepts – the same as at the end of tutorial 07. Look:

```bash
docker compose -f compose-rolling.yaml ps backend-python
```

> **Output**
> ```text
> NAME                        IMAGE                     COMMAND                  SERVICE          CREATED         STATUS                   PORTS
> shopping-backend-python-1   shopping-backend-python   "uvicorn main:app --…"   backend-python   6 seconds ago   Up 6 seconds (healthy)   8000/tcp
> shopping-backend-python-2   shopping-backend-python   "uvicorn main:app --…"   backend-python   6 seconds ago   Up 6 seconds (healthy)   8000/tcp
> ```

`(healthy)` – new in the STATUS column. Now the rolling update once more:

```bash
docker compose -f compose-rolling.yaml scale backend-spring=1
```

Look right away:

```bash
docker compose -f compose-rolling.yaml ps backend-spring
```

> **Output**
> ```text
> NAME                        IMAGE                     COMMAND                  SERVICE          CREATED        STATUS                           PORTS
> shopping-backend-spring-1   shopping-backend-spring   "/__cacert_entrypoin…"   backend-spring   1 second ago   Up 1 second (health: starting)   8000/tcp
> ```

`health: starting` – Traefik leaves it alone. Watch the loop: no `Bad Gateway`. The first `"database":"H2"` appears only once the instance is `healthy`. Look again:

```bash
docker compose -f compose-rolling.yaml ps backend-spring
```

Continue as before:

```bash
docker compose -f compose-rolling.yaml scale backend-spring=2
```

```bash
docker compose -f compose-rolling.yaml scale backend-python=1
```

```bash
docker compose -f compose-rolling.yaml scale backend-python=0
```

The start of new instances is clean now. When an instance stops, a single error is still possible: the stopping process no longer accepts requests a moment before Traefik learns that the container is gone. Closing that gap needs one more step – an instance that is taken out of the rotation *before* it stops.

## 9. Compared with Kubernetes

What you did by hand is what a Kubernetes **Deployment** does when it gets a new image version:

| Here | Kubernetes |
|---|---|
| two Compose services, one per version | one Deployment; a new image version starts the rollout |
| `scale` commands, the order chosen by you | automatic, controlled by `maxSurge` and `maxUnavailable` |
| Docker health check; Traefik ignores containers that are not `healthy` | a *readiness probe*; a Service only sends requests to pods that are ready |
| a stopping instance may still get a request | `terminationGracePeriodSeconds` and a `preStop` hook give the instance time to leave the rotation |
| rolling back = scaling in the other direction | `kubectl rollout undo` |

Docker's own answer is Docker Swarm, with `update_config` in the Compose file – not part of this lecture.

Stop the loop in the second terminal with **Ctrl+C**.

## 10. Clean up

```bash
docker compose -f compose-rolling.yaml down
```

```bash
docker compose -f compose-rolling.yaml ps -a
```

Empty. Undo your change to the Compose file, so the tutorial starts the same way next time:

```bash
git restore compose-rolling.yaml
```

```bash
cd ..
```

## 11. Overview

| Command | What it does |
|---|---|
| `docker build -t shopping-backend-spring backend-spring` | multi-stage build: Maven builds the jar, only the JRE and the jar end up in the image |
| `docker history shopping-backend-spring` | the layers of the image – nothing from the build stage |
| `docker compose -f compose-rolling.yaml up -d` | starts proxy, frontend and the Python backends |
| `docker compose -f compose-rolling.yaml scale backend-spring=1` | changes the number of instances of one service, leaves the others alone |
| `x-…: &name` / `*name` | a YAML anchor – write something once, use it several times |
| `healthcheck:` | a command Docker runs in the container; `starting` → `healthy` |
| `echo > /dev/tcp/localhost/8000` | bash: succeeds if something listens on port 8000 |

Next: [09 – State](09-state.md)
