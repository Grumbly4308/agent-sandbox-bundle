# Services: a database beside the agent

A **service** is a database or cache that runs next to the agent for one
session, so that a project's tests have something to connect to.

```bash
./sandbox run <repository> --service postgres:16 --service redis:7
```

Two are included:

| Service | Image | Memory | Port | The agent is given |
|---|---|---|---|---|
| `postgres:16` | `postgres:16-alpine` | 1 GB | 5432 | `DATABASE_URL` |
| `redis:7` | `redis:7-alpine` | 512 MB | 6379 | `REDIS_URL` |

Both ran beside an agent on the project's Debian 13 test machine in October
2026.

## What to know before adding one

- **You start services. The agent cannot.** There is no container software
  inside the sandbox. The set of services is fixed when you type `run`.
- **A service is part of the agent's reach.** The agent is handed the
  address and the password, so it can do whatever the database allows a
  full administrator to do. Treat the service's container as the agent's.
  It is contained the same way the agent is.
- **Nothing it stores is kept.** PostgreSQL's data is in a 512 MB folder
  held in memory. Redis is started so that it writes no file at all. Both
  are gone when the container stops. Your own data cannot be attached.
- **It cannot reach the internet.** The proxy answers only the agent, the
  credential helper and the git relay.
- **It adds to the session's memory.** `run` prints the total and refuses a
  session that does not fit.
- **Out of scope inside the sandbox:** building container images, and test
  suites that start their own containers, such as Testcontainers. Both
  need container software. Run those elsewhere, after reading the export.

Each service runs in its own container on the session's private network,
with the same restrictions as every other container of the session: a
read-only system, no special privileges, limits on memory and running
programs, and the session's time limit if it has one.

## How a service is described

Each service is one folder with one file: `services/<name>/service.conf`.
`./sandbox` reads the file as text, line by line. It is never run as a
program.

- A line starting with `#` is a comment. Empty lines are ignored.
- Every other line is `KEY=value`, split at the first `=`. The value is
  taken exactly as written: no quotes, no variables.
- `COMMAND_ARG=` with nothing after the `=` is an empty argument, and is
  kept.

| Key | Required | Meaning |
|---|---|---|
| `IMAGE` | Yes | The image, named with its exact fingerprint: `registry/name:tag@sha256:...`. A `# tag:` comment above it names the tag the fingerprint was taken from. A service whose image has no fingerprint is refused. |
| `VERSIONS` | Yes | The versions that `--service <name>:<version>` accepts, separated by spaces. |
| `USER` | Yes | The user and group numbers the container runs as, written `user:group`. |
| `MEMORY` | Yes | The memory limit, such as `512m` or `1g`. Folders held in memory count towards it. |
| `PIDS` | Yes | The limit on running programs and threads. |
| `PORT` | Yes | The port the service listens on. |
| `URL_VAR` | Yes | The name of the environment variable the agent receives, such as `DATABASE_URL`. |
| `URL_TEMPLATE` | Yes | Its value. `{host}` is replaced with the service's address in the session. |
| `HEALTH` | Yes | A command run inside the service's container. When it succeeds, the service counts as ready. `./sandbox` waits up to 60 seconds for it. |
| `TMPFS` | No, may repeat | A writable folder held in memory, with a size limit. The rest of the container is read-only, so every folder the service writes to needs one. |
| `ENV` | No, may repeat | `NAME=value` for the service's environment. |
| `COMMAND_ARG` | No, may repeat | One argument of the command, in order. Leave out to use the image's own command. |

## Adding a service

1. Choose an image that can run as an ordinary user on a read-only system,
   and find out which folders it writes to.
2. Create `services/<name>/service.conf` with every required key. Put a
   `# tag: <registry/name:tag>` comment directly above the `IMAGE=` line.
3. Give each folder the service writes to a `TMPFS` line with a size, and
   set `MEMORY` above their total.
4. Run `scripts/pin-images.sh` to fill in the image's fingerprint. Note
   that it also moves every other image fingerprint in the project to the
   current one.
5. Run `tests/images/test-services.sh`, then start a session with
   `--service <name>:<version> --strict` and run `./sandbox verify`.

No change to `./sandbox` is needed.
