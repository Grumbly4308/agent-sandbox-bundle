# Agents, toolchains and services

This page covers the choices you make when you start a session: which
agent, what software is installed beside it, and whether a database runs
next to it.

Commands are typed on the **VM as `sandboxer`**, inside `~/agent-sandbox`.
They are the same on Debian 13, Ubuntu 26.04 and Fedora.

## Choosing an agent

```bash
./sandbox run <repository> --agent codex
```

| `--agent` | What it is | Version pinned in this repository | Credential |
|---|---|---|---|
| `claude` (default) | Claude Code | 2.1.300 | Claude subscription token, or API key |
| `codex` | Codex CLI | 0.162.1 | ChatGPT login, or API key |
| `opencode` | OpenCode | 1.18.34 | API key only |

Store the agent's credential once before its first session; see
[Credentials](03-credentials.md#storing-a-model-credential).

A session's agent is fixed when it starts. To switch, start another session.
[Everyday use](02-everyday-use.md#another-agent-on-the-same-repository)
shows how one agent can carry on from another's work.

> **Not tested.** Claude Code and Codex were run with subscription logins on
> a real machine. OpenCode, and every agent with an API key, have only been
> run against a stand-in for the vendor.

## Letting the agent act without asking (`--auto`)

```bash
./sandbox run <repository> --auto
```

By default the agent asks you before it runs commands. With `--auto` it does
not ask. Those questions are a convenience for a person who is watching;
they are not what protects you. With or without them, what the agent can
reach is decided by the container, the proxy and the credential sidecar.

## The agent's own settings are not a protection

This project ships no rule files for the agent, such as `CLAUDE.md` or
`AGENTS.md`, and no permission lists. Rules like that are read and obeyed by
the agent itself, so a hostile agent can ignore them. The few settings that
are written exist only so the agent's program can start; each agent's
`compat.md` file lists them.

## Web search and web pages

- **Web search** runs on the model vendor's servers and is allowed. The
  credential sidecar records each search. Be aware that a search query is
  text that leaves the sandbox.
- **Fetching a web page** from inside the container goes through the proxy
  and reaches only sites on the allowlist
  ([Network access](04-network-access.md)).

## Toolchains: what is installed beside the agent

```bash
./sandbox run <repository> --toolchain python
```

| `--toolchain` | What is installed |
|---|---|
| `node` (default) | Node.js and npm, git, ripgrep, curl, jq, less, patch, process tools |
| `python` | Everything in `node`, plus Python 3, pip and venv |
| `full` | Everything in `python`, plus a C/C++ compiler, Python headers and headless Chromium |

In every toolchain there is no container software, no `sudo` and no SSH
client.

The first session with a new agent or toolchain builds a new image, which
takes several minutes.

In the `full` toolchain, Chromium must be started with its `--no-sandbox`
option. Chromium's own sandbox cannot work inside this container; the
container is the boundary.

## Services: a database beside the agent

Tests often need a database. The agent cannot start one itself, so you
start it with the session:

```bash
./sandbox run <repository> --service postgres:16 --service redis:7
```

The agent is given the address in an environment variable:

| Service | Variable the agent receives |
|---|---|
| `postgres:16` | `DATABASE_URL` |
| `redis:7` | `REDIS_URL` |

What to know:

- **Nothing a service stores is kept.** Its data is in memory and is gone
  when its container stops. You cannot attach your own data.
- **Treat the service as the agent's territory.** The agent holds its
  password.
- **A service cannot reach the internet.**
- **It adds to the session's memory.** `run` prints the total.

`postgres:16` and `redis:7` are the two services shipped. The format of a
service, and how to add one, is in
[services/README.md](../services/README.md).

## What does not work inside the sandbox, on purpose

- **Building container images.**
- **Test suites that start their own containers**, such as Testcontainers
  or anything that runs `docker compose up`.

Both need container software, and giving the agent that would give it a way
to ask for anything on your VM. Run such tests in your own build service
after you have read the export.

## Tools declared by a repository (MCP servers)

Some repositories declare extra tools for the agent, called MCP servers.
One that is a command runs inside the agent's container, under the same
limits. One that is a remote address works only if that site is on the
allowlist.

## For developers: how an agent is defined

Each agent is a folder under `agents/`:

| File | What it is |
|---|---|
| `install.sh` | Runs when the image is built. Installs one pinned version and checks every download against a recorded checksum. |
| `allowlist.txt` | The sites the agent may reach, and the model vendor sites the sidecar may reach for it. |
| `env` | Optional. Settings the agent's program needs to find the sidecar. |
| `launch` | Starts the agent's program inside the container with a placeholder credential. |
| `sidecar.json` | What the credential sidecar forwards for this agent. |
| `compat.md` | Every setting written for the agent, and why. |
| `auth.md` | Which credentials the agent takes. |

To add an agent, copy an existing folder, adjust each file, then run
`./sandbox upgrade` and start a session with `--agent <name> --strict`.
The comments at the top of each file describe what it must contain.

Next: [Maintenance](06-maintenance.md).
