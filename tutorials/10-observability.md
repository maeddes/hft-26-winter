# Observability with OpenTelemetry and Jaeger – Step by Step

> **Draft.** The flow and every command were run once on a Mac (Java 25, Docker 29, ports changed where needed). Outputs marked *(example)* are shortened from that run; the break-something part in section 7 is not run yet. Not yet tested in a Codespace.

## 1. About

A distributed system fails somewhere between its parts, and you cannot attach a debugger to "between". **Observability** is how you see from the outside what happens inside: **traces** (the path of one request through all services), **metrics** (numbers over time) and **logs** (events). **OpenTelemetry** (OTel) is the CNCF standard for producing and shipping all three; **Jaeger** stores and shows traces.

You instrument without touching the code of the shopping list:

1. The Spring Boot backend runs as a plain process, with the **OTel Java agent** – first with output on the console
2. Jaeger receives the data instead, and you look at a trace
3. The agent moves into the Docker image
4. The Python frontend gets the same treatment – and a request shows up as **one trace across both services**
5. Everything goes into one Compose file

Every code block contains **exactly one command**. IDs in the outputs are examples; yours will differ.

### 1.1 Prerequisites

- [04 – Network](04-network.md) and [06 – Compose](06-compose.md) – networks, names, `compose.yaml`
- Java 25 and Maven (both are in the Codespace), Docker
- Terminals: the backend blocks one, so open a second one for `curl`

> **On a Mac:** port 5000 is often taken by the AirPlay Receiver – change `"5000:5000"` to `"5001:5000"` in `compose-otel.yaml` and use port 5001.

## 2. The backend as a plain process

Change into the `code` folder:

```bash
cd code
```

Build the jar of the Spring Boot backend:

```bash
mvn -q -f backend-spring/pom.xml -DskipTests package
```

The jar is the same one the Docker image contains:

```bash
ls backend-spring/target/app.jar
```

> **Output**
> ```text
> backend-spring/target/app.jar
> ```

Start it, **outside** of any container. Without a profile it uses H2 in memory – no database needed:

```bash
java -jar backend-spring/target/app.jar
```

In the second terminal:

```bash
curl -s localhost:8000/shopping-list
```

> **Output**
> ```text
> []
> ```

Stop the backend with `Ctrl+C`. Nothing has been instrumented so far: the backend logs, and that is all you can see.

## 3. The agent, with output on the console

The OTel Java agent is **one jar**. Download it, with a pinned version:

```bash
curl -sL -o /tmp/opentelemetry-javaagent.jar https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v2.34.0/opentelemetry-javaagent.jar
```

```bash
ls -lh /tmp/opentelemetry-javaagent.jar
```

> **Output** *(example)*
> ```text
> -rw-r--r--  1 codespace codespace 25M Dec 10 16:59 /tmp/opentelemetry-javaagent.jar
> ```

> The jar goes to `/tmp`, outside of the repository – it is a tool, not source code.

Configuration of the agent is **environment variables**, nothing else (factor III again). Three of them say where traces, metrics and logs go – here: the console. The service name is how the backend will appear later:

```bash
export OTEL_SERVICE_NAME=backend OTEL_TRACES_EXPORTER=console OTEL_METRICS_EXPORTER=console OTEL_LOGS_EXPORTER=console
```

The only change to the start command is `-javaagent:`:

```bash
java -javaagent:/tmp/opentelemetry-javaagent.jar -jar backend-spring/target/app.jar
```

> **Output** *(example, first lines)*
> ```text
> [otel.javaagent 2026-12-10 16:59:52:488 +0100] [main] INFO io.opentelemetry.javaagent.tooling.VersionLogger - opentelemetry-javaagent - version: 2.34.0
> ```

The agent announces itself before Spring starts: it attaches to the JVM and rewrites classes while they load. That is why no code has to change.

Already during startup you see spans, because Hibernate creates the table: `'CREATE TABLE shopping.shopping_item' … CLIENT`. Now send two requests, in the second terminal:

```bash
curl -s -X POST localhost:8000/shopping-list -H 'content-type: application/json' -d '{"name":"kiwi","amount":3}'
```

> **Output**
> ```text
> {"amount":3,"name":"kiwi"}
> ```

```bash
curl -s localhost:8000/shopping-list
```

In the first terminal you see **spans**: a `SERVER` span `GET /shopping-list` and, inside it, the repository call and the SQL statement as `CLIENT` span. After at most a minute you also see `Received a collection of 19 metrics for export.` – JVM, memory, HTTP durations. Logs show up as lines with a trace id and span id.

Look at one span line. Two things matter: the **trace id** (32 hex characters) is the same for all spans of one request, and every span knows its **parent**. A trace is that tree.

Everything on the console is hard to read. That is the point of the next section.

Stop the backend with `Ctrl+C`.

## 4. Jaeger

Start Jaeger. One container receives OTLP (the OTel protocol) on ports 4317 (gRPC) and 4318 (HTTP) and shows the UI on 16686:

```bash
docker run -d --name jaeger -p 16686:16686 -p 4317:4317 -p 4318:4318 jaegertracing/jaeger:2.23.0
```

> Jaeger v2 is itself built on the OpenTelemetry Collector. In older material you find `jaegertracing/all-in-one` – that is Jaeger v1.

```bash
docker ps
```

Open port 16686 (Codespace: the *Ports* tab, or the pop-up). The service list is still empty.

Back in the first terminal, say where the data goes: to the OTLP port of Jaeger, on the same machine. The protocol you do not have to name – the agent's default is OTLP over HTTP, which is port 4318:

```bash
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318
```

(`localhost:4318` is also the default, so this line only makes it visible.) Unset the three exporters from before, so the defaults (`otlp`) apply:

```bash
unset OTEL_TRACES_EXPORTER OTEL_METRICS_EXPORTER OTEL_LOGS_EXPORTER
```

```bash
java -javaagent:/tmp/opentelemetry-javaagent.jar -jar backend-spring/target/app.jar
```

Send a request:

```bash
curl -s localhost:8000/shopping-list
```

> **Output** *(example)*
> ```text
> []
> ```

The backend log has a warning, over and over:

> **Output** *(example, shortened)*
> ```text
> WARN io.opentelemetry.exporter.otlp.internal.HttpExporter - Failed to export 2 logs. Server responded with HTTP status code 404.
> ```

**This is a deliberate mistake.** The agent sends all *three* signals to the same endpoint, but Jaeger stores **traces only** – for logs and metrics it answers `404`. Tell the agent to export only what Jaeger takes. Stop the backend with `Ctrl+C`, then:

```bash
export OTEL_METRICS_EXPORTER=none OTEL_LOGS_EXPORTER=none
```

```bash
java -javaagent:/tmp/opentelemetry-javaagent.jar -jar backend-spring/target/app.jar
```

No more warnings. Two requests, in the second terminal:

```bash
curl -s -X POST localhost:8000/shopping-list -H 'content-type: application/json' -d '{"name":"apple","amount":2}'
```

```bash
curl -s localhost:8000/shopping-list
```

Reload Jaeger: the service `backend` is there. Choose it, *Find Traces*, open the `POST /shopping-list` trace. You see the SQL statements as child spans, with their durations – the same tree you saw on the console, now as a timeline.

You can check the same through the API:

```bash
curl -s localhost:16686/api/v3/services
```

> **Output**
> ```text
> {"services":["backend"]}
> ```

Stop the backend with `Ctrl+C`.

## 5. The agent in the Docker image

A `java -javaagent:…` command on a laptop does not scale – the agent belongs **into the image**. Compare the two Dockerfiles:

```bash
diff backend-spring/Dockerfile backend-spring/Dockerfile.otel
```

> **Output**
> ```text
> 12a13,15
> > # OpenTelemetry Java agent, pinned version. JAVA_TOOL_OPTIONS makes every JVM in this image load it.
> > ADD https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v2.34.0/opentelemetry-javaagent.jar /app/opentelemetry-javaagent.jar
> > ENV JAVA_TOOL_OPTIONS="-javaagent:/app/opentelemetry-javaagent.jar"
> ```

Two instructions: `ADD` fetches the jar from a URL at build time, `ENV JAVA_TOOL_OPTIONS` is read by every JVM at start – so the `CMD` stays as it was.

Build the image:

```bash
docker build -f backend-spring/Dockerfile.otel -t backend-otel backend-spring
```

Now the default no longer fits: inside the container `localhost` is the container itself, and Jaeger is a different container. Both need a network, where they find each other by **name**. Create it:

```bash
docker network create otel
```

The running Jaeger container joins it without a restart:

```bash
docker network connect otel jaeger
```

Run the backend in that network. The agent configuration comes in with `-e`; the only setting that has to change is the endpoint:

```bash
docker run -d --name backend --network otel -p 8000:8000 -e OTEL_SERVICE_NAME=backend -e OTEL_EXPORTER_OTLP_ENDPOINT=http://jaeger:4318 -e OTEL_METRICS_EXPORTER=none -e OTEL_LOGS_EXPORTER=none backend-otel
```

```bash
docker logs backend
```

> **Output** *(example, first lines)*
> ```text
> Picked up JAVA_TOOL_OPTIONS: -javaagent:/app/opentelemetry-javaagent.jar
> OpenJDK 64-Bit Server VM warning: Sharing is only supported for boot loader classes because bootstrap classpath has been appended
> [otel.javaagent 2026-12-10 16:02:12:686 +0000] [main] INFO io.opentelemetry.javaagent.tooling.VersionLogger - opentelemetry-javaagent - version: 2.34.0
> ```

The first line is the proof that the JVM took the agent from the environment. The warning is harmless.

```bash
curl -s localhost:8000/shopping-list
```

Reload Jaeger: new trace, same service name, now from the container.

Typical mistake: leave out the endpoint. The agent then sends to `localhost:4318` inside the container – no traces arrive. Try it if you like (remove the container first), then correct it.

Clean up what you started in this section:

```bash
docker rm -f backend jaeger
```

```bash
docker network rm otel
```

## 6. The Python frontend

The frontend needs **no code change** either. Compare the Dockerfiles:

```bash
diff frontend-flask/Dockerfile frontend-flask/Dockerfile.otel
```

> **Output**
> ```text
> 5a6,8
> > # OpenTelemetry: the distro, the OTLP exporter, and the instrumentation for every library found in the environment (Flask, requests, ...)
> > RUN pip install --no-cache-dir opentelemetry-distro opentelemetry-exporter-otlp \
> >     && opentelemetry-bootstrap -a install
> 9c12,13
> < CMD ["gunicorn", "--bind", "0.0.0.0:5000", "app:app"]
> ---
> > # opentelemetry-instrument wraps the start command: same app, plus tracing
> > CMD ["opentelemetry-instrument", "gunicorn", "--bind", "0.0.0.0:5000", "app:app"]
> ```

Three things are new:

- `opentelemetry-distro` and `opentelemetry-exporter-otlp`: the SDK and the OTLP exporter
- `opentelemetry-bootstrap -a install`: looks at the installed packages and installs the matching instrumentation (Flask, requests, Jinja2, …)
- `opentelemetry-instrument` before `gunicorn`: starts the app with the instrumentation – the Python counterpart to `-javaagent:`

The same environment variables configure it – the names are the same for every language. That is the point of the standard.

The frontend calls the backend with `requests`. The instrumentation adds the header `traceparent` to that call, and the backend agent reads it: **the trace continues across the network**. This is context propagation.

## 7. Everything in one Compose file

```bash
cat compose-otel.yaml
```

Read the file. Compared to `compose.yaml` from tutorial 06:

- `jaeger` is a new service with the UI port
- `db` is the PostgreSQL from `compose-spring.yaml`, and the backend runs with `SPRING_PROFILES_ACTIVE: postgres` – so the SQL spans in Jaeger now come from PostgreSQL, not from H2 in memory (look at `db.system` in a span)
- `build:` has a `dockerfile:` – the new file next to the unchanged one
- the images have their own names (`shopping-backend-otel`, `shopping-frontend-otel`) and `pull_policy: build`, as in `compose-spring.yaml`
- the agent variables are in `environment:` of both services, with the **service name** as the only difference; Jaeger is reached by its service name, as always – port 4318 for the Java agent (OTLP over HTTP is its default), port 4317 for the Python SDK (OTLP over gRPC is its default)

Start everything:

```bash
docker compose -f compose-otel.yaml up -d --build
```

```bash
docker compose -f compose-otel.yaml ps
```

Call the frontend twice (Codespace: the *Ports* tab for port 5000, on a Mac port 5001 – or with `curl`):

```bash
curl -s -o /dev/null -w "%{http_code}\n" localhost:5000/
```

> **Output**
> ```text
> 200
> ```

Open Jaeger. Two services now: `frontend` and `backend`:

```bash
curl -s localhost:16686/api/v3/services
```

> **Output**
> ```text
> {"services":["frontend","backend"]}
> ```

In the UI choose `frontend`, open a trace: **one trace id, spans from both services** – `GET /` in the frontend, the `GET` call to the backend, `GET /shopping-list` in the backend, then the SQL. That is what the logs of two containers cannot show you.

Find the slowest span of the trace. That is where you would start looking – this is what traces are for.

### Try it: break something

Stop the backend:

```bash
docker compose -f compose-otel.yaml stop backend
```

```bash
curl -s -o /dev/null -w "%{http_code}\n" localhost:5000/
```

Look at the trace: the frontend span has an error, the backend span is missing. Start the backend again:

```bash
docker compose -f compose-otel.yaml start backend
```

*(Exact behaviour of the frontend without backend to be captured.)*

## 8. Clean up

```bash
docker compose -f compose-otel.yaml down
```

```bash
docker images shopping-backend-otel shopping-frontend-otel
```

Remove the two images:

```bash
docker rmi shopping-backend-otel shopping-frontend-otel backend-otel
```

## 9. Overview

| What | Where |
|---|---|
| `-javaagent:/tmp/opentelemetry-javaagent.jar` | Java: the agent attaches to the JVM at start; no code change |
| `opentelemetry-instrument <command>` | Python: the same idea, wraps the start command |
| `OTEL_SERVICE_NAME` | the name in the service list of Jaeger |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | where the data goes; default `localhost`. Java agent: HTTP, port 4318. Python SDK: gRPC, port 4317 |
| `OTEL_TRACES_EXPORTER`, `OTEL_METRICS_EXPORTER`, `OTEL_LOGS_EXPORTER` | `console`, `otlp` or `none`, per signal |
| `JAVA_TOOL_OPTIONS` | read by every JVM; loads the agent without changing `CMD` |
| `traceparent` header | carries the trace id from one service to the next |

Jaeger stores traces only. Metrics and logs need other backends (Prometheus, Loki) – usually behind an **OpenTelemetry Collector** that receives everything and routes it. That is a next step.
