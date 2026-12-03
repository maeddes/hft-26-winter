#!/usr/bin/env bash
# Removes what tutorial 08 created – and nothing else. No prune.

source "$(dirname "$0")/lib.sh"

step "Clean up tutorial 08"
run 'docker rm -f spring-test 2>/dev/null || true'
run 'docker compose -p shopping down 2>/dev/null || true'
run 'docker rmi shopping-backend-python shopping-backend-spring shopping-frontend 2>/dev/null || true'
run 'docker ps -a --filter name=shopping --filter name=spring-test'
run "docker images --filter 'reference=shopping-*'"
say "traefik:v3.6 and the base images stay, and so does Maven's download in the build cache."
say "Remove them with 'docker rmi traefik:v3.6' or 'docker builder prune' if you like."
