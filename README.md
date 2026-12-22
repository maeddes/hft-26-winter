# hft-26-winter

Modern Distributed Systems – HFT Stuttgart, winter semester 2026/27

## Organisation

- Slides and recordings go to the shared folder. This repository documents what we did in each session.
- Every session gets **learning objectives** and **review questions**. If you can answer the review questions, you are well prepared for the exam. Some exam questions are taken from them.
- Default is on-site, Friday morning. If a session has to be remote, you will be told by Thursday.
- The PVL (Prüfungsvorleistung) is described in [PVL.md](PVL.md): requirements, deliverables, team and topic rules.
- Code and documentation for submissions in English, please. Any Git repository that is accessible to the lecturer is fine (GitHub, HFT GitLab, ...).
- Background talk: [From Classroom To Container: Teaching Distributed Systems With CNCF & Cloud Native Technologies](https://www.youtube.com/watch?v=7Dt5QAK9bkE) (KubeCon + CloudNativeCon Europe 2026)

## Exam

As of now, nothing is expected to change from last year:

- Written exam, 2 hours, 120 points (roughly one point per minute).
- Allowed: one cheat sheet, DIN A4, front and back, in any style. It is collected with the exam. Obvious copies of someone else's cheat sheet lead to point deduction.
- Expect both reasoning questions ("why?") and practical ones, e.g. short code snippets: what do they do, how do they relate to distributed systems, what could go wrong?
- The review questions of each session are the best preparation. Hands-on work in the PVL helps a lot with the practical questions.

## Tutorials

Step-by-step walkthroughs to try things yourself, one command at a time:

1. [Docker Basics](tutorials/01-docker-basics.md) – pull, run, inspect, build your first image
2. [A REST API in a Container](tutorials/02-rest-api-in-a-container.md) – from a Python process to a containerized API
3. [Looking Inside Containers](tutorials/03-looking-inside-containers.md) – interactive shells, `docker exec`, the writable layer, `docker commit` vs. Dockerfile
4. [Container Networking](tutorials/04-container-networking.md) – connecting frontend and backend: names, networks, a toolbox container, ports
5. [Cleaning Up](tutorials/05-cleaning-up.md) – removing containers, images, networks, volumes and build cache
6. [Docker Compose](tutorials/06-docker-compose.md) – the frontend/backend setup by hand and with Compose
7. [Scaling](tutorials/07-scaling.md) – a load balancer between frontend and backend, several backend instances
8. [Rolling Update](tutorials/08-rolling-update.md) – a multi-stage build, and switching from the Python to the Spring Boot backend while it runs
9. [State](tutorials/09-state.md) – the in-memory problem, a database and a volume (draft)
10. [Observability](tutorials/10-observability.md) – the OpenTelemetry agent for Java and Python, traces in Jaeger, everything in Compose
11. [Metrics](tutorials/11-metrics.md) – an OpenTelemetry Collector, Prometheus and Grafana (draft)

If Docker misbehaves – in a codespace or on your machine: [When Docker Misbehaves](tutorials/docker-troubleshooting.md), starting with `tutorials/scripts/docker-check.sh`.

## 2026-Oct-16 Kick-off: Why Distributed Systems?

### Brainstorming: Modern Software Architecture / Distributed Systems

![Brainstorming modern distributed systems](sketches/2026-10-16_brainstorm-modern-distributed-systems.excalidraw.png)

### Why distribute? Consumer and Provider View

![Why distribute - consumer and provider](sketches/2026-10-16_why-distribute-consumer-provider.excalidraw.png)

### **Content Overview**

**Starting point**
   - Anonymous survey on prior knowledge (languages, communication, databases, containers, Kubernetes, AI).
   - Polyglot: components talk over universal protocols, so the language inside a component is your choice. AI plays two roles: helping us build, and being part of the application.

**What makes a distributed system a distributed system?**
   - Multiple components, connected over a network, working towards one common goal, and looking like one system to its users.

**Why distribute? Two perspectives**
   - Consumer: speed, (high) availability, security, independence of the user device.
   - Provider: scalability, load balancing, sharing resources, reusability, updating individual components.
   - The consumer's expectations are met by the provider's means, e.g. high availability through scalability and redundancy.
   - Over-engineering: not every application needs this. Running a single instance on a full Kubernetes setup is a common anti-pattern.

**Reasons in more detail**
   - Heterogeneity: different hardware/OS stacks (mainframe, Unix, Linux), different components (database, message broker, security), different languages and frameworks.
   - People: splitting a large effort into autonomous teams with clear component boundaries (preview of Conway's Law).
   - Resilience: redundancy, load balancing, circuit breaker/bulkhead, rate limiting.
   - Security: authentication and authorisation as a dedicated component in front of the services.
   - Dynamic updates: blue/green switch, incremental/percentage rollouts, opt-in routing via cookie.

**Basic ingredients of a distributed system**
   - Network, a common protocol, a service registry ("telephone book"), dynamic configuration, observability.

**From frameworks to platforms**
   - Before containers: distributed functionality inside the application (Netflix OSS / Spring Cloud: Eureka, Ribbon, Hystrix, Zuul).
   - Containers (Docker): same runtime and command for every component, virtual networks, easy swapping of components. Limits of plain Docker/Compose: no rolling updates, scaled instances only get basic DNS round-robin, no health-aware load balancing.
   - Kubernetes: Deployments for updates, ReplicaSets for the number of instances, Services for a stable endpoint that distributes traffic across instances.
   - Service meshes: fine-grained routing between services (percentage, header/cookie-based) and encrypted service-to-service communication (mTLS) beyond what plain Kubernetes Services offer.
   - Observability with OpenTelemetry: metrics, traces and logs from polyglot components, made visible.

**CNCF**
   - The Cloud Native Computing Foundation (part of the Linux Foundation) and its landscape: from a handful of projects in 2017 to today's full map.

**PVL outlook**
   - Last year: a small multi-service system with Docker Compose plus at least one meaningful OSS/CNCF tool, documented in a README. See [hft-25-winter](https://github.com/maeddes/hft-25-winter).
   - This year: going in a similar direction, likely with more Kubernetes (optional) and an AI aspect (how AI was used to build it, or an AI service integrated into it). Description follows.

**Q&A: Docker vs. Podman**
   - Both are fine. Examples here use Docker. Kubernetes uses containerd or CRI-O rather than Docker as its runtime. Docker itself runs on containerd, and the low-level runtime underneath is runc in both cases. Images built with Docker run everywhere, since they follow the OCI standard.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Describe what makes a distributed system a distributed system.
- Explain why a system is distributed, from the consumer and from the provider perspective.
- Relate consumer expectations (speed, availability, security) to the provider-side mechanisms that achieve them (scaling, load balancing, resilience patterns, dynamic updates).
- Recognise when a distributed architecture is over-engineering.
- Name the basic ingredients of a distributed system.
- Outline how distributed functionality moved from application frameworks to containers, Kubernetes and service meshes.
- Explain the role of the CNCF and its landscape.

---

### **Student/Review Questions**

1. What makes a distributed system a distributed system? Is a set of computers next to each other a distributed system?
2. List three advantages of a distributed system on the consumer side. Explain how they can be achieved on the provider side.
3. Name two reasons for distribution from the provider perspective, one technical and one organisational.
4. Why is high availability one of the main drivers for distributed systems? Give an example where a monolith would be good enough.
5. Explain the difference between scaling for high availability and scaling for load.
6. What is the purpose of a circuit breaker and of rate limiting?
7. Describe a blue/green update. What is its advantage over stop-and-restart, and how do percentage or cookie-based rollouts go further?
8. Which basic ingredients does a distributed system need? What is the role of a service registry?
9. Where did frameworks like Spring Cloud / Netflix OSS place distributed functionality, and where do containers and Kubernetes place it?
10. What can't plain Docker do that Kubernetes provides? What can a service mesh do that plain Kubernetes doesn't?
11. Why does observability become more important when a system is distributed?
12. What is the CNCF and what is the CNCF landscape?

## 2026-Oct-23 Distributed System Patterns, Cloud Models, Cloud Development Environments

### **Content Overview**

**Recap and organisation**
   - Moodle is the central entry point and links to everything else: Zoom, the shared folder (recordings and slides, prefixed with the date) and this repository.
   - The Menti survey is not a prerequisite. It only shows where the class is starting from.
   - Programming fundamentals are expected, but the language is secondary. AI is encouraged, as long as you can explain what your code does.

**Distributed system patterns**
   - Recap: networked components with a common goal, one system for the clients. Reasons: heterogeneity (environments, components, frameworks, versions), extensibility, redundancy, load balancing, resilience and rate limiting, security, dynamic updates (blue/green, canary).
   - Requirements for implementing distributed systems:
     - Communication: a common protocol, not just a network cable.
     - Routing and traffic shaping: route, distribute, throttle, block.
     - Service registration and discovery: a "telephone book" where services register and look each other up.
     - Distributed configuration: changing configuration at runtime, e.g. feature flags, for some or all instances.
     - Distributed logging and tracing: detect a problem, isolate the component, find the root cause.
   - "It's all about the network": the eight Fallacies of Distributed Computing (Peter Deutsch and colleagues at Sun, 1994; #8 added by James Gosling). Applications must expect network failures and handle them with timeouts, retries and meaningful errors instead of crashing.

**Cloud technology evolution**
   - NIST definition of cloud computing (SP 800-145, September 2011): a *model* for ubiquitous, convenient, on-demand network access to a shared pool of configurable computing resources that can be rapidly provisioned and released. It consists of five essential characteristics, three service models and four deployment models.
   - Elasticity: add resources for peaks (Black Friday), release them when demand drops, pay for what you use.
   - "Cloud technologies" mixes two things: providers (AWS, Azure, Google Cloud, ...) and technologies (Docker, Kubernetes, serverless functions, ...). The provider market consolidated quickly; AWS took an early lead with virtual machines.
   - Service models by consumer: IaaS for operations (no hardware to manage), PaaS for developers (build and run applications without managing the platform), SaaS for end users (Zoom, Google Drive). Higher abstraction means less work but less freedom. "Everything as a service": FaaS, DBaaS, storage, network, ...
   - The CNCF landscape from 2017 to today: categories, maturity levels, the landscape guide, project activity. Different models for grouping technologies (NIST, CNCF, a layered model with security and observability as cross-cutting concerns).
   - Technologies to highlight this semester: Docker, Kubernetes, OpenTelemetry, eBPF and Cilium, Backstage.

**Cloud development environments**
   - Why: everyone gets the same conditions, no time lost debugging local installations.
   - Demo of GitHub Codespaces: a development environment in the cloud, opened in the browser, with Java, Python, Node and Docker preinstalled. It behaves like a Git client: changes need to be committed and pushed.
   - The free plan includes 120 core-hours per month (60 hours on the default 2-core machine). Usage is billed to the account that creates the codespace.
   - Gitpod Classic ended in October 2025 (now Ona). Other options exist; local development is fine if you can run it reliably yourself.
   - Is Codespaces IaaS, PaaS or SaaS? Each answer can be right – it depends on the reasoning.

### **Homework**

- Create a GitHub account if you don't have one. Verified students can get the [GitHub Student Developer Pack](https://education.github.com/pack) with more Codespaces hours.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Name the building blocks every distributed system needs and explain each of them.
- Explain service registration and discovery.
- List the Fallacies of Distributed Computing and explain how an application should deal with them.
- Explain the NIST definition of cloud computing and its key terms.
- Distinguish IaaS, PaaS and SaaS by their typical consumer and responsibility, and classify a given service with reasons.
- Use the CNCF landscape to find and assess technologies.
- Explain the purpose of cloud development environments.

---

### **Student/Review Questions**

1. Which building blocks does every distributed system need, regardless of its business functionality?
2. Explain service registration and discovery. Why is a fixed list of addresses not enough in a dynamic system?
3. Why is changing configuration at runtime harder than at startup? Give an example.
4. Why is debugging harder in a distributed system? Describe the steps from detecting a problem to its root cause.
5. List three Fallacies of Distributed Computing and give an example of what goes wrong if you rely on each.
6. Service A calls service B and the network fails. What can A do instead of crashing?
7. Explain the terms "model", "ubiquitous", "shared pool" and "rapidly provisioned and released" from the NIST definition.
8. What is elasticity and why does it matter for cost?
9. Distinguish IaaS, PaaS and SaaS. Who is the typical consumer of each? Give an example for each.
10. Classify GitHub Codespaces as IaaS, PaaS or SaaS and justify your answer.
11. Why is a list like "AWS, Azure, Docker, Kubernetes" a misleading answer to "what are cloud technologies"?
12. What do the CNCF maturity levels tell you about a project, and what don't they tell you?
13. Why would a team or a class use a cloud development environment?

## 2026-Oct-30 Containers: Why, Containers vs. VMs, Docker Basics

### Brainstorming: Containers – What, Why, How?

![Brainstorming containers](sketches/2026-10-30_brainstorm-containers.excalidraw.png)

### The DevOps Problem

![The DevOps problem](sketches/2026-10-30_devops-problem-reproducibility.excalidraw.png)

### Containers as a Standardized Format

![Container as a standardized format](sketches/2026-10-30_container-standardized-format.excalidraw.png)

### **Content Overview**

**What is a container? Starting from shipping containers**
   - Inside: anything that fits – from the outside you can't tell. Outside: always the same shape, so the interface never changes. Cranes, ships, trucks and trains handle every container the same way, anywhere in the world.
   - Containers are easy to stack and don't know about each other.
   - Background: the modern shipping container goes back to Malcom McLean, whose converted tanker *Ideal X* carried 58 containers from Newark to Houston in April 1956.

**The DevOps problem: reproducibility**
   - Developers build and test on their local setup: "it runs on my machine". Operations get code plus written instructions and try to reproduce the environment – and often fail, because every machine and every manual step differs.
   - The container idea: ship the environment instead of instructions. An image bundles the application with its frameworks and libraries into one immutable piece of software. Any container runtime can load, run, stop and start it: "it runs on my container runtime, too".

**Containers vs. virtual machines**
   - Hypervisor type 1 runs directly on the hardware, type 2 on top of an operating system (e.g. a VM on a laptop). A VM virtualizes the hardware and carries a full guest operating system.
   - Containers run on top of an operating system and share its kernel. An image contains only the application with its libraries and, if needed, the userland of a distribution (e.g. Debian or Alpine libraries and tools) – never a kernel of its own.
   - Consequences: megabytes instead of gigabytes, seconds instead of minutes. Containers are cheap to start and to throw away; VMs tend to run long and carry state.
   - Containers usually talk to each other over virtual networks rather than inside one operating system.
   - Containers need a Linux kernel: on macOS and Windows, Docker runs a small Linux VM in the background. GUI applications are not a typical use case, and the isolation is weaker than that of a VM.

**Under the hood: a container is an isolated Linux process**
   - `chroot` (1979): changes the root directory a process can see.
   - Namespaces: limit what a process can see – processes, network, mounts, users.
   - cgroups (developed at Google from 2006, part of Linux since 2008): limit what a process can use – CPU, memory, I/O.
   - A container engine combines these behind a simple interface: `docker run`, `docker stop`, ...
   - History: chroot (1979), cgroups (2008), LXC (2008), Docker (2013) – presented by Solomon Hykes in a five-minute lightning talk at PyCon. The technology existed for years; Docker made it easy to use.

**Images and containers**
   - The image is the template, the container is the running instance – like a class and an object.
   - Images are built from layers. Layers are stored once and shared between images, so a new image only adds its own layers.
   - A running container adds a writable layer. Changes stay in that container; the image itself never changes.

**Docker in practice** (demo in a codespace)
   - Architecture: client → daemon → local image store → registry ([Docker Hub](https://hub.docker.com) by default).
   - `docker run postgres:18` pulls the image if needed and starts a container. Postgres needs `-e POSTGRES_PASSWORD=...` to start.
   - `docker ps` / `docker ps -a`, `docker images`, `docker pull`, `docker build -t <name>:<tag> .`, `docker login`, `docker push`.
   - A first Dockerfile: `FROM` (base image: `scratch`, `alpine`, `ubuntu`), `COPY`, `CMD`. The base image decides the size: from a few KB to over 100 MB.
   - Tags: `latest` is just a tag name the publisher moves along. Fine for experiments, but pin a version in production.
   - Prefer Docker Official Images and verified publishers.
   - Images are built for a CPU architecture: an image built in a codespace (`linux/amd64`) did not run on an Apple Silicon Mac (`arm64`). Multi-platform images solve this.

### **Homework**

- Play around with the Docker commands above, e.g. in a codespace. Creating a Docker ID is optional – you only need it to push your own images.
- Recommended by a fellow student: [The Only Docker Tutorial You Need To Get Started](https://www.youtube.com/watch?v=DQdB7wFEygo) (The Coding Sloth)

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Explain the DevOps problem and how containers address reproducibility.
- Distinguish containers from virtual machines and explain what is shared and what is isolated.
- Name the Linux building blocks of containers (chroot, namespaces, cgroups) and what each of them does.
- Distinguish images from containers and explain the layer concept.
- Use the basic Docker commands to run, build, tag, push and pull images.
- Explain why `latest` should not be used in production.

---

### **Student/Review Questions**

1. What do shipping containers and software containers have in common? Why is the identical "shape" the key property?
2. Describe the DevOps problem. Why do written installation instructions often fail to reproduce an environment?
3. What does "immutable" mean for a container image, and why is it important?
4. Compare containers and virtual machines: what does each virtualize, and what are the consequences for size and startup time?
5. A container image contains an "OS" layer. Does the container bring its own operating system? Explain.
6. What do chroot, namespaces and cgroups each contribute to a container?
7. What is the difference between an image and a container? Use an analogy.
8. Why does pulling a second image often go faster than the first? Explain the layer concept.
9. What happens to a file you create inside a running container when you start a new container from the same image?
10. Explain what `docker build`, `docker push`, `docker pull` and `docker run` do. Which of them start a container?
11. Why should you avoid the `latest` tag in production?
12. Why can an image built on one machine fail to run on another machine with a different CPU architecture? How can this be solved?

## 2026-Nov-06 Docker in Practice: Images, Tags, and a REST Service in a Container

### Docker: the big picture

![Docker basics overview](sketches/2026-11-06_docker-basics-overview.excalidraw.png)

### Why last week's image did not run on the Mac

![Multi-architecture container format](sketches/2026-11-06_multi-arch-container-format.excalidraw.png)

### Live demo: from a local process to two container instances

![REST API in a container with port mapping](sketches/2026-11-06_rest-api-container-port-mapping.excalidraw.png)

The code from the demo is in [`code/`](code/) – see [code/README.md](code/README.md) for how to run it.

### **Content Overview**

**Recap: why last week's demo failed**
   - The image was built in a codespace on `linux/amd64` and pulled on an Apple Silicon Mac (`arm64`). The container runtime abstracts the operating system, not the CPU: an image contains binaries for one architecture.
   - Portability across architectures needs multi-platform images (one tag, one variant per architecture). Check it yourself in [tutorial 01, section 3.1](tutorials/01-docker-basics.md#31-for-which-cpu).

**The Docker components and how they relate** – [tutorial 01](tutorials/01-docker-basics.md)
   - **Dockerfile:** the blueprint for an image – build instructions, just text. `docker build` turns it into an image.
   - **Image:** the blueprint for a container (class → object). Never running, layered, immutable. Tags are pointers to an image ID – one image can have several tags.
   - **Container:** the live instance – a process on the CPU, using memory, with its own ID and hostname.
   - **Registry:** `docker pull` and `docker push` move images between the local image store and a registry such as Docker Hub. `docker run` pulls only if the image is missing.

**A REST service in a container** – [tutorial 02](tutorials/02-rest-api-in-a-container.md), code in [`code/`](code/)
   - A FastAPI shopping list: first as a local process, then in a container.
   - The Dockerfile instructions, the build context, and why the code keeps working when the source file is gone.
   - Port mapping: why `curl` fails without `-p`, and two versions side by side on different host ports – the basis for blue/green.
   - Other languages, same pattern: Spring Boot, Quarkus, Go and Rust use **multi-stage builds** – a build stage compiles, a slim runtime stage only gets the result. Running as a non-root user is good practice.

### **Homework**

- Put an application of your own into a container: write a Dockerfile, build an image, run it, reach it via a port mapping. Any language. Or start from the code in [`code/`](code/).
- Not sure where to start? Follow the tutorials [01 – Docker Basics](tutorials/01-docker-basics.md) and [02 – A REST API in a Container](tutorials/02-rest-api-in-a-container.md).
- Stuck? Bring your problem to the next session or send it by email.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Explain the roles of Dockerfile, image, container and registry and the commands that connect them.
- Distinguish image IDs from tags and explain why images are immutable.
- Write a Dockerfile for a simple application and explain `FROM`, `WORKDIR`, `COPY`, `RUN`, `EXPOSE` and `CMD`.
- Explain the build context.
- Publish a container port with `-p` and explain why it is needed.
- Explain why an image may not run on a different CPU architecture and how multi-platform images solve this.

---

### **Student/Review Questions**

1. Describe the role of a Dockerfile, an image and a container in one sentence each. Which of them is running?
2. What is the difference between an image ID and a tag? Can two tags point to the same image?
3. What does `docker run` do if the image is not available locally? And if it is?
4. Why does the hostname returned by an application change when you move it into a container?
5. What is the build context of `docker build`, and why does `COPY` fail if it is wrong?
6. What is the difference between `RUN` and `CMD` in a Dockerfile?
7. An application listens on port 8000 in a container, but `curl localhost:8000` on the host fails. Why, and how do you fix it?
8. How can two containers both listen on port 8000 inside and still run on the same host?
9. You delete the source file of an application after building its image. Does the container still start? Why?
10. What is a multi-stage build, and why is it useful for compiled languages like Java or Go?
11. Why did an image built in a codespace fail on an Apple Silicon Mac? How can this be solved?

## 2026-Nov-13 Looking Inside Containers, Networks, Storage and Docker Compose

### Recap: the backend in a container, and a container just for debugging

![Backend container and debug container](sketches/2026-11-13_backend-and-debug-container.excalidraw.png)

### A frontend for the backend – first as a local process

![Frontend as a local process, backend in a container](sketches/2026-11-13_frontend-local-backend-in-container.excalidraw.png)

### Both in containers: how do they find each other?

![Frontend and backend in a Docker network](sketches/2026-11-13_frontend-backend-docker-network.excalidraw.png)

### Scaling: a load balancer in front of two backend instances

![Load balancer in front of two backends](sketches/2026-11-13_load-balancer-two-backends.excalidraw.png)

### **Content Overview**

**Recap and the tutorials**
   - The demo code is in [`code/`](code/), step-by-step walkthroughs are in [`tutorials/`](tutorials/). They follow the lecture – if containers are new to you, do them.
   - Last week in ten minutes ([tutorial 02](tutorials/02-rest-api-in-a-container.md)): the FastAPI shopping list as a local process, tested with `curl`, then Dockerfile, `docker build`, `docker run -p 8000:8000`.

**Looking inside containers** – [tutorial 03](tutorials/03-looking-inside-containers.md)
   - Why a container from `alpine` or `ubuntu` exits right away, and what `-i`, `-t` and a command after the image name change.
   - `docker run` creates a new container, `docker exec` runs an extra process in a running one – and why `exit` stops the container in one case, but not in the other.
   - The writable layer: a change inside a running nginx, made visible with `docker diff`, kept by `stop`/`start`, gone with `rm`.
   - `docker commit` vs. a Dockerfile, compared with `docker history`.

**Networks, storage and Compose** (slides)
   - Containers are isolated from each other. `docker network create`, `docker network connect <network> <container>`, or `--network` with `docker run`. `bridge` is the default driver. `docker inspect` works for containers, images and networks.
   - The writable layer is gone when the container is removed. To keep data (a database, files) or to read configuration from outside, mount a part of the host's file system:
     - **bind mount**: `-v /path/on/host:/path/in/container` – a direct reference to a host directory
     - **volume**: `-v myvolume:/path/in/container` – a Docker-managed object, created if it does not exist, listed and removed with `docker volume ls` / `docker volume rm`, easier to back up and migrate
   - A Dockerfile can declare a mount point (`VOLUME`), but not a network – networks belong to running containers, not to an image.
   - **Docker Compose** describes containers, networks and volumes of an application in one YAML file. It does nothing you could not do with `docker` commands, but replaces a sequence of error-prone steps with `docker compose up`. A **service** describes how to run a container; Compose starts one or more containers from it.

**Frontend and backend** – [tutorial 04](tutorials/04-container-networking.md)
   - The Flask frontend as a local process first: it reaches the backend container through the published port, and items added with `curl` show up in the frontend – the state is in the backend.
   - The frontend in a container: `127.0.0.1` is now the container itself, and on the default network the name `backend` does not resolve.
   - Slim images have no network tools – a separate toolbox container brings them along.
   - A network of your own: containers find each other by name, and the backend needs no published port any more.

**When the environment is broken**
   - In the codespace used in class, the names resolved (`nslookup backend` worked), but `ping`, `curl` and `nc` all timed out – with plain `docker` commands and with Compose. A new codespace with the same code worked right away.
   - So the commands were right; the Docker network setup inside that codespace was broken. If you see something like this: push your code and create a new codespace (or run "Codespaces: Rebuild Container").
   - Before that, `docker build` had failed with "parent snapshot ... does not exist": a broken build cache, fixed with `docker builder prune`.

**Docker Compose live** – [tutorial 06](tutorials/06-docker-compose.md)
   - The same frontend/backend setup in one file: `docker compose up` builds, creates the network `shopping_default` and starts both containers; the toolbox can join that network.

**Scaling with a load balancer** – [tutorial 07](tutorials/07-scaling.md)
   - Two backend replicas behind a Traefik proxy: round robin per request. Through the frontend it looks stuck on one instance – every page calls the backend twice (`/hello` and `/shopping-list`).
   - The service name `backend` resolves to both replicas, but name resolution is no load balancing – the proxy decides per request.

**Outlook: the PVL**
   - Think about a distributed application you would like to build. Next session: examples from last year's groups and suggestions to start with. You can start the PVL now.

### **Homework**

- Work through tutorials [03](tutorials/03-looking-inside-containers.md), [04](tutorials/04-container-networking.md), [06](tutorials/06-docker-compose.md) and [07](tutorials/07-scaling.md).
- Think about an idea for your PVL: what could be a distributed application or scenario?

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Explain why a container from a base image like `ubuntu` exits immediately, and how `-i`, `-t` and a command after the image name change that.
- Distinguish `docker run` from `docker exec` and use both to get a shell in a container.
- Explain the writable container layer and inspect it with `docker diff`.
- Compare `docker commit` with a Dockerfile and read `docker history`.
- Explain why `127.0.0.1` and container names do not work between containers on the default bridge, and connect containers with a user-defined network.
- Debug container connectivity with a separate toolbox container.
- Distinguish bind mounts from volumes and name use cases for both.
- Describe a multi-container application in a Compose file and start it with `docker compose up`.
- Explain why several instances of a service need a load balancer in front of them.

---

### **Student/Review Questions**

1. Why does `docker run ubuntu` exit right away? What changes with `docker run -it ubuntu bash`?
2. What do `-i` and `-t` do?
3. What is the difference between `docker run` and `docker exec`? Which one creates a new container?
4. You type `exit` in a shell opened with `docker run -it` and in one opened with `docker exec -it`. Why does the container stop in one case and keep running in the other?
5. You change a file inside a running container. Where is the change stored, and how can you see it? Does a second container from the same image see it?
6. Why is a Dockerfile better than `docker commit` for building images? What does `docker history` show in both cases?
7. What survives `docker stop` and `docker start`, and what does not?
8. A frontend container calls `http://127.0.0.1:8000` to reach a backend in another container. Why does this fail?
9. Why can containers on the default bridge network not reach each other by name, while on a user-defined network they can?
10. Why do slim images have no `ping` or `curl`, and how can you debug network problems anyway?
11. What is the difference between a bind mount and a volume? Give a use case for each.
12. Why can a Dockerfile declare a volume, but not a network?
13. What does `docker compose up` do that you would otherwise do by hand? Which network does it create?
14. What is a service in a Compose file, and how does it relate to containers?
15. Two backend instances are running. Why does the frontend need a load balancer in front of them?
16. Explain every switch in `docker run -d --rm --name web --network shop-net -p 8080:80 -e MODE=dev -v data:/data nginx`.

## 2026-Nov-20 Cloud-Native Theory: CAP, Conway's Law, 12-Factor Apps – and Scaling Live

No session on 27 Nov (Studienprojekt). The next session is on **4 Dec**.

### **Content Overview**

**Where we stand**
   - Two components in different frameworks (Flask, FastAPI), a load balancer added without changing either of them, several backend instances. Not there yet: resilience patterns such as rate limiting, and security.
   - Traefik is one of many entries in the [CNCF landscape](https://landscape.cncf.io) – open source, published as an official image, used here for a small part of what it can do.

**Service models: who manages what**
   - From traditional IT to IaaS, CaaS, PaaS and SaaS: the higher up the stack, the less you manage yourself – and the less freedom you have. CaaS is not in the NIST definition, but has become common: you build containers, the provider runs them.
   - To think about: where do AI coding assistants fit – software you consume, or a platform for building software?

**CAP theorem**
   - **Scale up** (a bigger machine) leaves the application unchanged, but has limits and remains a single point of failure. **Scale out** (more instances) has implications for the application: the instances have to agree on their state.
   - Formulated by Eric Brewer (around 2000, proven by Gilbert and Lynch in 2002): **C**onsistency, **A**vailability, **P**artition tolerance. In a distributed system, network partitions happen – so when the instances cannot reach each other, the system has to choose: stay consistent and refuse or delay answers, or stay available and possibly answer with outdated data.
   - Examples: a bank account – consistency first, transactions one after the other (CP). The internet's DNS – availability first, updates spread over time: *eventual consistency* (AP).
   - Brewer later joined Google and presented Kubernetes in 2014.

**Conway's Law**
   - "Any organization that designs a system will inevitably produce a design whose structure is a copy of the organization's communication structure." (Melvin Conway, 1968)
   - Communication paths grow with n(n−1)/2: 3 people – 3 paths, 6 – 15, 9 – 36. Hence small teams ("two-pizza teams") organized around business capabilities (shopping cart, recommendations, invoicing) instead of technical layers (UI, middleware, database) – one of the roots of microservices.

**Domain-Driven Design** – overview only
   - Finding the right boundaries for a service and a team: domain, bounded context, ubiquitous language.
   - Breaking up a monolith ("big ball of mud") step by step: cut out one context at a time and put an anti-corruption layer in between – as Amazon and Netflix did.

**Fallacies of distributed computing** – recap
   - The network is not reliable, latency is not zero, the network is not secure, … Each one needs an answer in the application: a controlled error state instead of a crash, timeouts and retries, security.

**12-factor apps**
   - Written down by Heroku, a PaaS provider: rules an application had to follow to run on its platform. They became general guidelines for cloud-native applications.
   - The factors, with examples from [`code/`](code/):
     - I *Codebase*, III *Config*: one repository for all environments; configuration such as `BACKEND_URL` comes from the environment (`-e`, `environment:` in Compose), never from the code.
     - II *Dependencies*: declared explicitly – `requirements.txt`, `pom.xml`, Gradle.
     - IV *Backing services*: databases and brokers attached through configuration.
     - V *Build, release, run*: build an artifact (an image), combine it with the configuration of an environment, run it.
     - VI *Processes*: stateless – the in-memory shopping list breaks this rule.
     - VII *Port binding*: FastAPI and Flask bring their own web server and listen on a port.
     - VIII *Concurrency*: scale each component on its own – one frontend, several backends.
     - IX *Disposability*: start fast, stop at any time ("cattle, not pets").
     - X *Dev/prod parity*, XI *Logs* as streams to stdout (`docker logs`), XII *Admin processes* in the repository, run through a pipeline.

**SOA, microservices, FaaS**
   - SOA made services smaller, but tied them to a central, vendor-specific enterprise service bus. Microservices are self-contained.
   - "Micro" is not a goal: every call between services goes over the network. Scope services well (DDD) – small changes and fast, frequent releases are the actual gain, and a well-built monolith can be delivered continuously, too.
   - Functions as a service (AWS Lambda and others): code only runs when it is invoked, you pay per execution, startup has to be fast.

**Live: scaling and state** – [tutorial 07](tutorials/07-scaling.md)
   - Compose files can build images, reference existing ones, or both – [tutorial 06, section 6](tutorials/06-docker-compose.md#6-build-or-image). The [tutorial scripts](tutorials/scripts/) run all steps of a tutorial; `prune-all.sh` resets Docker completely.
   - Round robin over two backends, scaling to three and down to one, crashing instances with `/kill` until the service is gone – and `restart: on-failure` bringing them back.
   - The state problem: an instance that restarts has an empty shopping list; four instances have four different lists. The instances do not share their state at all. Moving the state out of the instances into a database is the next step – and then the CAP question becomes real.
   - The REST slides were shared, but not covered in this session.

### **Homework**

- Repeat [tutorial 07](tutorials/07-scaling.md) with two terminals side by side: a request loop in one, scaling and crashing in the other.
- Take a piece of code you have written and check it against the twelve factors.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Distinguish scaling up from scaling out and name the implications of scaling out.
- Explain the CAP theorem and decide, for a given application, whether consistency or availability should win during a network partition.
- Explain eventual consistency with an example.
- State Conway's Law and explain why small, capability-oriented teams lead to smaller services.
- Place Domain-Driven Design and anti-corruption layers in the context of breaking up a monolith.
- Explain the twelve factors and check an application against them.
- Explain why in-memory state prevents scaling and safe restarts.
- Compare SOA, microservices and FaaS.

---

### **Student/Review Questions**

1. What is the difference between scaling up and scaling out? Which one has implications for the application, and why?
2. What do the three letters of CAP stand for? Why is partition tolerance not optional in a distributed system?
3. A bank account and the internet's DNS: which one favors consistency, which one availability? What does each one give up?
4. What is eventual consistency?
5. State Conway's Law. How many communication paths does a team of 8 people have?
6. Why did teams organized around technical layers (UI, middleware, database) lead to hard-to-change systems?
7. What is an anti-corruption layer used for when breaking up a monolith?
8. Which twelve factors did the shopping list application already follow, and which one does it violate?
9. Why should configuration such as a database URL be read from environment variables? What goes wrong if it is in the code?
10. What is the difference between the build, the release and the run stage?
11. Why should an application write its logs to stdout instead of a file inside the container?
12. What does disposability mean, and why does it require stateless processes?
13. What was the main weakness of SOA with an enterprise service bus?
14. Why is "the smaller the better" a misunderstanding of microservices?
15. How does FaaS differ from PaaS in the way the code is executed and billed?
16. Three backend instances keep their data in memory. A user adds an item and reads the list several times. What do they see? What happens when an instance crashes?
17. Look at this code from a 12-factor perspective. What would you change?

    ```python
    DATABASE_URL = "postgresql://admin:secret@10.0.0.12:5432/shop"
    cart = {}  # all carts of all users

    def add_item(user, item):
        cart.setdefault(user, []).append(item)
        with open("/var/log/shop.log", "a") as log:
            log.write(f"{user} added {item}\n")
    ```

## 2026-Dec-04 Review: CAP and the 12 Factors on the Code, a Database Backend, Starting the PVL

No new slides – a review of the last sessions on the code, then the PVL.

### **Content Overview**

**Organisation**
   - The tutorials are optional. They let you repeat what was shown in class at your own pace.
   - Relevant for the exam: the learning objectives and review questions of each session. There will be a preparation session before the exam. The exam date is not known yet – whoever hears it first, tells the others.
   - How to answer a code review question such as Nov-20, question 17: name what you see ("the database URL is hard-coded"), say whether it follows or breaks a factor, and what you would change ("inject it from the environment"). Naming the factor's number is not required.

**CAP, live on the shopping list**
   - One backend: consistent and available – until it is killed. Then availability drops from 100 % to 0.
   - Three in-memory backends: the restarted instance is empty, a new item lands on one instance only, and scaling down can remove exactly the instance that held it.
   - Options: a component that keeps the lists in sync – while it syncs, a request has to wait (no availability) or gets old data (no consistency). Or move the state out of the instances into a database, which becomes the single source of truth. The backend is then stateless like the frontend, and can be scaled, killed and restarted. The CAP question moves to the database.

**A second backend: Spring Boot** – [`code/backend-spring/`](code/backend-spring/)
   - Same REST API as the FastAPI backend, so the frontend stays unchanged: an entity `ShoppingItem`, a repository (one line for all CRUD operations), a controller per API, and `schema.sql` for the table.
   - Default: H2 in memory, inside each instance. With `SPRING_PROFILES_ACTIVE=postgres` the same image uses PostgreSQL; the profile only holds the URL, the credentials come from the environment. The switch happens in the `environment:` block of [`compose-spring.yaml`](code/compose-spring.yaml), not in the image.
   - With PostgreSQL behind three instances, every instance returns the same list, and the list survives restarts.
   - Python can do the same with a database URL from the environment (e.g. SQLAlchemy) – the language is not the point.

**Multi-stage builds**
   - Stage 1 has Maven and the JDK, downloads the dependencies and builds the jar. Stage 2 starts from a slim JRE image and copies only the jar. Build tools and sources do not end up in the final image.
   - The build runs in a defined environment instead of on someone's machine. It is only reproducible if the base image tags are pinned.
   - Interpreted languages such as Python do not need a compile stage.
   - Pitfall seen in class: with `build:` only, Compose builds an image only if it is missing. An older image with the same name (`shopping-backend`, from the FastAPI examples) was started instead. `docker compose up --build` forces a rebuild.

**Readiness**
   - Scaling down: almost no errors – Traefik stops routing to a container as soon as it is gone.
   - Scaling up: `Bad Gateway` for a few seconds. Traefik routes to a new container as soon as it runs, but the application inside needs time to be ready. A slow codespace makes this easy to see.
   - The fix is a health check: the load balancer only routes to instances that report ready. `depends_on` alone only waits for the process to start – `compose-spring.yaml` waits for the database with `pg_isready` and `condition: service_healthy`. [Tutorial 08](tutorials/08-rolling-update.md) does the same for the backend.

**The twelve factors on our code** – [`code/TWELVE-FACTOR.md`](code/TWELVE-FACTOR.md)
   - Each factor with the Python components, the Spring Boot backend, and Docker/Compose: what fulfils it, how to see it, and where the example falls short (e.g. frontend and backend share one repository – factor I says one codebase per app).
   - Factor II in an exam: "In Python, `requirements.txt`; in Java, `pom.xml`" – or whatever your PVL language uses.
   - It is also an example of what a PVL can look like: a repository with containerized components, a Compose file, and a README that says how to run it and where to look.

**PVL** – Prüfungsvorleistung, the prerequisite for the exam
   - Last year's requirements, likely to stay similar (a description for this semester will follow in this repository):
     - several services in independent containers, talking over a network protocol (HTTP/REST, gRPC, messaging, …)
     - a Dockerfile per service, one Compose file that starts the whole system with one command
     - at least one open source / CNCF technology, and what it adds to the system
     - a short README: what does it do, how to run it, where to look (ports!)
   - Teams of 1 to 4 – two work well. More people, more components. The exam asks about your PVL, so do your share.
   - Simple application logic is fine (last year's queue example squared numbers) – the focus is the system architecture, not the business logic. Generated code is fine if you can explain it.
   - Examples from last year:
     - distributed tracing with Jaeger across four Python services – one service no longer builds a year later
     - a persistent queue with Redis and a web UI: stop the consumer, items wait in the queue, start it again, they are processed – asynchronous communication decouples producer and consumer
     - a monitoring stack with Prometheus and Grafana
   - Lessons: push your images to a registry and reference them with `image:`, so the system still starts later. Avoid `latest` base images – they change underneath you. List the ports. A small architecture sketch helps. No student ID needed in the repository, only the link.
   - Topic areas: asynchronous communication (RabbitMQ, NATS, Kafka, scheduling), communication (REST vs. gRPC, …), caching and storage, observability, resilience and fault tolerance, chaos engineering, security – or your own idea, including AI integration. Last year: 12 communication, 8 observability, 5 security, 3 other.
   - Sign up in the spreadsheet in Moodle: topic, repository (if there is one yet), names. One row per team, don't overwrite other rows. Time to work on it until Christmas and over the break; the submission date is not known yet.

### **Homework**

- Enter your PVL topic and team in the spreadsheet in Moodle.
- Run [`compose-spring.yaml`](code/compose-spring.yaml) and go through [`code/TWELVE-FACTOR.md`](code/TWELVE-FACTOR.md) – kill an instance, scale up and down, check that the list stays the same.
- Optional: [tutorial 08](tutorials/08-rolling-update.md) – switch from the Python to the Spring Boot backend while it runs.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Explain, on the shopping list, why state inside the instances prevents scaling and safe restarts, and why moving it into a database helps.
- Explain why a component that syncs state between instances runs into the CAP trade-off.
- Switch an application between an embedded and an external database by configuration only, without rebuilding the image.
- Explain a multi-stage Dockerfile and why it produces smaller images.
- Explain when Compose builds an image and when it uses an existing one.
- Explain the difference between a process that has started and an application that is ready, and how health checks solve it.
- Find the twelve factors in a given code base and explain where it falls short.
- Describe the requirements for the PVL and choose a topic.

---

### **Student/Review Questions**

1. One backend instance holds the shopping list in memory. It is killed. What happens to availability? What happens to the data?
2. Three instances each keep their own list in memory. You add an item and then read the list several times. What do you see?
3. Why would a component that syncs the lists between instances run into the CAP trade-off?
4. What changes when the state moves into a database? Which component has to deal with CAP then?
5. How does the Spring Boot backend switch from H2 to PostgreSQL? Why is that a twelve-factor property?
6. Why is it risky to run the tests against an in-memory database and production against PostgreSQL? Which factor is it about?
7. Explain the two stages of the Spring Boot Dockerfile. What ends up in the final image, and what does not?
8. Why does a Python application usually not need a multi-stage build?
9. A Compose service has only `build:`. When does `docker compose up` build the image, and when does it not? How do you force a rebuild?
10. After scaling up, the client gets `Bad Gateway` for a few seconds; after scaling down, it does not. Explain both.
11. What does `depends_on` wait for, and what does `condition: service_healthy` add?
12. Why should a PVL push its images to a registry and avoid `latest` base images?
13. Name three requirements for the PVL.

## 2026-Dec-11 Observability: Signals, the OpenTelemetry Agent, Jaeger and Distributed Tracing

No new slides – a sketch, and the tutorials [10 – Observability](tutorials/10-observability.md) and [11 – Metrics](tutorials/11-metrics.md) live in a codespace.

![Observability: detection to root cause, agents, collector and monitoring server](sketches/2026-12-11_observability-agents-and-collector.excalidraw.png)

### **Content Overview**

**Where we are, and what comes next**
   - With networks, volumes, Compose, load balancing and a database you now have the means to build a system on your own. Two big topics remain: Kubernetes and observability.
   - Observability first, because it wraps up what we already did and helps to see it. Kubernetes starts with the fundamentals in the next session and ends in January. It is not mandatory for the PVL, but relevant for the exam.
   - The point of doing it by hand first: you see how much effort a system needs once you add load balancing, replacing a version while it runs, or monitoring – and why a platform that brings these out of the box is worth something.

**How do you know that a system runs well?**
   - Collected in class: tests, logs, bugs, errors, a usability that does not match what you expect, wrong design or requirements, a service that takes far too long, resource consumption.
   - These fall into a flow from left to right: **detection** (response time, error response, mismatching usability) → **isolate** (where is it bad?) → **diagnose** (logs, metrics, traces) → **root cause analysis**.
   - If the end user detects the problem, the damage is done. Testers and observers should find it first – or monitoring should, before anyone notices (a memory leak shows as growing memory long before the application breaks).
   - Logs depend on how well the developers logged. The response time you can measure from the outside, and so is the resource consumption of any process.
   - Distributed systems make isolation harder: the logs of five components with clocks that may differ. Isolating by measuring at several places – the frontend, the proxy, the backend, the database – tells you which component is the problem: slow at the frontend and at the proxy, but fast at the backend → look in between; slow already at the backend → the frontend is not the problem.

**OpenTelemetry**
   - An open standard for telemetry (CNCF): APIs, SDKs, agents and a collector. It was formed by merging two projects (OpenTracing and OpenCensus), so it goes towards one standard instead of one more tool.
   - Signals: **logs**, **metrics**, **traces**. Baggage is a fourth item in the documentation; we skipped it.
   - **Auto-instrumentation**: an agent plugs into the application without changes to the source code. Java and Python are first-class citizens; there are contributions for nearly every language.
   - Architecture (see sketch): an **agent** at every component → a **collector**, independent of the backend → a **monitoring server** that stores the data and shows dashboards to testers and observers.
   - Configuration is by environment variables: the service name, and where each of the three signals goes.
   - A free Linux Foundation class, "Getting Started with OpenTelemetry", is where this walkthrough comes from (half a day to a day).

**Tutorial 10 – live**
   - The Spring Boot backend as a plain process, without a container and without the database (H2 in memory). The agent is one jar, added with `-javaagent:` – the code stays untouched. First output: the console. All three signals appear, but cryptic.
   - Jaeger (version 2) in a container: UI on 16686, OTLP on 4317 and 4318. Jaeger 2 is built on the OpenTelemetry Collector, so one container is enough. Pointing the agent at `localhost:4318` is the only change.
   - In Jaeger: the service `backend`, a trace per request – `CREATE TABLE` at startup, `GET` of the shopping list, `POST` with about ten spans (the repository checks if the item exists, then inserts). Request path, port, thread, durations: all there, without a line of tracing code.
   - Jaeger takes traces only. If the other two signals are not switched off, the log fills with warnings – set the metrics and logs exporter to `none`.
   - Into the image: the Dockerfile gets an `ADD` for the agent and an `ENV JAVA_TOOL_OPTIONS`; the `CMD` stays. In a container, `localhost` is not Jaeger any more – both containers need a network, and the endpoint becomes the container name.
   - The Python frontend: no change to the code, but `pip install` of the OpenTelemetry packages and a different start command (`opentelemetry-instrument`). Less transparent than Java, because Python has no agent mechanism like the JVM – every language differs.
   - Everything in one Compose file (frontend, backend, database, Jaeger – no load balancer): the traces of both services appear **in one trace**. Nobody told Jaeger that the frontend calls the backend; the trace context travels with the request. That is distributed tracing.
   - When the frontend ran before the backend was ready, the failed call showed as an error in the trace, with the exception details attached.
   - Frontend and backend see the same action differently: the browser only sends `GET` and `POST`, the backend gets `PUT` and `DELETE`.
   - `/crash` on the backend (port 8000 had to be published for it) → the trace shows the exception and the stack trace.
   - Tracing does not replace logging, but it tells you where to turn logging up – instead of switching it on everywhere.

**Tutorial 11 – outlook**
   - The same system with an external **OpenTelemetry Collector**, Jaeger for the traces, **Prometheus** for the metrics and **Grafana** for the dashboards. A collector in between is needed as soon as the data goes to more than one backend.
   - Not run in class. Maybe next week.

### **Homework**

- Run [tutorial 10](tutorials/10-observability.md) in your own codespace, step by step.
- Optional: [tutorial 11](tutorials/11-metrics.md) (draft) – metrics with the Collector, Prometheus and Grafana.
- If you want observability for your PVL: `code/compose-otel.yaml` and the two `Dockerfile.otel` files are a starting point.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Describe the way from detecting a problem to its root cause, and why a distributed system makes isolating it harder.
- Name the three signals – logs, metrics, traces – and what each is good for.
- Explain the roles of agent, collector and monitoring server in an OpenTelemetry setup.
- Explain what auto-instrumentation means and why the application code does not change.
- Configure an OpenTelemetry agent with environment variables and point it at Jaeger.
- Add the agent to a Docker image, and explain why the endpoint differs between a local process and a container.
- Explain what a distributed trace is and how it connects several services.

---

### **Student/Review Questions**

1. Name four things that tell you that a system does not run well – without looking into the code.
2. Why is it a problem if the end users are the first to detect a failure?
3. Put these steps in order: root cause analysis, detection, diagnose, isolate. What do you do in each?
4. A distributed shop is slow. Measuring at the frontend and at the proxy shows the same delay. What does that tell you? And if the proxy is fast?
5. What are logs, metrics and traces? Which one would you look at first for a memory leak, and which for a slow request?
6. What does OpenTelemetry standardize, and what does it not provide itself?
7. What is the job of an agent, of a collector, of the monitoring server?
8. What is auto-instrumentation? Why did the Java source code not change, and what did change for the Python frontend?
9. How is the OpenTelemetry agent configured, and which settings did we use for the backend?
10. Why is `localhost:4318` the right endpoint for a local process and wrong in a container? What is right instead?
11. Why do you see warnings if the agent sends metrics and logs to Jaeger? How do you stop them?
12. A trace shows spans of the frontend and of the backend. How does the backend know which trace it belongs to?
13. A trace has an error span. What can you find out from it, and what do you still need the logs for?

## 2026-Dec-18 Why Kubernetes: Borg, Orchestration, Cluster Architecture, Pods, Deployments and Services

The first quarter of an hour was recorded in Zoom (the PVL demo, `…_0-pvl-demo-ai-flashcards`); the rest in Teams (the course moved from Zoom). Slides in the shared folder: the Kubernetes deck, shown in part 2. No new sketch – part 1 reused the whiteboard of the shopping-list system.

### **Content Overview**

**Before the session (Zoom): a PVL demo**
   - One team presented its PVL live: a flashcard generator with a local LLM (Ollama), frontend and backend in Python, four services in one Compose file, tracing with Jaeger. The trace showed one call into the model taking about 40 s – a real use of observability. Marked as passed.
   - Used as a reference for the other teams: a short architecture overview on the first page of the README (components, what they do, ports, how to run and configure), and images pushed to a registry next to `build:`. Written down in [PVL.md](PVL.md#a-student-example-2026-dec-18). The other PVLs are looked at over the break.

**Where we are**
   - Covered so far: Docker, microservices, cloud infrastructure, observability, the theory of designing distributed systems (patterns, CAP, 12 factors). Today: the same design aspects, but built into a platform instead of built by hand.
   - The hard part of Kubernetes is to see why it exists. If you do not see the problem, the solution looks like a pile of vocabulary – so the session starts with what we did with containers and where that stops.
   - Poll in class: nobody had used Kubernetes, one person had heard of it.

**What we did by hand, and where Docker stops**
   - Containers run on a container runtime, built from three kernel features: chroot, cgroups and namespaces. Docker made them easy to use.
   - What worked: portable images, several containers on a network, different runtimes side by side, scaling with Compose, a load balancer (Traefik) in front, a rolling update, observability.
   - What we had to do ourselves: restart a broken instance, avoid port conflicts, put the load balancer in and configure it, replace a version without downtime, secure it. Without that, you are not only the application owner, you maintain a platform.
   - The limit: the runtime, the file system and the network of a container belong to **one machine**. A container in Europe and one in the US cannot be part of the same runtime. Mission-critical software cannot depend on one machine.

**Where Kubernetes comes from**
   - Google had that problem first and ran its software in containers long before Docker – cgroups in the Linux kernel came from Google. Its internal cluster manager was **Borg** (2003). Anyone who used Gmail, Maps or Search has used containers.
   - Docker (2013) triggered the container hype, and everyone then hit the same limit. Red Hat, Pivotal, Mesosphere and others started to build a "Docker for many machines" from scratch.
   - Google released its own system as open source, rewritten from scratch, with the cloud market in mind: a vendor-neutral standard that was a counterweight to the early lead of AWS. Kubernetes 1.0 went to the CNCF in 2015.
   - The name: Greek for helmsman or pilot – like the whale carrying containers, a ship metaphor. The internal project name was "Project Seven" (after Seven of Nine, the Borg who is a better Borg); the logo has seven spokes. Not an exam topic.
   - Docker Swarm, Cloud Foundry and similar systems lost relevance. OpenShift threw away its own first scheduler and engine and rebuilt on Kubernetes.
   - Kubernetes is a distributed container runtime across several machines with scaling, load balancing, failover, roll forward and roll back built in. The containers are the same as with Docker (OCI images). Two sides: operating the cluster, and running applications on it – we focus on the second.

**Why orchestration? Declarative and desired state**
   - What breaks without it: failure recovery, placement, service discovery (a DNS name can be given once), scaling, configuration drift, rolling updates.
   - An orchestrator keeps things alive, places them, scales, routes traffic, rolls forward and back – and holds one **source of truth** instead of configuration in many places.
   - **Imperative**: "start three containers" – once, with no control of the result. **Declarative**: "I wish three instances are running" – a persistent wish list (desired state), and a control loop compares it with reality, again and again. Compose with `restart` comes close, but not nearly as far.
   - A container image is the entry ticket: nothing gets built during the deployment, the image has to be in a registry before.
   - In the NIST model (no containers then) Kubernetes sits between IaaS and PaaS: the flexibility of the first, the simplicity of the second – partly marketing. It is not simple.

**Cluster architecture**
   - A **cluster** holds several container daemons together and makes them look like one. It has one kind of special node, the **control plane** ("the brain"; no application containers run there) and **worker nodes** ("do the work").
   - Control plane: **API server** (the entrance, REST, everything goes through it), **etcd** (state, the wish list), **controller manager** (the watchdog: compares desired and observed state), **scheduler** (picks the node for a new pod).
   - Worker node: **container runtime**, **kubelet** (receives instructions from the control plane, runs the workload), **kube-proxy** (network connectivity). As of the deck: the runtime is not Docker any more (containerd or CRI-O); images built with Docker still run.
   - The loop in action: scale from 2 to 4 backends → desired state in etcd changes → the controller manager sees 2 ≠ 4 → the scheduler looks for room. If no node has room, the state stays unfulfilled and Kubernetes keeps trying – when something is scaled down or a node is added, it happens by itself. Take all nodes away: the wish list stays, and everything comes back when nodes return.
   - Some control plane components run as containers themselves – Kubernetes uses its own mechanism for itself.

**API objects – the vocabulary**
   - **Pod**: the smallest unit of deployment and scheduling, usually one container. Several containers in a pod share network (`localhost`) and storage, and always run on the same node – for tightly coupled helpers (a proxy, a sidecar), not as a way to put frontend, backend and database together.
   - Why not all three in one pod (answer from the class, extended): one failing part takes the unit with it; the pod scales as a whole – you would get as many databases as frontends, and distributed state again; it breaks the 12-factor idea of independent processes.
   - Pods are mortal (disposability, factor IX): node failure, eviction, rolling update. You never deploy bare pods.
   - **Deployment** (one per application component: frontend, backend, database) and **ReplicaSet** (created by the deployment; "three instances of this pod"). Only separate deployments can be scaled and updated individually. Replicas are spread over different nodes for failover.
   - Everything is described in **YAML** (`kind: Deployment`, image, replicas) and handed to the cluster with `kubectl apply`; the CLI is `kubectl`. Declarative: you describe objects, not steps.
   - **Service**: a pod IP lives only as long as the pod, so a frontend cannot rely on it. A service is a stable name (cluster DNS) and one address in front of a moving set of pods, and it load-balances – what we built with Traefik. Pods are found by **labels**: the service has a selector, and routes to all running pods with that label, even when they are scaled or rescheduled.
   - Service types: **ClusterIP** (inside the cluster only – backend and database), **NodePort** (outside, via `<NodeIP>:<NodePort>`, when you control the nodes), **LoadBalancer** (a load balancer at the cloud provider, for managed clusters).
   - **Job** and **CronJob**: tasks with an end (a database update, clearing a directory), once or recurring ("every day at 8, back up").
   - **Namespace**: isolates groups of resources in a cluster; names are unique inside one. Not the Linux namespaces from the container lecture, but a similar idea. In trainings: one cluster, one namespace per participant.

**Desired state – what happens when something fails**
   - A pod crashes: the controller manager sees three desired, two observed, and the scheduler places a new one. The answer expected in the exam: replica set → desired state in etcd → controller manager notices the mismatch → scheduler picks a node → kubelet starts it.
   - A node is lost: the same loop, with fewer nodes. Both pods end up on the remaining node. Kubernetes cannot restart or repair the node (it does not own the infrastructure); an operator or the cloud provider has to. With a managed cluster (AKS, EKS, GKE) the provider replaces the node.
   - The lost node comes back: **nothing happens**. The desired state is fulfilled, so the controller manager does not act, and healthy workloads are not killed just to balance. A workaround: temporarily scale up (new pods go to the empty node), then down; or a job that triggers it. Nodes join and leave a cluster by configuration, not by themselves.
   - Where the nodes run does not matter: hardware, VMs on one machine, VMs on several – as long as they share a network and the latency is acceptable.

**Not covered yet**
   - The rest of the deck (a Spring app with Postgres as deployment YAMLs, the end-to-end path of a request, trade-offs and resilience practices such as probes and `NetworkPolicy`) was not shown; the next session continues with `kubectl`, an environment and live work. Not in this session: ConfigMaps, Secrets, volumes, Ingress.

### **Homework**

- Read the Kubernetes slides once over the break, and try the review questions.

---

### **Learning Objectives**

By the end of this lecture, students will be able to:
- Explain what one machine limits in Docker, and why that matters for mission-critical systems.
- Describe where Kubernetes comes from (Borg, open source, CNCF) and what an orchestrator adds over Compose and a hand-made load balancer.
- Explain the difference between imperative and declarative, and what a desired state and a control loop are.
- Name the components of the control plane and of a worker node, and what each does.
- Walk through what happens when a pod or a node fails, and why nothing happens when the node comes back.
- Explain pods, ReplicaSets, Deployments, Services (with labels and the three types), Jobs, CronJobs and Namespaces, and when to use which.
- Explain why a database and a frontend do not belong into one pod, and when several containers in a pod make sense.

---

### **Student/Review Questions**

1. Which three Linux features make a container? What does Docker add?
2. Name five things you had to do by hand with Docker and Compose in this course that an orchestrator does for you.
3. What limit of a single-machine container runtime made Google build Borg?
4. What is the difference between an imperative and a declarative approach? Give an example from Docker and one from Kubernetes.
5. What is a desired state, and who compares it with what?
6. What do the API server, etcd, the controller manager and the scheduler do? Which of them stores state?
7. What do kubelet, kube-proxy and the container runtime do on a worker node?
8. Why does no application container run on the control plane? (And is that fully true?)
9. You scale a deployment from 2 to 4 replicas, but the cluster is full. What happens, and what changes it?
10. What is a pod? Why is "one container per pod" the best practice, and when are several containers in a pod justified?
11. Why would you not run the frontend, the backend and the database in one pod? Give two reasons.
12. What is the relation between a Deployment, a ReplicaSet and a pod? Why one deployment per application component?
13. Why can you not rely on a pod's IP address? What does a Service give you instead, and how does it know which pods to send traffic to?
14. When do you use ClusterIP, NodePort and LoadBalancer?
15. What is the difference between a Job and a CronJob, and between a Kubernetes namespace and a Linux namespace?
16. A pod crashes. Explain in Kubernetes terms what happens until a new one runs.
17. A worker node fails. What happens to its pods, and who is responsible for the node itself?
18. The failed node comes back. Does Kubernetes move pods back to it? Why not?
19. Why does a Kubernetes deployment need the image to be in a registry beforehand, and why does `build:` from Compose not exist there?
