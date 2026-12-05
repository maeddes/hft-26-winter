
## Simple REST API

The FastAPI application exposes `/hello` (which includes the server hostname),
`/crash` (which raises a simulated server error), `/kill` (which ends the
process with exit code 1), and CRUD endpoints for a
shopping list. Each item has a `name` used as its ID and a non-negative integer
`amount`. The list is held in memory and is reset when the application restarts.

Run these commands from the repository root to start the backend in a Codespace:

```bash
cd code/backend-fastapi
python -m pip install -r requirements.txt
uvicorn main:app --reload --host 0.0.0.0 --port 8000
```

Open port 8000 in the Codespaces Ports tab, then visit `/docs` for interactive
API documentation. The collection endpoints are `GET` and `POST` `/shopping-list`;
individual items use `GET`, `PUT`, and `DELETE` `/shopping-list/{name}`.

To run the Flask web UI locally, open another terminal from the repository root:

```bash
cd code/frontend-flask
python -m pip install -r requirements.txt
BACKEND_URL=http://127.0.0.1:8000 python app.py
```

Open port 5000 in the Codespaces Ports tab. Set `BACKEND_URL` to the backend's
reachable URL if it is running elsewhere.

To run both services as containers, run these commands from the repository root
to build and start them on a shared Docker network. Each service folder has its
own `Dockerfile`, and the folder is the build context:

```bash
docker network create shopping-demo
docker build -t shopping-list-backend code/backend-fastapi
docker run -d --name shopping-backend --network shopping-demo shopping-list-backend
docker build -t shopping-list-frontend code/frontend-flask
docker run --rm --name shopping-frontend --network shopping-demo \
  -e BACKEND_URL=http://shopping-backend:8000 -p 5000:5000 shopping-list-frontend
```

Open port 5000 for the web UI. The UI supports adding, updating, and deleting
items, and its “Check backend” link displays the backend hostname.

## Spring Boot backend

`backend-spring/` is the same backend in Java with Spring Boot: the same
endpoints, the same JSON, port 8000. It can replace the FastAPI backend behind
the frontend and the load balancer without changing either of them. `/hello`
also returns the database it uses.

The items are stored through JPA in a database. Which one is a matter of
configuration (factor III), not of code – both drivers are in the image:

- **Default: H2 in memory.** The database lives inside the process. The
  instance is stateful, just like the FastAPI backend: the list is gone after a
  restart, and every instance has its own list.
- **PostgreSQL** with the profile `postgres`. It only sets the URL
  (`jdbc:postgresql://db:5432/shopping`); username and password come from the
  environment:

```bash
docker network create shopping-db
docker run -d --name db --network shopping-db \
  -e POSTGRES_DB=shopping -e POSTGRES_USER=shopping -e POSTGRES_PASSWORD=shopping \
  postgres:18
docker build -t shopping-backend-spring code/backend-spring
docker run -d --name backend-spring --network shopping-db -p 8000:8000 \
  -e SPRING_PROFILES_ACTIVE=postgres \
  -e SPRING_DATASOURCE_USERNAME=shopping \
  -e SPRING_DATASOURCE_PASSWORD=shopping \
  shopping-backend-spring
```

Without the `-e` lines the same image runs with H2. The defaults are in
`src/main/resources/application.properties`, the profile in
`application-postgres.properties`. Spring maps every environment variable to a
property – `SPRING_DATASOURCE_URL` would point the profile to another database
server. The table is created from `schema.sql` at startup.

The `Dockerfile` has two stages: Maven builds the jar, the final image only
contains the Java runtime and the jar. No local Java or Maven is needed.

`compose-spring.yaml` is `compose-lb.yaml` with this backend, a PostgreSQL
database and `restart: on-failure` – same ports, same project name. The backend
image has its own name, `shopping-backend-spring`, and `pull_policy: build`:
without the name it would be `shopping-backend`, like the FastAPI image, and
Compose would start whichever of the two already exists.

```bash
docker compose -f compose-spring.yaml up -d
docker compose -f compose-spring.yaml up -d --scale backend=4
```

All instances show the same list, a killed instance comes back with it, and
the data is in the volume `db-data`, so it also survives `docker compose down`
(`down -v` removes it). Set `SPRING_PROFILES_ACTIVE: default` and every
instance has its own list in H2 again.

`compose-rolling.yaml` runs both backends side by side behind Traefik – the
Python one with two instances, the Spring Boot one with none. Scaling one up
and the other down replaces the backend while it runs: a rolling update, see
[tutorial 08](../tutorials/08-rolling-update.md).

[TWELVE-FACTOR.md](TWELVE-FACTOR.md) goes through the twelve factors on this
setup – in the Python code, the Spring Boot code and the Docker / Compose
files, with commands to see each one and where the example falls short.

## Toolbox

`toolbox/` is a small image (about 28 MB) with `bash`, `curl`, `ping`,
`nslookup`, `dig` and `nc` – for looking around in a Docker network. The
application images are slim and contain none of these tools on purpose.

```bash
docker build -t toolbox code/toolbox
docker run -it --rm --network <network> toolbox
```

## Docker Compose

From this folder, `compose.yaml` starts the same setup with one command –
backend and frontend on a shared network, only the frontend published:

```bash
docker compose up -d
```

`compose-lb.yaml` puts a Traefik load balancer between the frontend and two
backend instances (proxy on port 8000, dashboard on port 8080):

```bash
docker compose -f compose-lb.yaml up -d --scale backend=3
```

`compose.yaml` and `compose-lb.yaml` only have `build:` – Compose builds the
images from the service folders. Two variants show the other ways:

- `compose-image.yaml` – only `image:` (`shopping-backend:v1`, …): nothing is
  built, the images must exist locally or in a registry
- `compose-build-image.yaml` – `build:` and `image:`: Compose tries to pull
  `…:v2`, builds it if that fails, and tags the result with that name

All files use the project name `shopping`. Stop with `docker compose down` (add
`-f <file>` for the other files).

## Build context demo

The files `Dockerfile-backend` and `Dockerfile-frontend` in this folder show that the Dockerfile and the build context are independent:
`-f` names the Dockerfile, the last argument is the context, and `COPY` only
sees files inside the context.

```bash
docker build -f code/Dockerfile-backend -t shopping-list-backend code/backend-fastapi
docker build -f code/Dockerfile-frontend -t shopping-list-frontend code
```

The backend variant uses the service folder as context; the frontend variant
uses `code/` and therefore needs `COPY frontend-flask/...`. Compare it with
`frontend-flask/Dockerfile`. For everyday use, prefer the `Dockerfile` inside
each service folder.
