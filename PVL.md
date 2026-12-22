# PVL Lab – Distributed Systems in Docker

PVL stands for *Prüfungsvorleistung*: it is the prerequisite for being admitted to the exam.

## Objective

Each team builds a small distributed system with **plain Docker containers**. The goal is to explore modern distributed systems patterns by building a system that works, can be observed and can handle failures.

## Requirements (mandatory for all teams)

### 1. Multi-service architecture

- The system consists of **at least 2 separate services**, each in its own container.
- The services talk to each other over the network (HTTP/REST, gRPC, messaging, …).

### 2. Dockerized deployment

- Every service has its own `Dockerfile`.
- The whole system starts with **one command**: a `compose.yaml` or a simple script.

### 3. A distributed systems idea at the core

Your system needs a point: something it demonstrates. The topic is free. Three directions are common, **none of them is mandatory**:

- **An open-source / CNCF technology**, used where it helps (examples: Prometheus, Grafana, OpenTelemetry, Jaeger, Keycloak, Kafka, NATS, Redis, Envoy, Traefik). It should improve the system (observability, messaging, security, load balancing, resilience), not sit next to it as a side experiment.
- **A distributed systems pattern**, implemented the way you see fit: for example retry with backoff, circuit breaker, saga, leader election, replication, caching, rate limiting, outbox.
- **AI technology**, built into the system in a meaningful way: for example an LLM behind a service, embeddings and a vector store, an AI agent calling your services.

Combine them if you like. What counts is that you can explain what the system demonstrates and show it.

### 4. Topic and team

- The shared spreadsheet (linked in Moodle) is where everybody signs up. It also holds a list of suggested topics, so you have something to orient yourself on.
- The list is not closed: you can add your own topic at any time, as long as it fits the requirements above.
- Pick a topic from the list or add your own, then enter your team next to it.

### 5. Documentation

Include a `README.md` that explains:

- The architecture and the services, with a small sketch (a photo of a hand drawing is fine)
- What the system demonstrates, and why you chose it
- How to build, run and test it, including the ports that must be open
- A demonstration of the key points: metrics, failure and recovery, or whatever fits your topic

### 6. Code quality

- Reasonable coding standards. The code is structured, modular and maintainable.

## Practical hints

- **Images:** push your images to a registry and reference them with `image:` in the Compose file, next to `build:`. Then the system also runs on a machine that cannot build it.
- **No `latest`:** pin base images and tools to a version.
- **Check from scratch:** clone the repository into a fresh Codespace and run the one command. If that fails, it fails for us as well.
- **Public repositories:** do not put matriculation numbers or other personal data into the repository. Names or GitHub handles are enough.
- **Docker trouble:** see [tutorials/docker-troubleshooting.md](tutorials/docker-troubleshooting.md).

## Deliverables

A GitHub repository with:

- All service code and the `Dockerfile`s
- `compose.yaml` or start scripts
- `README.md` as described above
- Optional: screenshots or recordings of dashboards, metrics or the failure demo

## Evaluation criteria

- The system is correct and complete: it starts with one command and does what the README says
- The idea at the core is clear and shown in a demo
- The documentation is clear

## Teams and topics

- **Team size:** up to 3–4 students.
- **Team formation:**
  - Add yourself to a team only after *all members agree*.
  - Adding your name in the spreadsheet alone does **not** make you part of the team.
  - Highlight your team in the spreadsheet (color or border).
- **Topics:**
  - Several teams may choose the same topic.
  - Maximum **3 teams per topic**.
- **Conflicts or uncertainties:** contact the instructor directly.

## Reference implementation

The examples in [code/](code/) show the style: services with a `Dockerfile` each, a Compose file for the whole system, a load balancer in front, a backend with a database.

### A student example (2026-Dec-18)

One team demonstrated its PVL live (recording `2026-12-18_0-pvl-demo-ai-flashcards` in the shared folder, from the Zoom part of the day). It was marked as passed. Use it as a reference for scope and for the README:

- **What it was:** a web app that creates flashcards from a lecture with a local LLM (Ollama), Python for frontend and backend, four services in one Compose file (frontend, backend, Ollama with a health check, Jaeger), OpenTelemetry for tracing.
- **What made it work as a PVL:** the scope fits a team of four, one new aspect on top of the basics (AI and observability – both are fine, neither is mandatory), and Jaeger showed a real finding: one call into the model took about 40 s, most of the total time.
- **README:** a short architecture section on the first page – components, what each does, open ports, how to run, configure and access it. "Pretty minimal but it does exactly what it should."
- **One hint it got:** both services use `build:` only, so everyone has to build locally. Better: build the images, push them to a registry and add `image:` next to `build:` – a `latest` tag in a Dockerfile can make the build differ a year from now, a pushed image never changes.
- Also noted: the instruction text in the app was German, the flashcards English; English for everything is preferred so that the whole class can use it.

