# When Docker Misbehaves

Start with the check. It tests the daemon, disk space, pull, build, networks
and published ports, and only creates a few objects called `docker-check-*`,
which it removes again:

```bash
tutorials/scripts/docker-check.sh
```

Then go down this list – from cheap to expensive. Stop as soon as it works.

## 1. The wrong image runs, or old code

Symptom: Compose starts something other than you expect – old code, or a
different component under the same name.

With only `build:` in a Compose file, Compose builds an image **only if none
with that name exists**, and names it `<project>-<service>`. Two Compose files
with the same project name and the same service name share one image name –
whichever was built first is used by both.

```bash
docker compose images
```

```bash
docker compose up -d --build
```

`--build` builds every time. A distinct `image:` name in the Compose file
avoids the clash.

## 2. The build fails with a cache error

Symptom: `failed to solve: failed to prepare … parent snapshot … does not
exist: not found`, or similar errors that have nothing to do with your
Dockerfile. The build cache is broken – often after the disk was full.

```bash
docker builder prune -af
```

This only removes the build cache. The next build takes longer, nothing else
is lost.

## 3. The disk is full

Symptom: `no space left on device`, builds or pulls fail. A codespace has a
limited disk – images of several projects fill it quickly.

```bash
docker system df
```

```bash
df -h
```

Remove what you do not need – see [05 – Cleaning Up](05-cleaning-up.md). In a
codespace you can also reset everything:

```bash
tutorials/scripts/prune-all.sh
```

## 4. The daemon hangs, or containers cannot reach each other

Symptom: `docker` commands hang or say `Cannot connect to the Docker daemon`;
or names resolve, but `curl`, `ping` or `nc` between containers time out.

In a codespace, Docker runs inside the codespace (Docker-in-Docker) and can be
restarted without restarting the codespace. Running containers stop; images,
volumes and build cache stay.

```bash
tutorials/scripts/docker-check.sh --restart
```

What it does, if you want to do it by hand:

```bash
sudo pkill dockerd; sudo pkill containerd
```

```bash
/usr/local/share/docker-init.sh
```

The daemon writes its log to `/tmp/dockerd.log`. On your own machine: restart
Docker Desktop.

## 5. Rebuild the codespace

Command palette (`F1`) → **Codespaces: Rebuild Container**. Your files in
`/workspaces` stay. Everything installed outside of it is gone, and images may
have to be pulled or built again.

## 6. A new codespace

Commit and push first – then delete the old codespace and create a new one.
Uncommitted changes in a deleted codespace are lost.
