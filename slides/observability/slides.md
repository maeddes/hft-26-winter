---
theme: default
title: Observability – seeing inside a distributed system
info: |
  Modern Distributed Systems, HFT Stuttgart, winter semester 2026/27.
  Session of 2026-Dec-11, written up afterwards from the live session. Draft.
class: text-left
mdc: true
transition: slide-left
---

# Observability

Seeing inside a distributed system – from "something is slow" to the root cause

<div class="pt-8 muted">
Modern Distributed Systems · HFT Stuttgart · winter semester 2026/27
</div>

<!--
Draft deck, written after the session of 2026-Dec-11, which was given without slides.
Orange boxes mark places for a screenshot or a sketch.
Speaker notes (like this one) hold what was said in class and where the deck corrects it.
-->

---

# Today

<v-clicks>

1. **Why** – how do you know that a system runs well? Where does observability come from?
2. **Concepts** – logs, metrics, traces, and how they work together
3. **OpenTelemetry** – the standard, and what it consists of
4. **Live** – our shopping list, instrumented step by step
5. **Outlook** – collector, metrics, Grafana; logs; Kubernetes

</v-clicks>

<Placeholder kind="Sketch" text="Overview of the four parts – or the finished Dec-11 sketch (sketches/2026-12-11_observability-agents-and-collector.excalidraw.png)" />

---
layout: section
---

# Part 1
## Why observability?

---

# How do you know your system runs well?

Think of a system you have built – and answer in the chat:

- Where do you start looking?
- What tells you that things are good or bad?

<v-click>

**Collected in class:** testing · logs · bugs · errors · a usability that does not match · wrong design or requirements · a service that takes far too long · resource consumption

</v-click>

<Placeholder kind="Screenshot" text="The chat answers from the session, or a Mentimeter word cloud" />

<!--
All of these came from the room. They fall into groups: what the user notices (response time, errors, mismatching usability),
what the system emits (logs, resource consumption) and what is wrong at the root (bugs, wrong design).
-->

---

# If the users find out first, it is too late

<div class="grid grid-cols-2 gap-8">
<div>

**Detected by the user**
- "The shop is slow." – and nothing else
- The damage is done: lost orders, lost trust
- The user does not know your architecture

</div>
<div>

**Detected by you**
- Testers and observers see it first
- Better: monitoring sees it before anyone notices
- Example: a **memory leak** – memory grows for hours while all users are still happy; then the process dies

</div>
</div>

<Placeholder kind="Sketch" text="End users and testers/observers looking at the same application (left part of the Dec-11 sketch)" />

---

# From detection to root cause

```mermaid {scale: 0.9}
flowchart LR
  A[Detection<br/>response time, error response,<br/>mismatching usability] --> B[Isolate<br/>which component?]
  B --> C[Diagnose<br/>logs, metrics, traces]
  C --> D[Root cause analysis<br/>bug, configuration,<br/>design, capacity]
```

<v-clicks>

- **Detection** is about symptoms – seen from outside
- **Isolate**: narrow it down to one component. Measure at several places
- **Diagnose** needs data the system *emits* – this is what observability is about
- The root cause may be a bug, but also a wrong design or wrong requirements

</v-clicks>

---

# Isolating in a distributed system

Slow shop. All containers are running, all logs look fine. Where do you start?

```mermaid {scale: 0.8}
flowchart LR
  U((User)) --> F[Frontend] --> P[Proxy] --> B[Backend] --> D[(Database)]
```

<v-clicks>

- `curl` the frontend: slow. `curl` the proxy: **also slow** → the frontend is probably not the problem
- `curl` the proxy: slow, `curl` the backend directly: **fast** → look in between
- Go on until you know the component. *Then* diagnose

</v-clicks>

<!--
This is the example from class: bad here, good there – the component between the two measurements is the suspect.
It works, but by hand. With many components it becomes the five-logs-and-clocks problem on the next slide.
-->

---

# Why distribution makes it harder

- **Many components, many logs** – each with its own format, location and clock
- **Clocks differ** – timestamps from different machines cannot simply be compared
- **Partial failure** – something is broken, but the rest still answers
- **A request has no home** – it travels through frontend, proxy, backend and database
- **Failures are not where the symptom is** – the frontend shows the error, the cause is two hops away

<v-click>

> The *fallacies of distributed computing*: the network is reliable, latency is zero, … – every one of them is a place where you will want to look.

</v-click>

<Placeholder kind="Sketch" text="One request travelling through four components, with one log file per component" />

---

# Monitoring vs. observability

| | Monitoring | Observability |
|---|---|---|
| Question | "Is it up? Is it within the limits I defined?" | "Why is it behaving like this?" |
| Works for | **known** failure modes | also **unknown** ones |
| Typical tool | dashboards, alerts, health checks | rich data you can query in new ways |
| You decide… | in advance, what to watch | afterwards, what to look at |

<v-click>

Observability is **not** a replacement for monitoring. Alerts tell you *that*, observability data helps you find *why*.

</v-click>

<!--
Term check: "monitoring" and "observability" are used loosely in the industry. Here: monitoring = watching what you decided to watch;
observability = a system that emits enough data that you can answer questions you did not think of beforehand.
-->

---

# Where the word comes from

<div class="grid grid-cols-2 gap-8">
<div>

**Control theory**

*Rudolf Kálmán, 1960:* a system is **observable** if its internal state can be inferred from its outputs.

Software borrowed the idea: *can you tell what happens inside from what comes out?*

</div>
<div>

**Distributed systems**

Tracing grew out of the need to follow one request across many services:

| Year | Event |
|---|---|
| 2010 | Google's **Dapper** paper: tracing one request across services |
| 2012 | **Zipkin** (Twitter), **Prometheus** (SoundCloud) |
| 2015–17 | **Jaeger** (Uber) |
| 2016 / 2018 | **OpenTracing** (CNCF) / **OpenCensus** (Google) |
| 2019 | both merge into **OpenTelemetry** |

</div>
</div>

<!--
Dates are approximate and should be checked before they go on an exam sheet (see the corrections list that came with this deck).
Take-away: one tool per signal, per vendor, per language was the problem. OpenTelemetry is the attempt at one standard.
-->

---
layout: section
---

# Part 2
## Logs, metrics, traces

---

# Three signals

| | **Logs** | **Metrics** | **Traces** |
|---|---|---|---|
| What | discrete **events**, with text and fields | **numbers** over time | the **path of one request** across components |
| Example | `ERROR could not connect to db` | requests per second, heap used | `GET /` → backend → SQL `SELECT` |
| Answers | *what happened here?* | *how much, how often, how fast?* | *where did the time or the error come from?* |
| Strength | detail | cheap, easy to alert on | connects components |
| Weakness | depends on what developers wrote; heavy to search | no detail about a single request | needs instrumentation everywhere; sampling |

<v-click>

In OpenTelemetry's words these are the **signals**. (You will also read "the three pillars" – a common name, but not everyone likes it: three separate silos is exactly what we want to avoid.)

</v-click>

<!--
Class: logs first, metrics (resource consumption falls under it), traces came later in the flow because they already break things down.
Baggage is sometimes called a fourth signal – it is not telemetry: it is key-value context that travels with the request (see the corrections list).
-->

---

# Logs

- The application writes events: what happened, when, how bad
- Quality = the quality of what the developers logged. If they were lazy, nobody can fix it afterwards
- **Structured** logs (JSON, key=value) can be searched and filtered; free text is hard
- Several components → several files → compare timestamps by hand

```text
2026-12-11T09:02:11.532Z INFO  [backend] Started ShoppingBackendApplication in 6.6 seconds
2026-12-11T09:03:40.101Z ERROR [frontend] Could not reach backend at http://backend:8000
```

<Placeholder kind="Screenshot" text="A log line with trace id and span id (the console output of the agent, tutorial 10, section 3)" />

---

# Metrics

- **Numbers** that are collected over time: cheap to store, easy to graph and alert on
- Types you will meet:
  - **counter** – only goes up (requests served)
  - **gauge** – goes up and down (memory used, connections in the pool)
  - **histogram** – distribution of values (request duration)
- Exported at an **interval** (OpenTelemetry default: 60 s), as aggregates – not one value per request
- Labels give you dimensions (service, route, status) – but every label combination is a new time series (**cardinality**)

<Placeholder kind="Screenshot" text="Grafana dashboard 'Shopping – services': requests per second, duration, JVM heap, DB connections (tutorial 11)" />

<!--
In class, metrics were described as "just read over time, like health checks". Not quite: counters and histograms change with each request and are exported as aggregates;
only gauges such as memory are sampled. A health check is a probe, something else. See the corrections list.
-->

---

# Traces

- A **trace** is one request on its way through the system – identified by a **trace id**
- It consists of **spans**: one unit of work each, with start, duration, a **parent**, attributes and a status
- Spans form a tree: `GET /` (frontend) → `GET` (call) → `GET /shopping-list` (backend) → `SELECT …` (database)
- A failed span carries the exception as a **span event**

```mermaid {scale: 0.6}
flowchart LR
  A["frontend: GET /"] --> B["frontend: GET (HTTP call)"] --> C["backend: GET /shopping-list"] --> D["findAll"] --> E["SELECT"]
```

<Placeholder kind="Screenshot" text="Jaeger: one trace with spans from frontend and backend (tutorial 10, section 7)" />

---

# Which signal for which question?

| Question | Start with |
|---|---|
| Is something wrong right now? How bad? | **metrics** (alert, dashboard) |
| Which component, which request? | **traces** |
| What exactly happened there? | **logs** (and the exception on the span) |
| Will it get worse? (memory, disk, queue length) | **metrics** over time |

<v-click>

**The four golden signals** (Google SRE book): **latency**, **traffic**, **errors**, **saturation**. If you can only watch four things per service, watch these.

</v-click>

<v-click>

Our shopping list: latency = request duration, traffic = requests per second, errors = status 5xx, saturation = heap and connection pool.

</v-click>

---

# The signals have to work together

<div class="grid grid-cols-2 gap-8">
<div>

- Three tools with three IDs = detective work again
- A **shared context** ties them together: the **trace id** in the span, in the log line, as label on the metric
- From a spike in a graph → to a slow trace → to the log lines of that very request

</div>
<div>

<Placeholder kind="Sketch" text="Metric spike → trace → log line, connected by the trace id" />

</div>
</div>

<!--
"It correlates traces, metrics and logs with a shared context" – the sentence from the OpenTelemetry front page, quoted in class.
-->

---
layout: section
---

# Part 3
## OpenTelemetry

---

# What OpenTelemetry is

- A **CNCF** project: an open, **vendor-neutral standard** for producing and shipping telemetry
- Formed in 2019 by merging **OpenTracing** and **OpenCensus** – the opposite of the usual CNCF landscape growth: two projects became one
- It covers all signals: traces, metrics, logs (the status differs per language – check the docs)

<v-click>

**What it is *not*:** a database, a dashboard, an alerting tool. You still need backends (Jaeger, Prometheus, Loki, Grafana, …). OpenTelemetry is how data gets *out of your application and to them*.

</v-click>

---

# The parts

| Part | What it does |
|---|---|
| **API** | what your code (or a library) calls to create spans, metrics, logs – without choosing an implementation |
| **SDK** | the implementation: sampling, batching, exporting |
| **Instrumentation** | libraries and **agents** that create the telemetry for Flask, requests, Spring, JDBC, … |
| **OTLP** | the wire protocol: gRPC (port 4317) or HTTP (port 4318) |
| **Collector** | a service that receives, processes and forwards telemetry |
| **Semantic conventions** | agreed names: `http.request.method`, `db.system`, `service.name` |

---

# The architecture of our setup

<Placeholder kind="Sketch" text="The Dec-11 sketch: agent in frontend, proxy, backend, database → collector → 'monitoring server' with storage and dashboards → testers and observers" />

<v-clicks>

- An **agent** (or SDK) sits in every component and collects
- A **collector** receives from all of them – independent of the backend
- A **backend** stores the data and shows it (here: Jaeger; later Prometheus and Grafana)
- Change the backend → change the collector's configuration, **not your applications**

</v-clicks>

<!--
In class the collector was drawn as "a small cache". It is not: it receives, processes and exports; storage is the backend's job.
It may buffer in memory or in a queue while a backend is unreachable.
-->

---

# Auto-instrumentation

**Goal:** telemetry without changing the source code.

| | Java | Python |
|---|---|---|
| How | `-javaagent:opentelemetry-javaagent.jar` | `opentelemetry-instrument <your command>` |
| Mechanism | the JVM lets an agent rewrite classes while they load | packages are installed; the start command is wrapped |
| Install | download **one jar** | `pip install opentelemetry-distro opentelemetry-exporter-otlp`, then `opentelemetry-bootstrap -a install` |
| Code changes | none | none |

<v-click>

Every language differs in how invasive this is – the OpenTelemetry docs describe each one. **Manual** instrumentation (your own spans and metrics) is the next step when auto-instrumentation is not enough.

</v-click>

---

# Context propagation

How does the backend know that its request belongs to the trace that started in the frontend?

<v-click>

The instrumentation of the frontend adds an HTTP header to the outgoing call – the **W3C Trace Context**:

```text
traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
             │  └── trace id (32 hex)             └── parent span id  └── flags
             └── version
```

The agent in the backend reads it and continues the same trace.

</v-click>

<v-click>

Nobody told Jaeger that frontend and backend belong together. That is **distributed tracing**. The same mechanism carries **baggage**: key-value pairs that travel with the request.

</v-click>

---

# Configuration is environment variables

Factor III again – the same variables for every language:

| Variable | Meaning |
|---|---|
| `OTEL_SERVICE_NAME` | the name in the service list (`backend`, `frontend`) |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | where to send; default `localhost` – port 4318 (HTTP) for the Java agent, 4317 (gRPC) for the Python SDK |
| `OTEL_TRACES_EXPORTER` / `OTEL_METRICS_EXPORTER` / `OTEL_LOGS_EXPORTER` | `otlp` (default), `console` or `none` – per signal |
| `OTEL_METRIC_EXPORT_INTERVAL` | milliseconds between metric exports (default 60 000) |
| `OTEL_RESOURCE_ATTRIBUTES` | more attributes of the service, e.g. `deployment.environment=dev` |

<v-click>

Defaults matter: **unset** means "send all three signals via OTLP to `localhost`". Jaeger takes traces only – so the rest gets a `404`.

</v-click>

---

# The Collector

```yaml
receivers:                 # what comes in
  otlp:
    protocols:
      grpc: { endpoint: 0.0.0.0:4317 }
      http: { endpoint: 0.0.0.0:4318 }

exporters:                 # where it goes
  otlp/jaeger:
    endpoint: jaeger:4317
    tls: { insecure: true }
  prometheus:
    endpoint: 0.0.0.0:8889

service:
  pipelines:               # which signal goes from where to where
    traces:  { receivers: [otlp], exporters: [otlp/jaeger] }
    metrics: { receivers: [otlp], exporters: [prometheus] }
```

`processors` (batching, filtering, removing attributes) sit between receivers and exporters. No `logs` pipeline here – yet.

<!--
This is code/observability/collector-metrics.yaml from tutorial 11.
Why a collector: one place to route signals to several backends, retries and batching outside the applications, filtering and redacting centrally, switching a backend without a redeploy of the apps.
Deployment patterns: next to the application (sidecar / agent on each node) or as a central gateway.
-->

---

# Backends: who stores and shows what

| Signal | Typical open-source backend | Note |
|---|---|---|
| Traces | **Jaeger**, Tempo, Zipkin | Jaeger 2 is built *on* the OpenTelemetry Collector |
| Metrics | **Prometheus** | pulls (scrapes) – it does not wait for pushes |
| Logs | **Loki**, OpenSearch | |
| Dashboards | **Grafana** | looks at all of the above |

<v-click>

Prometheus **pulls**, OTLP **pushes**: the collector offers the metrics on a port (`:8889`), Prometheus fetches them every few seconds. Prometheus can also receive OTLP directly in current versions – then the collector is not needed for metrics.

</v-click>

<v-click>

Jaeger stores **traces only**. The exception on a failed span is a *span event* inside the trace – not a log.

</v-click>

---

# Cost, sampling and what not to forget

- **Volume:** tracing every request is fine in a lab, expensive in production
  - **Head sampling:** decide at the start of the trace (e.g. 5 %)
  - **Tail sampling:** decide when the trace is complete – keep the slow and the failed ones (in the collector)
- **Cardinality:** a label with many values (user id, URL with ids) explodes the number of metric series
- **Sensitive data:** spans carry URLs, SQL statements, headers – **check what leaves your application** (our traces show the SQL)
- **Overhead:** small, but not zero – measure
- **Versions:** the conventions move. Java and Python currently export different names for the same HTTP metric (`http_server_request_duration_seconds` vs. `http_server_duration_milliseconds`)
- **Observe the observers:** the collector and the backends are distributed components, too

---
layout: section
---

# Part 4
## Live: the shopping list, instrumented

---

# Our system, in six steps

```mermaid {scale: 0.8}
flowchart LR
  S1["1 · Backend as a plain process<br/>agent → console"] --> S2["2 · Jaeger in a container<br/>agent → Jaeger"]
  S2 --> S3["3 · Agent in the Dockerfile"]
  S3 --> S4["4 · Python frontend"]
  S4 --> S5["5 · Everything in Compose"]
  S5 --> S6["6 · Break something"]
```

Tutorial: [10 – Observability](https://github.com/maeddes/hft-26-winter/blob/main/tutorials/10-observability.md) · code: `code/compose-otel.yaml`, `Dockerfile.otel`

<!--
Replace the GitHub URL if the repository lives elsewhere. Adjust to the real owner before sharing.
-->

---

# Step 1: the backend as a plain process

No container, no database (H2 in memory). Add the agent with **one flag** – the code stays untouched:

```bash
mvn -q -f backend-spring/pom.xml -DskipTests package
export OTEL_SERVICE_NAME=backend OTEL_TRACES_EXPORTER=console OTEL_METRICS_EXPORTER=console OTEL_LOGS_EXPORTER=console
java -javaagent:/tmp/opentelemetry-javaagent.jar -jar backend-spring/target/app.jar
```

<Placeholder kind="Screenshot" text="Console output: the agent's banner, a span for 'CREATE TABLE', the metrics export" />

- All three signals appear – and it is **unreadable**. This only proves the agent works

---

# Step 2: send it to Jaeger

```bash
docker run -d --name jaeger -p 16686:16686 -p 4317:4317 -p 4318:4318 jaegertracing/jaeger:2.23.0
export OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318
unset OTEL_TRACES_EXPORTER OTEL_METRICS_EXPORTER OTEL_LOGS_EXPORTER
```

- `16686` is the UI, `4317`/`4318` receive OTLP
- A local process reaches the container through the **published port** on `localhost` – no Docker network needed yet

<Placeholder kind="Screenshot" text="Jaeger UI: service 'backend', the trace of POST /shopping-list with about ten spans (REST call, Java, SQL)" />

---

# Gotcha: warnings in the log

```text
WARN … HttpExporter - Failed to export 2 logs. Server responded with HTTP status code 404
```

<v-clicks>

- With nothing set, the agent sends **logs and metrics** to the same endpoint
- Jaeger stores **traces only** → `404`
- Fix: say what should *not* be exported

```bash
export OTEL_METRICS_EXPORTER=none OTEL_LOGS_EXPORTER=none
```

- It shows how finely you can configure each signal – we will switch them on again, with the right backends

</v-clicks>

---

# Step 3: the agent in the Dockerfile

Only the **run** stage changes. The build stage is the same:

```dockerfile
FROM eclipse-temurin:25-jre
WORKDIR /app
ADD https://github.com/open-telemetry/opentelemetry-java-instrumentation/releases/download/v2.34.0/opentelemetry-javaagent.jar /app/opentelemetry-javaagent.jar
ENV JAVA_TOOL_OPTIONS="-javaagent:/app/opentelemetry-javaagent.jar"
COPY --from=build /src/target/app.jar app.jar
CMD ["java", "-jar", "app.jar"]
```

<v-clicks>

- `ADD` fetches the jar at build time – with a **pinned version**
- `JAVA_TOOL_OPTIONS` is read by every JVM: the `CMD` does not change
- In a container, `localhost` is the container itself → the endpoint becomes the **container name**: `http://jaeger:4318`, and both containers need a **network**

</v-clicks>

---

# Step 4: the Python frontend

```dockerfile
RUN pip install --no-cache-dir opentelemetry-distro opentelemetry-exporter-otlp \
    && opentelemetry-bootstrap -a install
...
CMD ["opentelemetry-instrument", "gunicorn", "--bind", "0.0.0.0:5000", "app:app"]
```

- No change to `app.py`
- `opentelemetry-bootstrap` looks at the installed packages and adds the matching instrumentation (Flask, requests, …)
- `opentelemetry-instrument` is the Python counterpart of `-javaagent:`
- Same environment variables, same names

---

# Step 5: everything in Compose

```yaml
services:
  jaeger:   { image: "jaegertracing/jaeger:2.23.0", ports: ["16686:16686"] }
  db:       { image: "postgres:18" }
  backend:
    build: { context: ./backend-spring, dockerfile: Dockerfile.otel }
    environment:
      OTEL_SERVICE_NAME: backend
      OTEL_EXPORTER_OTLP_ENDPOINT: http://jaeger:4318
      OTEL_METRICS_EXPORTER: none
      OTEL_LOGS_EXPORTER: none
  frontend:
    build: { context: ./frontend-flask, dockerfile: Dockerfile.otel }
    environment:
      OTEL_SERVICE_NAME: frontend
      OTEL_EXPORTER_OTLP_ENDPOINT: http://jaeger:4317
```

<Placeholder kind="Screenshot" text="Jaeger: ONE trace with spans of frontend and backend, different colours" />

- Port 4318 for the Java agent, 4317 for the Python SDK: each uses **its default protocol**
- The trace spans both services without any configuration for that

<!--
Compact version of code/compose-otel.yaml (depends_on, health checks, volumes left out on the slide).
-->

---

# Step 6: break something

<div class="grid grid-cols-2 gap-8">
<div>

**The backend is not ready yet**

The frontend started first; its call to the backend failed.

The trace shows the error span with the **exception attached**: connection refused.

*Readiness again* – a health check and `depends_on: condition: service_healthy` would prevent it (tutorial 08).

</div>
<div>

**`GET /crash`** on the backend

The code throws a runtime exception on purpose (needs the backend port published).

The trace shows the exception and the **stack trace**.

Tracing does not replace logging – it tells you **where** to turn logging up, instead of switching it on everywhere.

</div>
</div>

<Placeholder kind="Screenshot" text="Jaeger: error span with exclamation mark, exception event with the stack trace" />

---

# Outlook: the same system with a collector

```mermaid {scale: 0.8}
flowchart LR
  F[frontend] --> C[Collector]
  B[backend] --> C
  C -->|traces| J[Jaeger]
  C -->|metrics| P[Prometheus] --> G[Grafana]
```

- Tutorial [11 – Metrics](https://github.com/maeddes/hft-26-winter/blob/main/tutorials/11-metrics.md): the Collector routes per signal, Prometheus pulls, Grafana shows a dashboard that comes **from the repository**
- Next stage: **logs** (Loki), correlated with the traces by trace id – and switched on for the Python frontend, too
- Kubernetes: observability stays – the collector runs next to each node or application, the platform brings more metrics

---

# Take-aways

1. You find problems by **detection → isolate → diagnose → root cause** – and the earlier *you* detect, the better
2. **Logs, metrics, traces** answer different questions; their value is in **connecting** them
3. **OpenTelemetry** standardizes how data leaves your application – it is not the backend
4. **Auto-instrumentation** gets you traces without code changes; configuration is environment variables
5. A **collector** decouples applications from backends
6. **Distributed tracing** works through a header that carries the trace context from service to service

---

# Review questions

1. Name four things that tell you a system does not run well – without looking into the code.
2. Put in order and explain: root cause analysis, detection, diagnose, isolate.
3. A distributed shop is slow. The frontend and the proxy show the same delay. What does that tell you? And if the proxy is fast?
4. What are logs, metrics and traces? Which one would you look at first for a memory leak, which for a slow request?
5. What does OpenTelemetry standardize, and what does it not provide itself?
6. What do an agent, a collector and a backend do?
7. Why did the Java source code not change? What did change for the Python frontend?
8. Why is `localhost:4318` right for a local process and wrong in a container?
9. Why do you see warnings if the agent sends metrics and logs to Jaeger?
10. How does the backend know which trace a request belongs to?

---

# Homework and links

- Run tutorial [10 – Observability](https://github.com/maeddes/hft-26-winter/blob/main/tutorials/10-observability.md) in your own codespace
- Optional: tutorial [11 – Metrics](https://github.com/maeddes/hft-26-winter/blob/main/tutorials/11-metrics.md) (draft)
- Observability as a PVL topic: `code/compose-otel.yaml` is a starting point
- OpenTelemetry documentation: opentelemetry.io/docs · Jaeger: jaegertracing.io · Prometheus: prometheus.io · Grafana: grafana.com
- Free class: *Getting Started with OpenTelemetry* (Linux Foundation) – half a day to a day

<div class="pt-8 muted">Next session: Kubernetes fundamentals.</div>
