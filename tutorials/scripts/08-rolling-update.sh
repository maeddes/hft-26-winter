#!/usr/bin/env bash
# Runs all steps of tutorials/08-rolling-update.md.
# The request loop of the second terminal runs in the background; after every
# step the script prints what the loop got since the step before.
# The edit of compose-rolling.yaml in section 8 is replayed with an override
# file – the file in the repository stays unchanged.
#
#   tutorials/scripts/08-rolling-update.sh                     all at once
#   PAUSE=1 tutorials/scripts/08-rolling-update.sh             one command at a time
#   FRONTEND_PORT=5001 tutorials/scripts/08-rolling-update.sh  on a Mac (port 5000 is AirPlay)
#   DASHBOARD_PORT=8081 tutorials/scripts/08-rolling-update.sh if port 8080 is taken
#   tutorials/scripts/08-cleanup.sh                            removes everything again

source "$(dirname "$0")/lib.sh"

FP=${FRONTEND_PORT:-5000}
DP=${DASHBOARD_PORT:-8080}
TMP=$(mktemp -d)
LOOP_PID=""
trap '[ -n "$LOOP_PID" ] && kill "$LOOP_PID" 2>/dev/null; rm -rf "$TMP"' EXIT
F="-f compose-rolling.yaml"
if [ "$FP" != "5000" ]; then
  printf 'services:\n  frontend:\n    ports: !override\n      - "%s:5000"\n' "$FP" > "$TMP/port.yaml"
  F="$F -f $TMP/port.yaml"
  say "Frontend on port $FP via $TMP/port.yaml"
fi
if [ "$DP" != "8080" ]; then
  printf 'services:\n  proxy:\n    ports: !override\n      - "8000:80"\n      - "%s:8080"\n' "$DP" > "$TMP/dashboard.yaml"
  F="$F -f $TMP/dashboard.yaml"
  say "Traefik dashboard on port $DP via $TMP/dashboard.yaml"
fi

LOG="$TMP/loop.log"
SEEN=0
loop_output() {
  sleep "${1:-3}"
  local now
  now=$(wc -l < "$LOG")
  printf '%s  loop (second terminal):%s\n' "$DIM" "$RESET"
  sed -n "$((SEEN + 1)),${now}p" "$LOG" | sed 's/^/    /'
  SEEN=$now
}
errors_since() {
  local from=$1 n
  n=$(tail -n +"$((from + 1))" "$LOG" | grep -vc 'Good Morning' || true)
  say "Requests without an answer from a backend since then: $n"
}
wait_healthy_proxy() {
  for _ in $(seq 60); do
    [ "$(curl -s -o /dev/null -w '%{http_code}' localhost:8000/hello)" = 200 ] && return
    sleep 1
  done
}

step "2. The Spring Boot backend"
show 'cd code'
cd code
run 'git ls-files backend-spring'

step "3. The multi-stage build"
run 'cat backend-spring/Dockerfile'
run 'docker build -t shopping-backend-spring backend-spring'
run 'docker images shopping-backend-spring'
run 'docker history shopping-backend-spring | head -6'
say "Build again – everything comes from the cache (number of CACHED steps):"
run "docker build --progress=plain -t shopping-backend-spring backend-spring 2>&1 | grep -c CACHED"

step "3.1 Run it on its own"
run 'docker run -d --name spring-test -p 8001:8000 shopping-backend-spring'
for _ in $(seq 30); do curl -sf localhost:8001/hello >/dev/null && break; sleep 1; done
run 'docker logs spring-test | grep Started'
run 'curl -s localhost:8001/hello; echo'
run 'docker rm -f spring-test'

step "4. The Compose file"
run 'cat compose-rolling.yaml'

step "5. Start with the Python backend"
run "docker compose $F up -d"
wait_healthy_proxy
run "docker compose $F ps"
run 'docker images --filter "reference=shopping-*"'
show 'while true; do curl -s localhost:8000/hello; echo; sleep 1; done     (second terminal – runs in the background here)'
( while true; do curl -s -m 2 localhost:8000/hello; echo; sleep 0.5; done ) >> "$LOG" 2>&1 &
LOOP_PID=$!
disown
loop_output 3

step "6. The rolling update"
START6=$(wc -l < "$LOG")
say "Step 1 – start one Spring instance:"
run "docker compose $F scale backend-spring=1"
loop_output 6
run "docker compose $F ps backend-python backend-spring"
say "Step 2 – a second Spring instance:"
run "docker compose $F scale backend-spring=2"
loop_output 5
say "Step 3 – remove one Python instance:"
run "docker compose $F scale backend-python=1"
loop_output 3
say "Step 4 – remove the last Python instance:"
run "docker compose $F scale backend-python=0"
loop_output 3
run "docker compose $F ps -a"
run "curl -s localhost:$FP/hello | grep -o 'Server: <strong>[^<]*'"
errors_since "$START6"

step "7. Roll back"
run "docker compose $F scale backend-python=2"
loop_output 3
run "docker compose $F scale backend-spring=0"
loop_output 3

step "8. Readiness"
cat > "$TMP/healthcheck.yaml" <<'YAML'
services:
  backend-python:
    healthcheck:
      test: ["CMD", "bash", "-c", "echo > /dev/tcp/localhost/8000"]
      interval: 1s
  backend-spring:
    healthcheck:
      test: ["CMD", "bash", "-c", "echo > /dev/tcp/localhost/8000"]
      interval: 1s
YAML
F="$F -f $TMP/healthcheck.yaml"
show "code compose-rolling.yaml     (add a healthcheck to both backends – replayed with $TMP/healthcheck.yaml)"
run "cat $TMP/healthcheck.yaml"
run "docker compose $F config | grep -c 'healthcheck:'"
run "docker compose $F up -d"
sleep 4
run "docker compose $F ps backend-python"
loop_output 0
START8=$(wc -l < "$LOG")
run "docker compose $F scale backend-spring=1"
run "docker compose $F ps backend-spring"
loop_output 6
run "docker compose $F ps backend-spring"
run "docker compose $F scale backend-spring=2"
loop_output 5
run "docker compose $F scale backend-python=1"
loop_output 3
run "docker compose $F scale backend-python=0"
loop_output 3
errors_since "$START8"
say "Compare with section 6: no errors while Spring starts – at most one when a Python instance stops."

kill "$LOOP_PID" 2>/dev/null || true
LOOP_PID=""

step "10. Clean up"
run "docker compose $F down"
run "docker compose $F ps -a"
show 'git restore compose-rolling.yaml     (not needed here – the script did not change the file)'
