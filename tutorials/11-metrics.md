# Metrics with the OpenTelemetry Collector, Prometheus and Grafana – Step by Step

> **Draft.** The Compose file, the configuration and the dashboard were run once on a Mac (all containers up, traces in Jaeger, metrics in Prometheus, dashboard in Grafana with data). The commands below are not yet run in this order, and not in a Codespace. Outputs marked *(example)* are from that run.

## 1. About

In [10 – Observability](10-observability.md) the applications sent **traces** straight to Jaeger – and Jaeger answered `404` for logs and metrics, so we switched those two off. Here the other signal comes in: **metrics** – numbers over time, such as requests per second or memory used.

The applications now send everything to an **OpenTelemetry Collector**. It is a separate service that receives OTLP and decides, per signal, where it goes:

```text
backend  ──┐                      ┌─ traces  ──▶ Jaeger
           ├─▶  Collector  ───────┤
frontend ──┘                      └─ metrics ──▶ Prometheus ──▶ Grafana
```

The applications do not know Jaeger or Prometheus any more. Replacing a backend means changing the Collector, not the applications.

Every code block contains **exactly one command**. IDs in the outputs are examples; yours will differ.

### 1.1 Prerequisites

- [10 – Observability](10-observability.md) – agents, Jaeger, `compose-otel.yaml`
- A GitHub Codespace on this repository

> **On a Mac:** port 5000 is often taken by the AirPlay Receiver – change `"5000:5000"` to `"5001:5000"` in `compose-otel-metrics.yaml` and use port 5001.

## 2. The files

Change into the `code` folder:

```bash
cd code
```

There are four new configuration files and the Compose file:

```bash
git ls-files observability compose-otel-metrics.yaml
```

> **Output**
> ```text
> compose-otel-metrics.yaml
> observability/collector-metrics.yaml
> observability/grafana/dashboards/shopping-services.json
> observability/grafana/provisioning/dashboards/dashboards.yaml
> observability/grafana/provisioning/datasources/datasources.yaml
> observability/prometheus.yml
> ```

Start with the heart, the configuration of the Collector:

```bash
cat observability/collector-metrics.yaml
```

Three parts, always the same in a Collector:

- `receivers`: where data comes in – OTLP on 4317 (gRPC) and 4318 (HTTP). That is why the Java agent (HTTP) and the Python SDK (gRPC) can both send here, each with its own default.
- `exporters`: where data goes out – `otlp/jaeger` to Jaeger, `prometheus` offers the metrics on port 8889.
- `service.pipelines`: which receiver is connected to which exporter, **per signal**. There is a `traces` pipeline and a `metrics` pipeline – and no `logs` pipeline yet.

Prometheus works the other way round from OTLP: it does not receive, it **fetches**. Look at its configuration:

```bash
cat observability/prometheus.yml
```

One job: every 5 seconds, fetch `collector:8889`. `honor_labels: true` keeps the label `job` set by the Collector – that is the service name (`backend`, `frontend`).

Now the Compose file:

```bash
cat compose-otel-metrics.yaml
```

Compared to `compose-otel.yaml`:

- three new services: `collector`, `prometheus`, `grafana` – the configuration comes in as **bind mounts** (`./observability/…`), read-only
- the applications send to `http://collector:4318` (Java) and `http://collector:4317` (Python), not to Jaeger any more
- `OTEL_METRIC_EXPORT_INTERVAL: "5000"`: the default is 60 s; shorter, so graphs fill quickly
- the backend still has `OTEL_LOGS_EXPORTER: none` – the Collector has no pipeline for logs. That is the next chapter
- Grafana has the login switched off. **For a local demo only.**

## 3. Start

```bash
docker compose -f compose-otel-metrics.yaml up -d --build
```

```bash
docker compose -f compose-otel-metrics.yaml ps
```

> **Output** *(example, shortened)*
> ```text
> NAME                  SERVICE      STATUS
> shopping-backend-1    backend      Up 45 seconds
> shopping-collector-1  collector    Up 48 seconds
> shopping-db-1         db           Up 48 seconds (healthy)
> shopping-frontend-1   frontend     Up 45 seconds
> shopping-grafana-1    grafana      Up 48 seconds
> shopping-jaeger-1     jaeger       Up 48 seconds
> shopping-prometheus-1 prometheus   Up 48 seconds
> ```

Generate some load – a request every second, in a second terminal (stop with `Ctrl+C`):

```bash
while true; do curl -s -o /dev/null localhost:5000/; sleep 1; done
```

## 4. Traces still work

The Collector forwards traces to Jaeger. Check, in the first terminal:

```bash
curl -s localhost:16686/api/v3/services
```

> **Output**
> ```text
> {"services":["backend","frontend"]}
> ```

Open Jaeger (port 16686): the same traces as in chapter 10, now with a station in between. The applications changed in one place only – the endpoint.

## 5. Metrics in Prometheus

Open Prometheus (port 9090). First, *Status → Target health*: the target `collector:8889` is `UP`. Prometheus fetches from it – you can look at what it sees:

```bash
curl -s localhost:8889/metrics
```

That fails: port 8889 is not published, only the other containers can reach the Collector. **Deliberate mistake** – and a reminder of how the network works. Look from inside the Compose network instead:

```bash
docker compose -f compose-otel-metrics.yaml exec prometheus sh -c "wget -qO- collector:8889/metrics | grep ^http_server | head -5"
```

Metrics in the Prometheus text format: one line per series, with labels. This is what Prometheus stores.

Back in the Prometheus UI, tab *Graph*. The names are the OTel names with underscores. The Java agent and the Python SDK do not use the same names for the same thing (two generations of the OTel conventions):

```text
http_server_request_duration_seconds_count
http_server_duration_milliseconds_count
```

Enter the first one and *Execute*. It is a **counter**: it only counts up. What you want is the rate:

```text
sum by (job) (rate(http_server_request_duration_seconds_count[1m]))
```

One line, `job="backend"`, roughly one request per second. The same for the frontend with the second name. Prometheus has graphs – and that is where it stops: one expression at a time, nothing saved, no overview.

## 6. Dashboard in Grafana

Open Grafana (port 3000) – no login. *Dashboards → Shopping – services*. Four panels, all filled:

- requests per second per service
- average request duration per service
- JVM heap of the backend
- database connections of the backend (`idle` and `used`)

The dashboard was not clicked together: it is a JSON file in the repository, loaded from `observability/grafana/dashboards/`, and the data sources (Prometheus and Jaeger) come from `provisioning/datasources/`. After `docker compose down` and `up` everything is back. Dashboards as code, like the Compose file.

Take the panel *Requests per second*, *Edit*, and look at the query: the same expression you typed into Prometheus.

Change the load: stop the loop in the second terminal, start it with `sleep 0.2`. The graph follows within seconds.

```bash
while true; do curl -s -o /dev/null localhost:5000/; sleep 0.2; done
```

Compare the two durations: the frontend is slower than the backend. Why? *(The frontend request contains the backend request – see the trace.)*

In Grafana, *Explore* with the data source **Jaeger** shows the traces next to the metrics – both signals in one tool. A graph tells you **that** something is slow, the trace tells you **where**.

## 7. Break something

Stop the database, with the loop still running:

```bash
docker compose -f compose-otel-metrics.yaml stop db
```

Watch the dashboard: requests per second and duration change, and the connection panel shows what the pool does. *(Exact behaviour to be captured.)*

```bash
docker compose -f compose-otel-metrics.yaml start db
```

## 8. Clean up

Stop the loop with `Ctrl+C`, then:

```bash
docker compose -f compose-otel-metrics.yaml down
```

Metrics are gone with the containers – Prometheus has no volume here. That is fine for a demo; in real life the storage of Prometheus is something you would have to think about (state again).

```bash
docker rmi shopping-backend-otel shopping-frontend-otel
```

## 9. Overview

| What | Where |
|---|---|
| Collector `receivers` / `exporters` / `service.pipelines` | what comes in, what goes out, which signal goes where |
| `OTEL_EXPORTER_OTLP_ENDPOINT=http://collector:4318` | the only change in the applications |
| `OTEL_METRIC_EXPORT_INTERVAL` | how often metrics are sent; default 60 s |
| Prometheus `scrape_configs` | **pull**: Prometheus fetches from the Collector every 5 s |
| `rate(…_count[1m])` | per-second rate of a counter |
| Grafana `provisioning/` | data sources and dashboards from files |

Next: logs (12), through the same Collector.
