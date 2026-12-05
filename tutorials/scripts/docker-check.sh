#!/usr/bin/env bash
# Checks whether Docker works – daemon, disk, pull, build, networks, ports –
# and says what to do if something fails. Changes nothing except a few test
# objects named docker-check-*, which it removes again.
#
#   tutorials/scripts/docker-check.sh            run the checks
#   tutorials/scripts/docker-check.sh --restart  codespace only: restart the
#                                                Docker daemon, then run the checks
#
# Restarting stops all running containers. Images, volumes and build cache stay.
# What to do when a check fails: tutorials/docker-troubleshooting.md

set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."

if [ -t 1 ]; then
  BOLD=$'\e[1m'; DIM=$'\e[2m'; GREEN=$'\e[32m'; YELLOW=$'\e[33m'; RED=$'\e[31m'; RESET=$'\e[0m'
else
  BOLD=""; DIM=""; GREEN=""; YELLOW=""; RED=""; RESET=""
fi

failed=0
ok()   { printf '%s  ok%s    %s\n' "$GREEN" "$RESET" "$1"; }
warn() { printf '%s  warn%s  %s\n' "$YELLOW" "$RESET" "$1"; }
fail() { printf '%s  FAIL%s  %s\n' "$RED" "$RESET" "$1"; failed=$((failed + 1)); }
hint() { printf '%s        → %s%s\n' "$DIM" "$1" "$RESET"; }
step() { printf '\n%s%s%s\n' "$BOLD" "$1" "$RESET"; }

NAME=docker-check
PORT=${CHECK_PORT:-18999}
INIT=/usr/local/share/docker-init.sh

cleanup() {
  docker rm -f $NAME-server $NAME-web >/dev/null 2>&1
  docker network rm $NAME-net >/dev/null 2>&1
  docker rmi $NAME-image >/dev/null 2>&1
}

restart_daemon() {
  if [ ! -x "$INIT" ]; then
    echo "No $INIT – this is not a codespace with Docker-in-Docker."
    echo "On your own machine: restart Docker Desktop (or: sudo systemctl restart docker)."
    exit 1
  fi
  step "Restarting the Docker daemon"
  echo "  stopping dockerd and containerd – running containers stop, too"
  sudo pkill dockerd
  sudo pkill containerd
  for _ in $(seq 1 20); do
    pgrep -x dockerd >/dev/null || pgrep -x containerd >/dev/null || break
    sleep 1
  done
  echo "  starting again with $INIT"
  "$INIT" >/dev/null 2>&1
  if docker info >/dev/null 2>&1; then
    echo "  daemon is back"
  else
    echo "  daemon did not come back – see /tmp/dockerd.log and /tmp/containerd.log"
    exit 1
  fi
}

[ "${1:-}" = "--restart" ] && restart_daemon

# ---------------------------------------------------------------------------
step "1. Daemon"
if ! command -v docker >/dev/null; then
  fail "no docker command"
  exit 1
fi
if docker info >/dev/null 2>&1; then
  ok "daemon answers ($(docker version --format 'server {{.Server.Version}}' 2>/dev/null))"
else
  fail "daemon does not answer"
  if [ -x "$INIT" ]; then
    hint "restart it: $0 --restart"
  else
    hint "start or restart Docker Desktop"
  fi
  exit 1
fi
trap cleanup EXIT
cleanup

# ---------------------------------------------------------------------------
step "2. Disk"
root=$(docker info --format '{{.DockerRootDir}}' 2>/dev/null)
for dir in "$root" "$PWD"; do
  [ -n "$dir" ] || continue
  use=$(df -P "$dir" 2>/dev/null | awk 'NR == 2 { sub("%", "", $5); print $5 }')
  [ -n "$use" ] || continue
  free=$(df -Ph "$dir" | awk 'NR == 2 { print $4 }')
  if [ "$use" -ge 95 ]; then
    fail "$dir: ${use}% used, $free free"
    hint "a full disk breaks builds and can corrupt the build cache – see docker system df below"
  elif [ "$use" -ge 85 ]; then
    warn "$dir: ${use}% used, $free free"
  else
    ok "$dir: ${use}% used, $free free"
  fi
done
docker system df | sed 's/^/        /'

# ---------------------------------------------------------------------------
step "3. Pull and run"
if docker pull -q alpine >/dev/null 2>&1; then
  ok "pulled alpine"
else
  fail "cannot pull alpine"
  hint "no internet for the daemon, or the Docker Hub pull limit – try: docker login"
fi
if out=$(docker run --rm alpine echo hello 2>&1) && [ "$out" = "hello" ]; then
  ok "ran a container"
else
  fail "cannot run a container: $out"
fi

# ---------------------------------------------------------------------------
step "4. Build"
dockerfile=$'FROM alpine\nRUN echo built > /built'
if printf '%s\n' "$dockerfile" | docker build -q -t $NAME-image - >/dev/null 2>/tmp/$NAME-build.log; then
  ok "built an image"
  if printf '%s\n' "$dockerfile" | docker build -q -t $NAME-image - >/dev/null 2>>/tmp/$NAME-build.log; then
    ok "built it again from the cache"
  else
    fail "the cached rebuild failed"
  fi
else
  fail "cannot build"
fi
if grep -q -i -E 'snapshot|failed to solve|failed to prepare' /tmp/$NAME-build.log 2>/dev/null; then
  sed 's/^/        /' /tmp/$NAME-build.log | tail -3
  hint "broken build cache: docker builder prune -af"
fi
rm -f /tmp/$NAME-build.log

# ---------------------------------------------------------------------------
step "5. Networks"
docker network create $NAME-net >/dev/null
docker run -d --name $NAME-server --network $NAME-net alpine \
  sh -c 'while true; do echo pong | nc -l -p 8080; done' >/dev/null
sleep 1
if out=$(docker run --rm --network $NAME-net alpine sh -c 'nc -w 3 docker-check-server 8080 </dev/null' 2>&1) && [ "$out" = "pong" ]; then
  ok "container to container by name"
else
  fail "container to container by name: ${out:-no answer}"
  hint "names resolve but nothing gets through? Broken packet filter in the daemon – restart it"
fi
if docker run --rm alpine wget -q -T 5 -O /dev/null http://example.com 2>/dev/null; then
  ok "container to the internet"
else
  fail "container to the internet"
  hint "pull works but containers have no internet? Restart the daemon"
fi

# ---------------------------------------------------------------------------
step "6. Published port"
if docker run -d --name $NAME-web -p "$PORT:8080" alpine \
     sh -c 'while true; do echo pong | nc -l -p 8080; done' >/dev/null 2>&1; then
  sleep 1
  if [ "$(bash -c "exec 3<>/dev/tcp/localhost/$PORT && read -r -t 5 line <&3 && echo \$line" 2>/dev/null)" = "pong" ]; then
    ok "host to container on localhost:$PORT"
  else
    fail "host to container on localhost:$PORT"
  fi
else
  warn "port $PORT is taken – try CHECK_PORT=<other port> $0"
fi

# ---------------------------------------------------------------------------
step "7. What is there"
running=$(docker ps --format '{{.Names}}' | grep -v "^$NAME" | wc -l | tr -d ' ')
echo "        running containers: $running"
docker ps --format '        {{.Names}}  {{.Image}}  {{.Ports}}' | grep -v "$NAME" | head -15
if [ -n "$(docker images -q --filter reference='shopping*')" ]; then
  echo "        shopping images – Compose names them <project>-<service>, an existing one is reused:"
  docker images --filter reference='shopping*' --format '        {{.Repository}}:{{.Tag}}  {{.ID}}  {{.CreatedSince}}'
fi

# ---------------------------------------------------------------------------
step "Result"
if [ "$failed" -eq 0 ]; then
  printf '%s  Docker works.%s\n' "$GREEN" "$RESET"
else
  printf '%s  %d check(s) failed.%s What to do: tutorials/docker-troubleshooting.md\n' "$RED" "$failed" "$RESET"
  exit 1
fi
