# agent-sandbox

agent-sandbox lets an AI coding assistant work on one of your code projects
while keeping it away from everything else you have.

## What it is for

AI coding assistants, called **agents**, read files, run commands and use
the network. That is what makes them useful. It is also the risk: a
sentence hidden in a web page or a document can turn a helpful agent into
one that works against you.

agent-sandbox does not try to make the agent behave. It assumes the agent
may go wrong and limits what it can reach. The agent runs in a **container**
(a walled-off group of programs) on a machine set aside for the purpose,
with:

- one copy of one repository, and none of your other files;
- none of your logins: not your model account, not your git account;
- no internet access, apart from a short list of sites you approve;
- a ceiling on how many requests it may send to the AI model.

When the agent has finished, you bring its work out, read it, and send it
on yourself.

It works with three agents: Claude Code, Codex and OpenCode.

## Where it runs

On a virtual machine (VM) kept for this purpose. The guide covers a freshly
installed VM running **Debian 13 "trixie"** or **Ubuntu 26.04 LTS**.

## Before you start

You need:

- a new VM that you are willing to delete afterwards: 12 GB of memory (or
  8 GB with reduced settings), 2 or more processor cores, 50 GB of disk;
- a computer with an SSH program and a web browser, to reach the VM;
- a login for an AI model: a Claude or ChatGPT subscription, or an API
  key. The sandbox uses it to let the agent talk to the model;
- a git repository for the agent to work on.

## How far it has been tested

| | |
|---|---|
| The sandbox's protections | Checked on one real machine: Debian 13 with Podman 5.4.2, in October 2026. |
| Ubuntu 26.04 LTS | Not tested. |
| The install procedure, from a fresh system to the end | Not yet followed on either system. |
| Features added since October 2026 | Covered by automated tests only. Each is marked in the guides. |

[Reference](docs/09-reference.md#known-limitations) has the full list, and
[What has been verified](docs/08-verification.md) is the project's own
record of the test.

## The guides

Read these in order the first time:

| | Page | What it covers |
|---|---|---|
| 1 | [Install](docs/01-install.md) | Preparing the VM, step by step |
| 2 | [Everyday use](docs/02-everyday-use.md) | Starting, checking, stopping and resuming a session; collecting the work |
| 3 | [Maintenance](docs/06-maintenance.md) | Updates, backups, logs, credentials, tidying up |
| 4 | [Troubleshooting](docs/07-troubleshooting.md) | What you see, what to check, what to do |

Look these up when you need them:

| Page | What it covers |
|---|---|
| [Credentials](docs/03-credentials.md) | Which logins and tokens exist, where they are kept, how to cancel them |
| [Network access](docs/04-network-access.md) | Which sites the agent can reach, and how to change that |
| [Agents, toolchains and services](docs/05-agents-and-toolchains.md) | Choosing an agent, its tools, and a database |
| [Reference](docs/09-reference.md) | Requirements, every command and setting, file locations, limitations, open questions |

The project's own records, kept as they were written:

| Page | What it is |
|---|---|
| [Threat model](docs/00-threat-model.md) | The design: what is protected, what is not, and each protection with its test |
| [What has been verified](docs/08-verification.md) | The record of the run on a real machine |
| [Changelog](CHANGELOG.md) | What changed, and why |
| [Archive](docs/archive/phase-b/README.md) | The plan, results and logs of that run |

## At a glance

Once the VM is set up, a working session looks like this:

```bash
./sandbox doctor               # is this machine in order?
./sandbox run <repository>     # start a session; the agent opens
./sandbox export               # bring the work out and review it
./sandbox push                 # send it to your repository
./sandbox destroy              # remove the session
```

`<repository>` is a placeholder for your repository's address.
[Everyday use](docs/02-everyday-use.md) explains each line.
