# Next Session: 2026-Dec-18

Prepared after 2026-Dec-11. The date is assumed (next Friday); "next week" was said in class. Start at the top.

## Plan

1. **Corrections** (~5 min) – top three from [LEARNINGS.md → 2026-Dec-11](LEARNINGS.md#2026-dec-11):
   - A database does not save us from CAP – the trade-off moves to the connection between backend and database
   - Jaeger shows traces only; the exception on a failed span is a span event, not a log
   - The collector stores nothing – it receives, processes and exports; the backend stores

   The ones from Dec-04 were not presented – take one along: the Postgres profile is set in the Compose file, not in the Dockerfile; a second POST gives `409`; testing on H2 and running on PostgreSQL is what factor X warns against.
2. **Before class: test [tutorial 11](tutorials/11-metrics.md) in a fresh codespace** – Collector, Prometheus and Grafana, seven containers on 2 cores / 8 GB. It ran on the Mac, not in a codespace yet; section 7 (stop the database) was never run. Also `tutorials/scripts/docker-check.sh --restart`, still untested in a real codespace.
3. **Metrics live**, if there is time – said in class: "we'll see if we have time next week". Tutorial 11 is the walkthrough; the Grafana dashboard comes from the repository.
4. **Kubernetes fundamentals** – announced for the next session, wrap-up in January. **No material in the repository yet**: decide the outline (Pod, Deployment, Service – what Compose and Traefik did by hand) and where the students get a cluster (see "Kubernetes environment" below).
5. **PVL** – [PVL.md](PVL.md) is in the repository. Look at the spreadsheet: who has no team or topic yet, which topics overlap, mark the first ones green (not done on Dec-11).
6. **CAP for real** – the backend has a database, so two replicas and a cut network are possible (idea in LEARNINGS, Nov-20).

Still open: [tutorial 08](tutorials/08-rolling-update.md) was not shown live (rolling switch, `Bad Gateway`, healthcheck); [tutorial 09](tutorials/09-state.md) is a draft on `shopping-api` and should move to `code/`; logs as the third stage of observability (Loki, tutorial 12) are not built; tutorials 10 and 11 have no scripts (`10-*.sh`, `10-cleanup.sh`) yet.

## Promised in class

- [ ] Metrics with Collector, Prometheus and Grafana – maybe next week (Dec-11)
- [ ] Kubernetes: fundamentals in the next session, wrap-up in January (Dec-11)
- [ ] A load balancer in the OTel Compose file – "in a later version" (Dec-11)
- [ ] A pre-built image for the frontend instead of only `build:` (Dec-11)
- [ ] Look into AI integration as a PVL topic (Dec-04) – listed as an option in PVL.md, nothing shown yet
- [ ] Look deeper into CAP, the fallacies and resilience later on; Kubernetes and OpenTelemetry later in the semester (Nov-20) – OpenTelemetry started on Dec-11
- [ ] Repeat the toolbox debugging quickly (Nov-13)
- [ ] Find out what broke the codespace on Nov-13
- [ ] Upload the videos right after the lecture
- [ ] Publish more samples in the repository (Spring Boot done; Quarkus, Hono, Go, Rust were shown)
- [ ] Fix the multi-platform image issue
- [ ] Kubernetes environment for students without a capable machine
- [ ] Find out how far the free Copilot tier gets alongside Codespaces
- [x] PVL description for this semester into the repository – [PVL.md](PVL.md)
- [x] List of topic suggestions – stays in the spreadsheet only, not in the repository
- [x] Observability and OpenTelemetry – [tutorial 10](tutorials/10-observability.md), shown live on Dec-11
- [x] Repeat tutorial 07 – done live on Dec-04 (kill, scale up and down)
- [x] Database for the backend, scaled instances with shared state – `code/backend-spring/`, `compose-spring.yaml`
- [x] A new example with a backend in another language – Spring Boot
- [x] Examples from last year's PVL groups, suggestions for topics
- [x] Spreadsheet for PVL teams and topics – in Moodle, editable since Dec-04
- [x] Tutorials updated: frontend as a local process (04), Compose build vs. image (06), Traefik explained (07), rolling update (08), scripts
