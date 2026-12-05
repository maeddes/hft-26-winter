# Next Session: 2026-Dec-11

Prepared after 2026-Dec-04. The date is assumed (next Friday) – it was not announced in class. Start at the top.

## Plan

1. **Corrections** (~5 min) – top three from [LEARNINGS.md → 2026-Dec-04](LEARNINGS.md#2026-dec-04):
   - Why the demo ran Python: with `build:` only, Compose builds only if the image is missing – and `shopping-backend` already existed
   - A second POST of the same item returns `409`, it is not added up
   - Testing on H2 and running on PostgreSQL is what factor X warns against
2. **Before class: test `compose-spring.yaml` in a fresh codespace** – the Spring backend now has its own image name (`shopping-backend-spring`, `pull_policy: build`), so the demo from Dec-04 works without a prune. Worth showing: the same mix-up is gone. Run `tutorials/scripts/docker-check.sh` there, and once `--restart` – it is not tested in a real codespace yet.
3. **Tutorial 08 live** – rolling switch from Python to Spring behind the running proxy, `Bad Gateway` first, then the healthcheck. It picks up exactly the readiness question from Dec-04.
4. **PVL** – put the description for this semester into the repository (promised), look at the spreadsheet: who has no team or topic yet, which topics overlap, mark the first ones green.
5. **CAP for real** – the backend now has a database, so two replicas and a cut network become possible (idea in LEARNINGS, Nov-20).
6. If there is time: **REST** – slides shared on Nov-20, still not covered. Look at the slide notes in LEARNINGS first.

Still open: [tutorial 09](tutorials/09-state.md) is a draft on `shopping-api` and should move to `code/` (compose-spring, volume, kill and restart).

## Promised in class

- [ ] PVL description for this semester into the repository (Dec-04)
- [ ] Copy the list of topic suggestions into the repository (Dec-04)
- [ ] Look into AI integration as a PVL topic (Dec-04)
- [ ] Look deeper into CAP, the fallacies and resilience later on; Kubernetes and OpenTelemetry later in the semester (Nov-20)
- [ ] Repeat the toolbox debugging quickly (Nov-13)
- [ ] Find out what broke the codespace on Nov-13
- [ ] Upload the videos right after the lecture
- [ ] Publish more samples in the repository (Spring Boot done; Quarkus, Hono, Go, Rust were shown)
- [ ] Fix the multi-platform image issue
- [ ] Kubernetes environment for students without a capable machine
- [ ] Find out how far the free Copilot tier gets alongside Codespaces
- [x] Repeat tutorial 07 – done live on Dec-04 (kill, scale up and down)
- [x] Database for the backend, scaled instances with shared state – `code/backend-spring/`, `compose-spring.yaml`
- [x] A new example with a backend in another language – Spring Boot
- [x] Examples from last year's PVL groups, suggestions for topics
- [x] Spreadsheet for PVL teams and topics – in Moodle, editable since Dec-04
- [x] Tutorials updated: frontend as a local process (04), Compose build vs. image (06), Traefik explained (07), rolling update (08), scripts
