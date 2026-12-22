# Next Session: first Friday in January

Prepared after 2026-Dec-18. There is no session on Dec-25 or during the break; "see you in the new year" – Jan 1 is a holiday, so most likely Jan 8 (date to confirm). Start at the top.

## Plan

1. **Corrections** (~5 min) – top three from [LEARNINGS.md → 2026-Dec-18](LEARNINGS.md#2026-dec-18), they are exam-relevant:
   - Controllers, scheduler and kubelet do not call each other, they all watch the API server, and only the API server talks to etcd
   - A pod is never moved: it is deleted and the ReplicaSet creates a new one
   - By default every pod can reach every pod – Services give a stable name, they do not "allow" the traffic

   Dec-11 and Dec-04 corrections were never presented – take one along: a database does not save us from CAP.
2. **Compose → Kubernetes in one picture** (~10 min) – asked for in class ("I find it difficult to connect this with containers … could you draw it"). Draw it live, as a table: service → Deployment, Traefik → Service, `restart` → ReplicaSet and kubelet, `healthcheck` → readiness probe, `scale` → replicas. Ideas in LEARNINGS (Dec-18).
3. **Decide and test the environment before class** – promised: "I'm going to set up an environment … how you can try it yourself". Candidates: kind or minikube in the codespace (2 cores / 8 GB, next to nothing else running), k3d. For the node demo you need a multi-node kind cluster (`kind` with `extraNodes`). **Not built yet** – no tutorial 12/13 and no manifests in `code/`.
4. **`kubectl` and the shopping list on the cluster** – write Deployment and Service for frontend and backend (and later the database) in `code/k8s/`. The images must be in a registry (said in class: no `build:`): either `kind load docker-image` or published images on GHCR – the pre-built-image promise from Dec-11 belongs here.
5. **Replay the failures live** – kill a pod, stop a node, bring it back and see that nothing moves (class discussion of Dec-18). Demo the delay of a node failure (about 5 minutes by default, see LEARNINGS ideas).
6. **Rest of the deck** (slides 47–54, not shown): `kubectl`, deploying a Spring app with Postgres as YAML, the end-to-end request, trade-offs, resilience practices (probes, `PodDisruptionBudget`, `NetworkPolicy`). The deck is a colleague's; the PDF is in `share/2026-12-18/` once exported.
7. **PVL** – [PVL.md](PVL.md): look at the spreadsheet, who has no team or topic; mark the first ones green (still not done). The first team (AI flashcards with Ollama and Jaeger) was marked as passed on Dec-18; the other PVLs are looked at "over the Christmas break" – promised. Said in class: PVL questions come by e-mail, "I'm going to look into them".
8. **Wrap-up of the semester** in January – final session(s): exam format, review questions, a review of the Dec-04 and Dec-11 corrections.

Still open from before: **test [tutorial 11](tutorials/11-metrics.md) in a fresh codespace** (Collector, Prometheus, Grafana – seven containers; section 7 never run) and `tutorials/scripts/docker-check.sh --restart`; [tutorial 08](tutorials/08-rolling-update.md) was not shown live; [tutorial 09](tutorials/09-state.md) is a draft on `shopping-api` and should move to `code/`; logs (Loki, tutorial 12) not built; tutorials 10 and 11 have no scripts; the CAP-for-real idea (LEARNINGS, Nov-20).

## Kubernetes environment

Not decided. What the class needs: a cluster that runs in a codespace (or on a laptop) without a cloud account, starts in a minute, has at least two nodes for the failure demo, and can pull the shopping-list images. Check: RAM left after the cluster (the OpenTelemetry Compose file alone is seven containers), `kubectl` and `kind` in the devcontainer, how to reach a Service from the browser (port-forward vs. NodePort in kind).

## Promised in class

- [ ] Metrics with Collector, Prometheus and Grafana – maybe next week (Dec-11); not shown on Dec-18
- [x] Kubernetes fundamentals (Dec-11) – done on Dec-18: why, cluster, pod, deployment, service, desired state. `kubectl`, a live cluster and the wrap-up are still open
- [ ] Next session: `kubectl` and the API, set up an environment, show how to try it yourself, PVLs in parallel (Dec-18)
- [ ] More pictures and live exercises for Kubernetes – asked for by a student (Dec-18)
- [ ] Wrap-up of the semester in the new year; no session on Dec-25 (Dec-18)
- [ ] Answer the e-mails about the PVL; look over the other PVLs in the repositories during the break (Dec-18)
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
