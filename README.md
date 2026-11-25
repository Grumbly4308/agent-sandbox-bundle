# agent-sandbox

agent-sandbox lets an AI coding assistant work on one of your code projects
without trusting it with anything else.

AI coding assistants ("agents") such as Claude Code and Codex read files, run
commands and use the network. A hidden sentence in a web page or a README can
turn a helpful agent into one that works for somebody else. agent-sandbox
assumes that will happen and limits the damage. The agent runs inside a
locked-down **container** (a walled-off group of programs) that has:

- **one copy of one repository**, and none of your other files;
- **none of your logins**: no model account login, no git token, no SSH key;
- **no internet access** except a short list of sites you approve;
- **a cap** on how many requests it may send to the AI model.

When the agent is done, you bring its work out, read it, and only then send
it to GitHub or GitLab yourself.

> **Status: version 2.0.0, checked on one real machine.** Every protection
> was tested on Debian 13 with rootless Podman 5.4.2 in October 2026.
> Ubuntu 26.04 LTS, Fedora and macOS have **not** been tested by this
> project.
> [What has been verified](docs/08-verification.md) has the details.

## Who this guide is for

Someone who wants to run an AI coding agent safely on a virtual machine (VM)
and has little or no command-line experience. Every command is written out,
and each step says what you should see.

The guide covers these operating systems, each assumed to be freshly
installed and unmodified:

- **Debian 13 "trixie"**: the system the project was tested on.
- **Ubuntu 26.04 LTS**: same steps with small differences, not yet tested.
- **Fedora 41 or newer**: its own commands where they differ, not yet
  tested.
- **macOS**: a short section at the end of the install page, not yet
  tested.

## What you need before starting

- A new VM you can throw away: 4 CPU cores, 8 GB of memory, 50 GB of disk.
- A computer with a web browser and an SSH client, to reach the VM.
- A **dedicated** Claude or ChatGPT account (or an API key with a spending
  limit) used only for the sandbox. Not your everyday account.
- A code repository on GitHub or GitLab for the agent to work on.

[Install](docs/01-install.md#1-what-you-need) has the full list.

## Start here

Read these in order the first time.

| Step | Page | What it covers |
|---|---|---|
| 1 | [Install](docs/01-install.md) | From a new VM to a machine that is ready to run an agent |
| 2 | [Everyday use](docs/02-everyday-use.md) | Start a session, check on it, get back into it, bring the work out, clean up |
| 3 | [Maintenance](docs/06-maintenance.md) | Updates, backups, logs, changing credentials |
| 4 | [Troubleshooting](docs/07-troubleshooting.md) | Symptoms, safe checks, and what to do next |

Look these up when you need them.

| Page | What it covers |
|---|---|
| [Credentials](docs/03-credentials.md) | Which logins and tokens exist, where each one is kept, how to revoke them |
| [Network access](docs/04-network-access.md) | Which sites the agent can reach and how to add or remove one |
| [Agents, toolchains and services](docs/05-agents-and-toolchains.md) | Choosing Claude Code, Codex or OpenCode; what is installed; databases |
| [Reference](docs/09-reference.md) | Every command, option, setting and file location; known limitations |

Design and history, kept as written by the project.

| Page | What it covers |
|---|---|
| [Threat model](docs/00-threat-model.md) | What the sandbox protects, what it does not, and every protection with its test |
| [What has been verified](docs/08-verification.md) | What the real test run proved and what is still unproven |
| [Changelog](CHANGELOG.md) | What changed, version by version |
| [Archive of the first real run](docs/archive/phase-b/README.md) | The plan, results and logs of the October 2026 test |

## The short version

Once the VM is set up, working with an agent looks like this. Each command is
explained in [Everyday use](docs/02-everyday-use.md).

```bash
./sandbox doctor      # check that this machine is safe to use
./sandbox run https://github.com/<you>/<project>.git
./sandbox resume      # get back into the session later
./sandbox export      # bring the work out and read it
./sandbox push        # send it to GitHub, from a clean copy
./sandbox destroy     # remove the session
```

Text in angle brackets, such as `<you>`, is a placeholder. Replace it,
brackets included, with your own value.

## What is in this repository

```
sandbox                  the launcher: the one program you run
topology.sh              how each container, network and volume is created
seccomp/                 the system-call filter for the agent's container
images/                  how the container images are built
agents/<name>/           one folder per agent: installer, launcher, notes
services/<name>/         databases and caches that can run beside the agent
policy/                  the default site allowlist and the export rules
scripts/                 doctor, verify, export and other helpers
extras/                  optional, untested: host auditing and VM recipes
docs/                    the guides listed above
tests/                   checks that need no container runtime
```

## For developers: running the tests

```bash
make test
```

This runs every test that needs no container runtime. It needs `make`,
`bash`, `git`, `jq`, `shellcheck` and Node.js 22 or newer;
[Reference](docs/09-reference.md#for-developers-what-the-tests-need) has the
install commands. It proves what the code
asks Podman to do. It does not prove Podman does it; that is the job of
`./sandbox verify` on a real host, recorded in
[What has been verified](docs/08-verification.md).
