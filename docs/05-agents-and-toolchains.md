# Agents, toolchains and services

When you start a session you can choose three things: which agent runs,
which programming tools are installed beside it, and whether a database
runs next to it. This page describes each choice.

Commands are typed on the **VM, as `sandboxer`, inside `~/agent-sandbox`**.
They are the same on Debian 13 and Ubuntu 26.04.

## Agents

```bash
./sandbox run <repository> --agent codex
```

| `--agent` | Program | Version this project installs | Credential it takes |
|---|---|---|---|
| `claude` (the default) | Claude Code | 2.1.300 | Subscription token, or API key |
| `codex` | Codex | 0.162.1 | ChatGPT login, or API key |
| `opencode` | OpenCode | 1.18.34 | API key only |

How to store each credential is in
[Credentials](03-credentials.md#store-a-model-credential).

A session's agent cannot be changed. To use another agent, start another
session.

**What has been run for real**

| Agent | On the project's Debian 13 test machine |
|---|---|
| Claude Code with a subscription | Answered through the sandbox, with version 2.1.283. The version installed now, 2.1.300, has no recorded run. |
| Codex with a subscription | Answered through the sandbox, with version 0.162.1. |
| OpenCode | Its image builds and the program starts. It has never completed a request to a real provider. |
| Any agent with an API key | Run only against a stand-in for the provider. |

### What the sandbox changes about an agent

Each agent starts with its maker's standard behaviour. The sandbox adds
only what the program needs in order to start and to send its model
requests to the credential helper. It ships no rule files or permission
lists for the agent. Rules like that are obeyed by the agent itself, so an
agent that has been led astray can ignore them, and the project does not
count them as protection.

A few differences you may notice:

- Automatic updates and non-essential connections of the agent programs
  are switched off.
- Codex's own built-in sandbox is switched off, because it cannot work
  inside this container. The container takes its place.
- The helper refuses some features that would make the provider's servers
  fetch web pages or connect to other services for the agent. Web search is
  allowed, and each search is recorded in the helper's log.

## Let the agent act without asking: `--auto`

```bash
./sandbox run <repository> --auto
```

Normally the agent asks before it runs a command. With `--auto` it is
started with its "do not ask" option. The questions are a convenience for
someone who is watching. They are not what contains the agent: the
container, the proxy and the credential helper do that either way.

`--auto` is not remembered when a stopped session is resumed.

## Toolchains

A **toolchain** is the set of programming tools installed in the agent's
container.

```bash
./sandbox run <repository> --toolchain python
```

| `--toolchain` | Installed |
|---|---|
| `node` (the default) | Node.js 22 and npm, git, curl, jq, less, patch, ripgrep, and standard process tools |
| `python` | Everything in `node`, plus Python 3 with pip and venv |
| `full` | Everything in `python`, plus a C and C++ compiler, Python development files, and the Chromium browser |

Left out of every toolchain on purpose: container software, `sudo`, an SSH
program and netcat. The image build fails if one of them is present.

Things to know:

- The first session with a new agent or toolchain builds a new image.
- **Python:** packages cannot be installed system-wide. Create a virtual
  environment inside the workspace.
- **Chromium** (in `full`) must be started with its `--no-sandbox` option,
  for example `chromium --headless --no-sandbox`. Its own sandbox cannot
  work inside this container.
- Each image lists everything installed in it in the file
  `/usr/share/sandbox/sbom.json`.

### Where things are inside the container

| Path | What it is | Kept when a stopped session is resumed |
|---|---|---|
| `/workspace/repo` | The repository | Yes |
| `/workspace` | The workspace, including package caches | Yes |
| `/home/agent` | The agent's home folder, held in memory, 1 GB | No |
| `/tmp` | Temporary files, held in memory, 1 GB | No |

Everything else in the container is read-only.

To look around inside a running session yourself:

```bash
./sandbox shell
```

This opens a command line in the agent's container, as the agent's user. It
starts in `/workspace`. Type `exit` to leave. Remember that what you see
there is under the agent's control.

## Services: a database beside the agent

The agent cannot start a database, because there is no container software
inside the sandbox. You start one with the session:

```bash
./sandbox run <repository> --service postgres:16 --service redis:7
```

Two services are included:

| Service | Memory it may use | How the agent finds it |
|---|---|---|
| `postgres:16` (PostgreSQL) | 1 GB | The environment variable `DATABASE_URL` |
| `redis:7` (Redis) | 512 MB | The environment variable `REDIS_URL` |

What to know before adding one:

- **Nothing it stores is kept.** The data is held in memory and is gone
  when the service's container stops: at a time limit, at a restart of the
  VM, or at `destroy`. Your own data cannot be attached.
- **It belongs to the agent.** The agent is given the address and the
  password, so it can do whatever the database allows.
- **It cannot reach the internet.**
- **It adds to the session's memory.** `run` prints the new total and
  refuses if it does not fit.
- The first use downloads the service's image.

Both services ran beside an agent on the project's test machine.

To see a service's output: `./sandbox logs service`.

## What does not work inside the sandbox, by design

- Building container images.
- Test suites that start their own containers.

Both need container software, and the sandbox deliberately has none. Run
such tests elsewhere, after you have read the exported work.

Next: [Maintenance](06-maintenance.md).
