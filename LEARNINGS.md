# Learnings

Corrections and ideas collected after each session: what was imprecise, outdated or worth going deeper. Newest on top.

- [x] addressed in class
- [ ] not yet addressed (or only published here)

## 2026-Dec-18

### Corrections

- [ ] **Controllers and the scheduler do not talk to each other, and only the API server talks to etcd:** "the controller manager talks to the scheduler and says, please schedule one additional container of that type" and "It looks into etcd and says, please let me see all the wish lists". This is the answer you asked for in the exam ("the complete answer I would expect"), so it has to be right. Every component talks to the **API server** only, and the API server is the only one that reads and writes etcd. The chain (slide 52): `kubectl apply` → API server stores the Deployment in etcd → the Deployment controller creates a ReplicaSet → the ReplicaSet controller sees "3 wanted, 2 exist" and creates a *Pod object* with no node yet → the **scheduler** watches for pods without a node and writes the node name into the pod → the **kubelet** of that node watches for pods assigned to it and starts the containers. Nobody sends a request to the next component – they all watch the API server (watch and reconcile).
- [ ] **A pod is never moved, a new one is created:** "They can move from node to node, but only together." A pod belongs to one node for its whole life. When a node dies or you evict a pod, the pod is *deleted* and the ReplicaSet creates a *new* pod (new name, new IP) that the scheduler places again. Later in the session this was said correctly ("you have to shut it down somewhere and start it up somewhere again"). What stays together is the containers inside one pod – they are always on the same node.
- [ ] **By default every pod can reach every pod:** "There is, by default, no direct pod-to-pod communication in a cluster. You can kind of bypass that". It is the other way round. Kubernetes gives every pod an IP in a flat cluster network (slide 29, the CNI plugin's job), and any pod can reach any other one, across nodes – until a `NetworkPolicy` restricts it (slide 54: default-deny). A Service is not there to *allow* the traffic but to give a stable name and a load-balanced address, because pod IPs change.
- [ ] **kube-proxy does not span the network:** "all of the cube proxies, they span a network. So they make it able that the containers of the individual worker nodes can talk to each other as if they were all running on the same system." The pod-to-pod network comes from the **CNI plugin** (Calico, Cilium, Flannel, …). kube-proxy programs iptables or IPVS rules on each node so that the virtual IP of a **Service** ends up at one of its pods – it is the load balancer part, not the network (slide 15).
- [ ] **Kubernetes does know the individual containers:** "Kubernetes doesn't know about the individual containers. It just knows pod up, pod down." The *scheduler* works with pods only, but the **kubelet** tracks every container: it restarts a crashed container in place (`restartPolicy`), runs liveness and readiness probes per container, and reports each container's state. A pod does not go away because one container crashed – that matters for the answer from the class ("if the pod goes down, everything is down"), which is only fully true when the node goes down. Also: the unit that is created, scheduled and deleted is the pod.
- [ ] **Docker was not the problem, the missing CRI was:** "Docker didn't want to comply with this standard, and it needed kind of an adapter or a shim layer" and, on the slide, "As of January 2021: not Docker". Kubernetes defines the **Container Runtime Interface (CRI)**. Docker Engine does not implement it, so Kubernetes maintained a shim (*dockershim*). In Kubernetes 1.20 (December 2020) the shim was deprecated, in 1.24 (spring 2022) it was removed. containerd – which Docker itself runs on – and CRI-O implement the CRI, so images and Dockerfiles work as before. "Default runtime since 2021" is the announcement, not the removal.
- [ ] **Omega did not replace Borg, and Borg is not written in C:** "This was replaced by Omega in 2013" and "Bork was written in C". Omega was a *research* successor with a shared-state scheduler (slide 8); its ideas flowed back into Borg and into Kubernetes, and Borg still runs Google's workloads. Borg is C++, Kubernetes is Go (slide 8: "written from scratch in Go"). Kubernetes was announced in June 2014, 1.0 and the CNCF followed in 2015 – "at a similar time" as Omega is loose.
- [ ] **Jaeger is not a component to block or rate-limit traffic:** "we use this Jaego component to block traffic or like to rate limit traffic" (part 1, 0:07). That is **Traefik** (middlewares such as rate limiting). Jaeger only stores and shows traces – see Dec-11.
- [ ] **A node does not "get welcomed" by the controller manager:** "the controller manager says, OK. Please welcome". A node joins when its kubelet registers with the API server (`kubeadm join` with a token, or the cloud provider does it). The *node controller* in the controller manager then watches it (heartbeats, `NotReady`). The point of the sentence stands: nodes are configured from outside, the cluster does not create or repair them.
- [ ] **LMCTFY is "Let Me Contain That For You":** "let me containerize this for you". Small, but the name is the joke. It was open-sourced in 2013 and abandoned; its ideas went into libcontainer and the OCI runtime `runc`.
- [ ] **Star Trek, not Star Wars:** "Even if you've never watched Star Wars, you probably have seen pictures of her" – Seven of Nine is from Star Trek (Voyager). Part 1, 0:31.

### Ideas to go deeper

- [ ] **How long does a node failure really take?** In class the pods of the lost node were replaced as if immediately. By default the node controller marks a node `NotReady` after about 40 s, and the pods are only evicted after the 5 minutes of the default toleration (`node.kubernetes.io/unreachable`, `tolerationSeconds: 300`). Worth a live demo (kind with several nodes, stop a node container, `kubectl get pods -w`) – and a reason for readiness probes and for fewer than five minutes of patience.
- [ ] **The "level out" workaround, properly:** scaling up and down was named as the way to rebalance after a node comes back. There are better tools: `kubectl rollout restart` (a rolling replacement that the scheduler spreads), `topologySpreadConstraints` and pod anti-affinity (spread at placement time), and the **descheduler** project (evicts pods to rebalance, on purpose). The principle stays: Kubernetes does not move healthy pods by itself.
- [ ] **Our Compose files as manifests:** a side-by-side map answers the question from the class ("I find it difficult to connect this with containers … could you draw it"): `compose.yaml` service → Deployment; `ports`/Traefik (tutorial 07) → Service; `restart: on-failure` → the ReplicaSet and the kubelet; `healthcheck` (tutorial 08) → readiness probe; `scale` → `replicas`; `environment` → ConfigMap and Secret; volume → PersistentVolumeClaim; the network → flat pod network plus Service DNS. Good as a sketch, and as the table at the start of the next session.
- [ ] **Native sidecars:** several containers in one pod were explained with the proxy example. Since Kubernetes 1.28 there are *native sidecars* (an init container with `restartPolicy: Always`) that start before and stop after the main container – a good fit for the OpenTelemetry collector next to an application, and a link to tutorial 10 and 11.
- [ ] **Ready-made probes and the rolling update:** the deck has the three probes (slide 54) and "never point liveness at the database". Tutorial 08 built the `healthcheck` by hand to make Traefik skip a container that is not ready; in Kubernetes the same job is a readiness probe plus the Deployment's rolling update strategy (`maxSurge`, `maxUnavailable`). A direct comparison would close the loop on what the first half of the semester did by hand.
- [ ] **Where do students get a cluster?** Matthias will show the setup next time ("I'm going to set up an environment"). Options to compare: kind or minikube inside the codespace (Docker is already there, 2 cores / 8 GB is tight next to other containers), k3d, a free managed tier. See NEXT-SESSION.
- [ ] **State in Kubernetes:** slide 53 says "much better at stateless than stateful" – the link to our CAP and database discussion: `StatefulSet`, operators, or a managed database outside the cluster. Not touched in class; fits tutorial 09.
- [ ] **etcd:** "the database". A word on why it is a quorum system (Raft, 3 or 5 members) fits the CAP thread of the semester: a control plane with a minority of etcd members cannot write.
- [ ] **Teams transcript (private):** the auto-generated transcript hears "Doco" for Docker, "Bork" for Borg, "at CD"/"ad CD" for etcd, "cube let" and "cube CTL", "pot" for pod, "cheque" for check, "Jego" for Jaeger. Speaker names are in the VTT, so transcripts stay in `private/`. Part 2 starts in the middle of a sentence – the first seconds of the recording are missing in the transcript.

## 2026-Dec-11

### Corrections

- [ ] **A database does not save us from the CAP theorem:** "to bind that database to say, okay, that saves us from the problems of the cap theorem. We will be consistent here and we can easily scale up and down." The trade-off moves, it does not go away: between the backends and the single database there can be a partition, too. Then the backend answers with errors (consistent, not available) – and the one database is a single point of failure. What the database gives us is stateless backends that scale and restart freely (see Dec-04), not an escape from CAP.
- [ ] **Jaeger shows traces only – no logs, no metrics:** "We don't see metrics there, to be honest. We see logs and traces." and "it's kind of a connection of tracing and logging". Jaeger stores traces, nothing else – that is what the `404` warnings were about, for the logs and the metrics the agent sent (tutorial 10, section 4). The exception details on the failed span are a *span event*, recorded by the instrumentation inside the trace, not a log line. For logs you need a log backend (Loki, OpenSearch).
- [ ] **The collector does not store anything:** "they're basically stored here, let's say, in an intermediate way … make it like a small cache" (sketch, between the agents and the monitoring server). A collector is a pipeline: receive, process, export. It may buffer in memory or in a queue while a backend is unreachable, but the storage is the backend's job – Jaeger, Prometheus, Loki.
- [ ] **Baggage is not something the agent collects:** "this agent is basically around to collect metrics, logs, traces, and this baggage". Baggage is key-value context that travels with the request from service to service, like the trace id in the `traceparent` header. It is propagated, not exported as telemetry.
- [ ] **Metrics are mostly not "read over time like health checks":** "metrics … they're just being read over time, like health checks, so to say". Counters and duration histograms change with every request, and the SDK exports an aggregate at an interval (60 s by default, 5 s in tutorial 11). Only gauges such as memory are sampled. A health check is something else: a probe that asks "are you ready?". Why the console still showed metrics without any request: the JVM metrics (memory, GC) are gauges.
- [ ] **The agent in Python is not "less intrusive because of the language" alone:** "in this case, it's not as non-intrusive as on the Java side, but that's kind of due to the nature of the programming language". True in the end, and the reason is the mechanism: the JVM lets a `-javaagent` rewrite classes while they load. Python has no such hook, so the packages have to be installed and the start command wrapped (`opentelemetry-instrument`). The code of the application still does not change.

### Ideas to go deeper

- [ ] **The second service "jaeger" in the list:** "one service … I don't know where that comes from. That was already bugging me yesterday." Most likely Jaeger 2 reports its own telemetry (the query API behind the UI) to itself. To be checked – then a good sentence for the tutorial: Jaeger is observable, too.
- [ ] **The first error trace is the readiness question again:** the frontend started before the backend was ready, and the trace showed the failed call with the exception ("the part is still starting up"). `compose-otel.yaml` has only `depends_on` without a health check for the backend. The healthcheck from [tutorial 08](tutorials/08-rolling-update.md), section 8, closes it – and the trace is the proof.
- [ ] **A load balancer in `compose-otel.yaml`:** left out in class ("we will try that in a later version"). With Traefik and two backends, the trace shows which instance served a request (`service.instance.id`) – the round robin from tutorial 07, visible.
- [ ] **A pre-built image for the frontend:** "it uses the Dockerfile hotel [Dockerfile.otel] or a pre-built image, which we haven't done yet" – `image:` next to `build:`, as in tutorial 06, section 6, and as the PVL checklist says.
- [ ] **Logs with the trace id:** the console output showed log lines with trace id and span id. In Loki and Grafana that is the link from a log line to its trace. Planned as the third stage after tutorial 11 (logs, switched on for the Python frontend, too).
- [ ] **Sampling:** in class every request was traced. In production that is too much: head sampling (decide at the start) and tail sampling (decide when the trace is complete, e.g. keep the slow and the failed ones, in the collector).
- [ ] **Python with several gunicorn workers:** the SDK needs care with forked workers (initialise after the fork). One worker, as in our Dockerfile, hides the problem.
- [ ] **Metrics have two generations of names:** the Java agent and the Python SDK export different names for the same HTTP metric (`http_server_request_duration_seconds` vs. `http_server_duration_milliseconds`). A nice example of why a standard still takes years to settle (see tutorial 11).
- [ ] **PVL on observability:** last year 8 of 28 teams chose it (Dec-04). `code/compose-otel.yaml` with the two `Dockerfile.otel` files is a ready starting point.
- [ ] **Transcript notes (private):** Whisper heard "hotel" for OTel (`Compose Hotel`, `backend hotel`, `network hotel`) and "Jäger", "Jego", "Diego" for Jaeger. Part 2 has two repetition loops (around 0:24 and 0:32) – nothing was lost in the recording itself.

## 2026-Dec-04

### Corrections

- [ ] **Why the demo ran Python instead of Spring:** "The build part will then always try to build the image in the first place." It doesn't. With `build:` and no `image:`, Compose builds only if the image is missing (`--build` forces a rebuild). The image is named `<project>-<service>`. In `compose-spring.yaml` that is `shopping-backend`, the same name as the FastAPI image from `compose.yaml` and `compose-lb.yaml`. Compose found an image with that name and started uvicorn – it was there from the `compose-lb.yaml` demo at the start of the session (0:20). Fixed in `code/` on Dec-05: `image: shopping-backend-spring` and `pull_policy: build`. The prune came later (0:48) and fixed a *second*, unrelated problem: `docker build -t backend-spring:v1 .` failed with `failed to prepare … parent snapshot … does not exist: not found` – a broken build cache, likely after the codespace disk ran full ("no space left on device" in part 3). `docker builder prune -af` is enough for that. Both are now in [tutorials/docker-troubleshooting.md](tutorials/docker-troubleshooting.md), with `tutorials/scripts/docker-check.sh`.
- [ ] **A second POST is not added up:** "you can't put in kiwis twice. If you do that, it's just going to sum it up." The backend answers `409 Conflict` ("Item already exists"), like the FastAPI backend. Changing the amount is a `PUT`.
- [ ] **The profile is set in the Compose file, not the Dockerfile:** "basically in the Docker file, we say, okay, take this Postgres profile." The Dockerfile has no profile. `SPRING_PROFILES_ACTIVE: postgres` sits in the `environment:` block of `compose-spring.yaml`. That is the point of factor III: one image for both cases.
- [ ] **No MySQL in the image:** "you're going to talk to a Postgres database, or you're going to talk to a MySQL database, or … in-memory". The jar contains only the H2 and PostgreSQL drivers. MySQL would need another dependency and a rebuild. In part 3 it was "today integrating a MySQL", but it was PostgreSQL.
- [ ] **Python can switch databases by configuration too:** "This is something that Python cannot do out of the box in the same way." With SQLAlchemy and a `DATABASE_URL` from the environment, `sqlite://` vs. `postgresql://…` is configuration only. Spring adds profiles and auto-configuration on top, which is convenient but not unique.
- [ ] **Testing on H2, running on Postgres is what factor X warns against:** "good enough if I do that against an in-memory database … and if I go to the next stage, I just switch the profile." The twelve-factor text names exactly this case (SQLite locally, PostgreSQL in production) as a parity gap: SQL dialects, types and locking differ. The usual answer is Testcontainers, a real PostgreSQL in a container for each test run.
- [ ] **Factor V applies to Python as well:** "Again, in Python, you don't really need it." Multi-stage is not needed for Python. Build, release, run is: the image is the build, image plus configuration is the release, the container is the run. A multi-stage build happens entirely *inside* the build stage (see also Nov-20, build vs. release).
- [ ] **"Always built the same way" holds only with pinned tags:** "you can ensure the code will always be built with the same image, with the same version". `maven:3.9-eclipse-temurin-25` and `eclipse-temurin:25-jre` are floating tags that move with every patch release. That was the lesson of the broken tracing PVL in part 3, too. Pin a digest or a full version if it has to be the same build.
- [ ] **Port binding is about the self-contained app:** "This one has SQL." PostgreSQL speaks its own wire protocol on port 5432, and SQL is the language carried inside it. The factor's core is that the app brings its own web server and exports HTTP by binding a port, instead of being deployed into an Apache or Tomcat that someone else runs. File system vs. network is a side point.
- [ ] **The Bad Gateways also show on a fast machine:** "If I do it on my normal machine, you wouldn't see it." While writing tutorial 08 on a Mac, Spring took about 2 s to become ready and the request loop showed `Bad Gateway` every time. The codespace only makes the window bigger.
- [ ] **Partitioning again:** "as soon as we … have two backend components, we have this partitioning." Same as Nov-20. Two instances are the precondition. A partition is the broken network between them.
- [ ] **PVL is Prüfungs*vor*leistung:** "Prüfungsvorbereitungsleistung, so it's like your exam preparation". It is the prerequisite for being admitted to the exam, not a preparation deliverable.

### Ideas to go deeper

- [ ] **`compose-spring.yaml`: own image name** (`image: shopping-backend-spring` and `pull_policy: build`, done on Dec-05). This prevents today's mix-up and also shows how `build:` and `image:` work together (tutorial 06, section 6).
- [ ] **Readiness and `depends_on`, shown in the code:** asked in class but not shown. `compose-spring.yaml` already waits for the database with `pg_isready` and `condition: service_healthy`. Tutorial 08, section 8 does the same for the backends, and Traefik then ignores instances that are not healthy.
- [ ] **Show tutorial 08:** rolling switch from Python to Spring behind the running proxy, first with `Bad Gateway`, then with a healthcheck. Today's scale-up errors are exactly its starting point.
- [ ] **One error on scale-down** (seen in class: "we had one error"): requests already on their way to a stopping instance. Graceful shutdown on SIGTERM (Spring: `server.shutdown=graceful`, the default since Boot 3.4) and deregistering from the load balancer first, as Kubernetes does with a `preStop` hook.
- [ ] **PVL checklist from the examples:** push images to a registry and reference them with `image:` next to `build:`; no `latest` base images; list the ports to open in the README; a small architecture sketch. All three examples used `build:` only.
- [ ] **Codespace out of disk space** (twice today): `docker system df` shows what uses the space. `prune-all.sh` clears everything. Worth a sentence for the PVL phase, when students clone several projects.
- [ ] **No matriculation numbers in public repositories:** said in class for last year's README ("you don't need to write your full name or student ID"). Worth putting into the PVL description.
- [ ] **Uneven round robin had a simple cause:** two request loops ran at the same time, as explained in class. A good small exercise: predict the pattern for two loops and two instances.

## 2026-Nov-20

### Corrections

- [ ] **The P in CAP is partition *tolerance*, not partitioning:** "CAP stands for consistency, availability, and partitioning", "if we scale into multiple instances, then we have partitioning". A partition is a broken network between nodes – messages get lost – not the fact that there are several instances. Several instances are the precondition; the partition is the failure. In a distributed system partitions cannot be ruled out, so P is not a choice: *during* a partition, a system chooses between C and A. This is what the quote on your own slide 7 says (Brewer, 2012).
- [ ] **The bank is CP, not AP:** consistency first, transactions one after the other, availability is the price – "this would be an example for, let's say, AP". The description was right, the label wrong: that is **CP**. DNS was correctly the AP example.
- [x] **"Two out of three at a given point in time"** – and slide 8, "Choose 2" – is exactly the misunderstanding Brewer warns about on slide 7. Without a partition, there is no trade-off between C and A. (PACELC extends this: *else*, between latency and consistency.)
- [ ] **The live demo was not CAP:** "that's like CAP theorem without partitioning … no availability, no consistency", and four instances with different lists: "full availability, but no consistency". The instances share no state at all – nothing is replicated, so nothing could become inconsistent through a partition. The demo shows why state must leave the instances; CAP becomes relevant once instances share state through replicas.
- [ ] **Conway was a computer scientist:** "before computers were even there … technical manufacturing". Melvin Conway's paper "How Do Committees Invent?" appeared in *Datamation* in April 1968 (submitted 1967), about the design of computer systems. Conway was a programmer – the term *coroutine* goes back to him.
- [ ] **AWS did not use VMware:** "infrastructure as a service, most particularly through Amazon Web Services with VMware technology". EC2 ran on the Xen hypervisor; since 2017 on Nitro (KVM-based).
- [ ] **Git is older than the 12 factors:** "after 2012, I don't know exactly when Git was released". Git appeared in 2005, GitHub in 2008. In 2011/12 Git was already widespread, Subversion still common – hence "revision control".
- [ ] **The Twelve-Factor App is from around 2011,** not 2012 (slide 25): written by Adam Wiggins, co-founder of Heroku. Heroku has belonged to Salesforce since the end of 2010.
- [ ] **FaaS is not five years old:** "came up maybe five years ago or so". AWS Lambda launched in November 2014.
- [ ] **`docker compose push` exists:** "if you're going to push them, that's something Docker Compose is not going to do for you". `docker compose push` pushes the images of all services with an `image:` name – that name has to include the registry or Docker ID.
- [ ] **Build vs. release (factor V):** "such a release could, for example, be a container image. And then the config can be added to that release". In twelve-factor terms, the image is the *build*; the *release* is build plus configuration.
- [ ] **Small details:** "ubiquitous network access" once more – NIST says *broad network access* (see Oct-23). The Scrum Guide (2020) says "typically 10 or fewer people", not seven or eight.
- [ ] **Slides (Cloud-Native SW Dev):**
  - p. 10: "As cloud native applications are considered as stateless, Partition Tolerance is given in the Cloud" – partitions are not prevented by stateless applications; the state just moves to the backing services, where CAP applies.
  - p. 33: the title says "Disposability, Dev/Prod Parity", the content is Logs and Admin processes.
  - p. 45: "FaaS fully implements 12-Factor App" – an overstatement.
  - "semester 2024", Novatec branding; the job title differs between this deck and the REST deck.

### Ideas to go deeper

- [ ] **Show CAP for real** once the backend has a database: two replicas, `docker network disconnect` between them, write on one side, read on the other – then decide: refuse (CP) or answer with old data (AP).
- [ ] **AI coding assistants and the service models** (asked in class): SaaS or a tool on the PaaS level? A good exam or discussion question.
- [ ] **Name the pattern:** cutting a monolith into pieces with an anti-corruption layer in between is the *Strangler Fig* pattern (Martin Fowler).
- [x] **Dependencies in `requirements.txt` are ranges** (`fastapi>=0.115,<1.0`): explicit, but not reproducible. The image fixes the versions at build time; a lock file (`pip freeze`, `uv.lock`) fixes them in the repository. Fits factor II.
- [ ] **Traefik is in the landscape, but not a CNCF project** (Traefik Labs) – like Grafana (Oct-23).
- [ ] **REST deck before using it** (not shown yet): p. 6 calls REST "a communications protocol" – it is an architectural style; p. 12 "Stateless (on Client-side)" – it is the server that keeps no session state; "HATEOS" → HATEOAS; the constraints *cacheable* and *layered system* are missing; p. 15 says "three steps" for a model with four levels (0–3); p. 14 is a leftover agenda (Spring Cloud, Config Server); "Winter Semester 2024".
- [x] **New polyglot example** (announced): frontend in Python, backend in Java or another language – same API, to show factor VIII.

## 2026-Nov-13

### Corrections

- [ ] **A Compose service is not a container:** "a service in that context is a container", "every service is basically a container". A service describes *how* to run a container; Compose starts one or more containers from it. The session showed it a few minutes later: `replicas: 2` – one service `backend`, two containers `shopping-backend-1` and `shopping-backend-2`. That is also the step to Kubernetes, where a Service is something else again.
- [ ] **Both replicas can be called `backend`:** "only one of them can be called backend" is not right. In a Compose network every container of a service gets the service name as a DNS alias; Docker's DNS returns the addresses of all replicas. What it does not do is balance load: the client picks an address (usually the first one) – that is why the proxy is needed.
- [ ] **`docker stop` / `start` and state:** "starting and stopping means it doesn't lose the state" – and right after, the shopping list was empty. Both are true, for different things: the writable layer, name, ports and configuration survive; the process restarts, so everything in memory is gone.
- [ ] **No sticky session:** the frontend did not stick to one backend. Every page calls the backend twice (`/hello` and `/shopping-list`); with two instances and round robin per request, `/hello` always lands on the same one. `curl /hello` directly alternates, as shown right after.
- [ ] **`VOLUME` in a Dockerfile does create a volume:** "it's just a reference to a volume and it's not going to create one". `VOLUME` declares a mount point (a path in the container, not a volume name). On every `docker run` without `-v` for that path, Docker creates a new *anonymous* volume – these pile up in `docker volume ls`. The slide (`VOLUME log-volume`) suggests a named volume; it actually creates the directory `/log-volume` as a mount point.
- [ ] **Dockerfile layers and `commit`, again:** "every line in a docker file results in a layer" (see Nov-06) – the `docker history` output in class showed `EXPOSE` and `CMD` with `0B`, metadata only. "Under the hood, the Dockerfile mechanism uses that commit command" was true for the legacy builder; BuildKit does not create intermediate containers.
- [ ] **Small slip:** "`docker run ubuntu` creates an image of that container" – it creates a container from the image.
- [ ] **Slides (Network, Storage & Compose):**
  - p. 16: the nginx bind mount goes to `/var/www/html`, but the official nginx image serves `/usr/share/nginx/html` – the example would not show the files.
  - p. 23: `openjdk` images are deprecated since 2022 (use `eclipse-temurin`); `VOLUME log-volume` see above; `CMD` lacks the closing `]`.
  - p. 20: `ubuntu:18.04` is out of standard support since 2023.
  - p. 29/32: `version: '3.7'` is obsolete – current Compose ignores it and prints a warning.
  - p. 32: PostgreSQL with `PGDATA=/var/lib/postgresql/data/pgdata` – with the current `postgres` (18) the data directory moved (see Nov-06).
  - Novatec branding.

### Ideas to go deeper

- [ ] **The broken codespace:** names resolved, but `ping`, `curl` and `nc` timed out – with plain `docker` and with Compose. A fresh codespace worked. Likely broken packet filter rules of the Docker daemon in that codespace (a student suggested iptables), not verified. Before throwing one away next time: `sudo iptables -S FORWARD`, `cat /proc/sys/net/ipv4/ip_forward` (must be `1`), `docker info`. "Codespaces: Rebuild Container" is faster than a new codespace. And test a fresh codespace before class.
- [ ] **Tutorial 04: frontend as a local process first** – noticed in class as missing. It shows that the state lives in the backend before containers come in.
- [ ] **Toolbox as a Compose service** (suggested in class): with `profiles: [debug]` it only starts on `docker compose --profile debug up`.
- [ ] **Bind mount example with nginx** ("maybe I'll add this example to the tutorial"): the start page stays on the host and is mounted instead of copied – the dynamic counterpart to the `commit` demo.
- [ ] **Sketch:** the debug container is labelled "Ubuntu", the toolbox is Alpine.
- [ ] **Rename the API paths** ("shopping list is not really a good REST thing"): e.g. `/items` and `/items/{name}` – a natural moment to talk about resource naming in REST.
- [ ] **Exam idea mentioned in class:** a long `docker run` command, explain every switch. Already in the review questions.
- [ ] **127.0.0.1 inside a container** was a strong teaching moment: the same address that worked for the local process now points to the frontend container itself. Worth keeping exactly as it happened.

## 2026-Nov-06

### Corrections

- [ ] **ARM is not the exception any more:** AWS (Graviton, since 2018), Azure (Cobalt) and Google Cloud (Axion) all offer arm64 machines, often at a lower price; add Apple Silicon and Raspberry Pi. And the other side is x86-64 (`amd64`), which includes AMD, not only Intel. Most Docker Official Images are multi-platform for exactly this reason. The sketch label "ARM-based HW (exception)" should go.
- [ ] **`docker run` does not check for a newer image:** it pulls only if the image is missing locally (`--pull=missing` is the default). An updated `latest` on Docker Hub is ignored until you run `docker pull` or `docker run --pull=always`. That is precisely why `latest` is treacherous.
- [ ] **Not every Dockerfile line is a layer:** only instructions that change the file system (`RUN`, `COPY`, `ADD`) create layers; `CMD`, `EXPOSE`, `ENV` and the like only add metadata. Starting a temporary container per step was the legacy builder; BuildKit, the default since Docker Engine 23 (2023), works differently and can run independent steps in parallel.
- [ ] **The build context is the path you pass**, not the directory you run the command in. `-f` points to the Dockerfile independently of it. (The demo with `backend/` showed it correctly.)
- [ ] **Local image store, not local registry:** a registry is a server (Docker Hub, GHCR, Harbor). `docker images` lists the local image store. On a Mac, `/var/lib/docker` is not missing because of permissions – it lives inside the Linux VM of Docker Desktop.
- [ ] **The hostname demo is namespaces at work:** each container gets its own UTS namespace, so `gethostname()` returns the container ID. Better than "each container gets its own part of the operating system" – there is still one kernel.
- [ ] **`/crash` does not crash the process:** FastAPI turns the exception into an HTTP 500 and keeps running. A real crash needs `os._exit(1)` – two lines, no Copilot needed. Combined with `docker run --restart=on-failure` it shows self-healing and leads straight to Kubernetes.
- [ ] **"Will still run in 10 years":** it will start, but its base image gets no security fixes. Images need to be rebuilt regularly, even if the code does not change.
- [ ] **Small details:** `docker logs` works on stopped containers too; any unique prefix of a container ID works, there is no minimum of three characters.

### Ideas to go deeper

- [ ] **`EXPOSE` alone publishes nothing:** the demo Dockerfile says `EXPOSE 8000`, and `curl` still fails until `-p 8000:8000` is added. Worth saying explicitly – students often expect `EXPOSE` to open the port. It is documentation in the image metadata; `-P` publishes all exposed ports to random host ports.
- [x] **Clean up `code/`:** the backend is built with `code/backend-fastapi` as context, the frontend with `code/` – exactly the build-context confusion from class. Moving each Dockerfile into its service folder (`code/backend-fastapi/Dockerfile`) makes it `docker build -t backend:v1 code/backend-fastapi`, like the multi-language samples shown.
- [ ] **Remove the tracked `__pycache__/main.cpython-314.pyc`:** `.gitignore` does not affect files that are already committed – `git rm --cached -r __pycache__`.
- [ ] **Non-root in the demo Dockerfiles:** recommended in class, but `Dockerfile-backend` and `Dockerfile-frontend` still run as root. A `USER` line would make them consistent.
- [ ] **The frontend has `timeout=5`:** a concrete countermeasure for "the network is reliable" and "latency is zero" – worth pointing out when connecting the two containers.
- [x] **State per instance:** v1 and v2 each keep their own shopping list in memory. Scaling or replacing a container loses data – the bridge to stateless services, volumes and a database.
- [ ] **Copilot acted in the background:** it built and tested the image before being asked, which is why the first `docker build` was already cached. Worth making visible to students: agent mode runs commands.
- [ ] **Multi-platform fix still to be shown live** (postponed from Oct-30 again).
- [ ] **PostgreSQL 18 moved its data directory:** the image declares the volume at `/var/lib/postgresql` (PGDATA `/var/lib/postgresql/18/docker`). Most guides still mount `/var/lib/postgresql/data` – with version 18 that no longer persists the data as expected.
- [x] **Storage by configuration instead of profiles:** FastAPI has no Spring-style profiles, but one environment variable (`DATABASE_URL`) is enough to switch the same image between memory and PostgreSQL – 12-factor "config in the environment". Used in tutorial 07.
- [x] **Tutorial 08 idea:** swap the implementation behind the load balancer – a Spring Boot or Go backend with the same API – without touching proxy or database. The polyglot exchange from the KubeCon talk.

## 2026-Oct-30

### Corrections

- [ ] **Origin of the shipping container:** not a tobacco farmer in the 1800s. Modern containerization goes back to Malcom McLean, a US trucking entrepreneur: his converted tanker *Ideal X* carried 58 containers from Newark to Houston on 26 April 1956. McLean released his patents, which helped turn the container into an international standard.
- [ ] **The kernel is not split up:** "each container has its own slice of the kernel" is misleading. There is exactly one kernel; containers are ordinary processes on it. Namespaces restrict what a process can *see*, cgroups what it can *use*. (Explained correctly later in the session: "just an isolated Linux process".)
- [ ] **cgroups timeline:** developed at Google from 2006 under the name "process containers", merged into Linux 2.6.24 in January 2008. The building blocks were complete in 2008, not 2006. Namespaces arrived step by step from 2002 (mount) to 2013 (user namespaces).
- [ ] **LXC (2008)** was initially developed at IBM, not Canonical; Canonical sponsored it later (LXD). Google's own tool was called *lmctfy – "Let Me Contain That For You"* (2013).
- [ ] **Hypervisor type 1 runs directly on the hardware** ("bare metal"), not on an operating system. Type 2 runs on top of an operating system.
- [x] **The Apple Silicon demo:** images are built for one CPU architecture. The codespace built `linux/amd64`, the Mac is `arm64`. The "manifest" needed is an *image index* (manifest list): `docker buildx build --platform linux/amd64,linux/arm64 -t <name> --push .` builds both variants under one tag. Docker Desktop can also run amd64 images on Apple Silicon through emulation (`--platform linux/amd64`), just slower. Portability holds per architecture – a good teaching point rather than a failed demo.
- [ ] **"One process" and "only network" are conventions, not limits:** a container can run several processes, and containers can share volumes or namespaces (in Kubernetes, containers in one pod even share localhost).
- [x] **`latest` is just a tag name:** the publisher decides where it points; it is not guaranteed to be the newest version. Locally it does not change until you pull again. Pinning a version is good; pinning a digest (`postgres@sha256:…`) is fully reproducible.
- [ ] **Closing the browser does not stop a codespace:** it keeps running until the idle timeout (default 30 minutes) and keeps consuming quota. Stop it explicitly. When it stops, processes end, but files and pulled images survive. Inactive codespaces are deleted after 30 days by default.
- [ ] **Bitnami is no longer a safe recommendation:** since 28 Aug 2025, Broadcom no longer offers free versioned Bitnami images. Old images moved to `bitnamilegacy` and get no updates.
- [ ] **`docker login` with a token:** use a Docker Hub Personal Access Token instead of the account password, as the CLI suggests. In a codespace the credentials end up unencrypted in `~/.docker/config.json`.

### Ideas to go deeper

- [ ] **Docker Hub pull limits hit classrooms:** anonymous pulls are limited to 100 per 6 hours *per IP address*. A whole class behind the HFT network shares one IP. With `docker login`, each student gets 200 pulls per 6 hours of their own.
- [ ] **Fix the Apple Silicon demo live** with a multi-platform build – it shows image index, architecture and emulation in one go.
- [x] **`docker commit` vs. Dockerfile:** commit works, but is not reproducible. A Dockerfile documents how the image came about – the same reproducibility argument as the DevOps problem.
- [ ] **Sketch:** label the "OS" layer as *OS userland / base image* and show the shared kernel below the container runtime. That answers the "VM without an operating system" question from the chat.
- [x] **Image layers in practice:** `docker history <image>` shows the layers and their sizes; `docker system df` and `docker system prune` for cleaning up.

## 2026-Oct-23

### Corrections

- [ ] **Who pays for a codespace:** anyone can create a codespace from a public repository. Usage is billed to the account that *creates* the codespace, not to the repository owner. Students can open codespaces on the lecture repositories with their own quota; pushing changes needs a fork or write access.
- [ ] **Codespaces quota:** the free plan includes 120 core-hours and 15 GB storage per month – 60 hours on the default 2-core machine, 30 hours on 4 cores. Verified students get GitHub Pro via the [Student Developer Pack](https://education.github.com/pack) with 180 core-hours per month, plus Copilot access.
- [ ] **Kubernetes vs. AWS, not Azure:** Google pushed Kubernetes to compete with AWS's dominance.
- [ ] **AWS timeline:** S3 and EC2 launched in 2006. AWS's lead came from being years ahead, not from around 2015/16.
- [ ] **"Netflix was up to a quarter of AWS":** no source found. Netflix is one of AWS's largest customers. The well-known figure is a different one: Netflix made up over a third of North American peak downstream internet traffic (around 2015).
- [ ] **Gartner Magic Quadrant names changed:** Cloud Infrastructure as a Service (until 2019), Cloud Infrastructure and Platform Services (2019–2022), Strategic Cloud Platform Services (since 2023). The slide labels the 2023 quadrant as IaaS.
- [ ] **CNCF maturity levels:** there are three – sandbox, incubating, graduated – and they only exist for projects hosted by the CNCF. Grafana has none because Grafana Labs chose not to donate it: it is in the landscape, but not a CNCF project.
- [ ] **Cilium is primarily networking**, not a service mesh: a CNI with network policies and observability, based on eBPF. Service mesh is one of its features. eBPF itself is a Linux kernel technology, not a CNCF project; Cilium made it popular in cloud native.
- [ ] **OpenTracing** (in the 2017 landscape) merged with OpenCensus into OpenTelemetry in 2019 and has been archived.
- [ ] **"Ubiquitous language" is something else:** the AI answer read out in class refers to Domain-Driven Design (Eric Evans) – a shared vocabulary of developers and domain experts. NIST's "ubiquitous network access" corresponds to *broad network access*: available over the network through standard mechanisms, from any kind of client device.
- [ ] **Wording:** it is the Fallacies of Distributed *Computing*. Throttling slows requests down or limits their rate; it does not let every second request through.
- [ ] **Slides:** the Gitpod Classic slide still says "April 2025" (it ended on 15 Oct 2025); the canary slide in the patterns deck still says 66/33.

### Ideas to go deeper

- [x] **Each fallacy has a countermeasure.** Timeouts and retries with backoff (reliability, latency), caching and compression (bandwidth), TLS/mTLS (security), service discovery (topology), observability (one administrator). Retries create duplicates, which leads to **idempotency** and fits the REST session.
- [ ] **Service discovery in practice:** client-side vs. server-side discovery. In Kubernetes: DNS and Services, so no extra registry is needed.
- [x] **Serverless and scale to zero** as the extreme end of elasticity and "pay per use".
- [ ] **Shared responsibility:** who secures what in IaaS, PaaS and SaaS.
- [x] **The codespace is a container:** defined by a `devcontainer.json` ([containers.dev](https://containers.dev)) – the bridge to the container session.

## 2026-Oct-16

### Corrections

- [x] **Percentage and header-based routing do not need a service mesh any more.** The Kubernetes Gateway API (HTTPRoute) splits traffic by weight and routes by headers at the gateway. Service meshes add the same for service-to-service traffic inside the cluster, plus mTLS. (Slide: 66/33 should be 67/33.)
- [x] **A circuit breaker protects the caller from a failing dependency.** After too many errors or timeouts it opens and fails fast instead of waiting, then tries again (half-open). Protecting a system from too much incoming load is rate limiting / load shedding. A bulkhead isolates resources (e.g. separate connection pools) so one slow dependency cannot exhaust everything.
- [x] **Communication paths are Brooks's Law, not Conway's Law.** n people have n(n−1)/2 communication paths (Brooks, *The Mythical Man-Month*). Conway's Law: a system's structure mirrors the communication structure of the organisation that builds it.
- [x] **Scrum team size:** the Scrum Guide 2020 says "typically 10 or fewer people" for the whole Scrum Team (2017: 3–9 developers).
- [ ] **Docker and scaling:** `docker compose up --scale` gives DNS round-robin across the instances, so there is basic distribution, but no health checks and no rolling updates. Docker Swarm mode had both built in; Kubernetes won the orchestration race anyway.
- [ ] **Why Docker left Kubernetes:** Kubernetes talks to runtimes via the Container Runtime Interface (CRI). Docker did not implement it, so Kubernetes maintained an adapter ("dockershim"), deprecated in 1.20 (2020) and removed in 1.24 (2022). Images built with Docker keep working (OCI standard). Layers: Docker Engine → containerd → runc.
- [x] **Netflix OSS today:** Hystrix has been in maintenance mode since 2018, Ribbon and Zuul 1 as well. Spring Cloud replaced them with Resilience4j, Spring Cloud LoadBalancer and Spring Cloud Gateway. Eureka is still used.
- [ ] **CNCF size:** the CNCF is part of the Linux Foundation, so it is not the largest open source organisation. The Linux Foundation is.
- [x] **Gitpod:** Gitpod Classic (pay-as-you-go) ended on 15 Oct 2025, the company is now called Ona. GitHub Codespaces remains available.
- [x] **PVL wording:** one Dockerfile per service, and *one* Compose file for the whole system.

### Ideas to go deeper

- [x] **Fallacies of Distributed Computing** as the first topic of the next session.
- [ ] **The price of distribution:** partial failure as the defining property (Leslie Lamport: *"A distributed system is one in which the failure of a computer you didn't even know existed can render your own computer unusable."*); availability math (five services at 99 % in a chain → 0.99⁵ ≈ 95 %; 99.9 % ≈ 8.8 h downtime per year); latency of a network call vs. an in-process call.
- [ ] **Two axes of distribution:** replication (the same software several times → availability, load) vs. decomposition (different parts separately → independent updates, polyglot, team boundaries). Three instances behind a load balancer are a distributed system, too.
- [ ] **Additions to "Why distribute?"** Consumer: partial failure instead of total outage, same state on all devices. Provider: limited blast radius, time to market, incremental modernisation (strangler fig), cost (scale only the hot component, scale to zero), disaster recovery, A/B testing.
- [ ] **NIST mapping exercise:** map the five essential characteristics to the consumer/provider sketch – resource pooling ↔ sharing resources, rapid elasticity ↔ scalability, broad network access ↔ independence of user device, on-demand self-service ↔ on-demand, measured service ↔ *missing*.
- [ ] **Scale cube** (Abbott & Fisher, *The Art of Scalability*): X = cloning, Y = functional decomposition, Z = data partitioning.
