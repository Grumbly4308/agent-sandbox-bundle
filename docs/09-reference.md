# Reference and limitations

Facts on this page come from the project's programs and configuration
files, and from its records of the one real test run. Where something is an
estimate or has not been run, the page says so.

## Requirements

### The machine

| Requirement | Value | Checked by the doctor |
|---|---|---|
| Operating system | Debian 13 "trixie", or Ubuntu 26.04 LTS, freshly installed | No. It checks the items below instead. |
| Podman | 4.4 or newer, run as an ordinary user, on the same machine | Yes; refuses otherwise |
| Podman's networking | `netavark` | Yes; refuses otherwise |
| Resource control | cgroup version 2, with `cpu`, `memory` and `pids` handed to the user | Yes; refuses otherwise |
| Account | Not `root` | Yes; refuses `root`. An account with `sudo` gets a warning only. |
| Spare user numbers | The account's range must cover container user numbers up to 61003 | Yes; refuses otherwise |
| `git` | Installed | Yes; refuses otherwise |
| Memory | 6.5 GB for each session with the standard settings and a disk store; 10.5 GB without a store. The limits of all running sessions together must fit in the VM's memory. | Yes; refuses otherwise. Warns if less than one session's limit is free at that moment. |
| Internet access | For downloads during setup, image builds, and the model provider | No |

Only one combination has been run: Debian 13.7, kernel 6.12, x86-64,
Podman 5.4.2. That Podman 4.4 is truly the oldest that works is unproven.

### Programs on the VM

| Program | Package (Debian and Ubuntu) | Needed for | If missing |
|---|---|---|---|
| `podman` and its helpers | `podman`, `netavark`, `uidmap`, `slirp4netns`, `passt`, `catatonit`, `dbus-user-session` | Everything | Doctor fails, or Podman reports an error |
| `git` | `git` | Everything | Doctor fails |
| gitleaks 8.18 or newer | Installed by hand; Debian 13 packages 8.16 | `push` and `pr` | Export runs no scan; `push` and `pr` refuse |
| `secret-tool`, a keyring service, Python 3 with GObject bindings | `libsecret-tools`, `gnome-keyring`, `python3-gi` | Storing the model credential | The sandbox asks for the credential at each start |
| `jq`, `curl`, `openssl` | `jq`, `curl`, `openssl` | A Codex subscription login; `jq` and `curl` also for `upgrade` | Those features stop with a message |
| `ip`, `ps` | `iproute2`, `procps` | Choosing a free private network; stopping a background helper | `ip`: skipped silently |
| `gh` or `glab` | Not installed by this guide | Letting `pr` open the request itself | `pr` prints a link instead |

Node.js is not needed on the VM. Every use of it is inside a container.

### VM size

| | Amount | Basis |
|---|---|---|
| Memory | 12 GB, or 8 GB with smaller settings | Calculated from the limits in the code; the 8 GB test machine had 6.3 GB free and ran with the smaller settings |
| Processor cores | 2 or more | The agent's default limit is 2 |
| Disk | 50 GB | An estimate. 20 GB is the store; the project's VM examples use 50 GB in total. Image sizes are not recorded. |

## Commands

Run on the VM, as the sandbox account, inside the project folder.

| Command | What it does | Run on a real machine? |
|---|---|---|
| `./sandbox doctor` | Examines the machine and reports | Yes |
| `./sandbox login [--agent <name>] [--auth oauth\|apikey]` | Stores a model credential in the keyring | Yes, before the keyring handling was reworked |
| `./sandbox run <address or folder> [options]` | Starts a session and opens the agent | Yes |
| `./sandbox resume [-- <arguments>]` | Gets back into a session, starting it again if it was stopped | No |
| `./sandbox shell` | Opens a command line in the agent's container | Yes |
| `./sandbox verify [--quick]` | Tries each known way out of a running session | Yes |
| `./sandbox allow ...` / `./sandbox deny <value>` | Adds or removes an allowed site | Yes |
| `./sandbox logs [agent\|proxy\|sidecar\|relay\|service]` | Prints a container's log; `proxy` if none is named | Yes |
| `./sandbox export [--out <folder>] [--branch <name>] [--commit]` | Brings the session's branch, or the branch named, out and prints a review | Yes; `--branch` and `--commit` no |
| `./sandbox push` | Sends the branch exported last to the repository, under its own name. Asks for `yes` first when that is the repository's default branch. | Yes; a branch named with `export --branch`, and the question, no |
| `./sandbox pr` | Pushes, then opens a request or prints a link to do so | The link was produced |
| `./sandbox destroy [--all]` | Removes a session, or every session, without asking | Yes |
| `./sandbox upgrade [--keep-clis]` | Moves the agent programs to their newest versions and rebuilds the images | Rebuilding yes; moving versions no |
| `./sandbox help` | Prints the list of commands | Yes |

Commands other than `run`, `login`, `allow`, `deny`, `upgrade` and `doctor`
act on one session: the only one there is, or the one named with
`SANDBOX_SESSION=<session>` in front of the command.

Helper scripts:

| Script | What it does |
|---|---|
| `scripts/keyring-unlock.py` | Creates the keyring, or unlocks it |
| `scripts/pin-images.sh` | Moves the base images to the current published ones |

## Options for `run`

Write an option and its value with a space between them: `--mem 8g`, not
`--mem=8g`.

| Option | Meaning | Default |
|---|---|---|
| `--agent claude\|codex\|opencode` | Which agent | `claude` |
| `--auth oauth\|apikey` | Subscription login or API key | `oauth` |
| `--branch <name>` | The branch to work on, for example a draft merge or pull request. An existing branch is continued; a new one starts at the repository's default branch. `push` sends it back under the same name. See [Everyday use](02-everyday-use.md#work-on-a-draft-merge-or-pull-request). | `agent/<session>` |
| `--toolchain node\|python\|full` | The tools installed beside the agent | `node` |
| `--service <name>:<version>` | A database beside the agent. May be repeated. | None |
| `--auto` | The agent acts without asking | Off |
| `--strict` | Check the protections even if this setup passed before | Off |
| `--git-token` | Type a git token for this session | Off |
| `--git-relay` | Let the agent push its own branch; skips export | Off |
| `--mem <size>` | Working memory for the agent | `4g` |
| `--cpus <number>` | Processor cores for the agent | `2` |
| `--pids <number>` | How many programs and threads the agent may run | `512` |
| `--ttl <duration>\|none` | Time limit, after which the session's containers are stopped | `none` |
| `--budget <number>` | Model requests the session may make | `500` |
| `--workspace-size <size>` | The session's share of the disk store | `4g` |
| `--workspace-driver memory\|local` | Keep the workspace in memory, or on the store | The store, if there is one |
| `--io-limit <size>` | Cap on bytes written to the store per second. Needs extra setup. | None |
| `-- <arguments>` | Everything after `--` is handed to the agent's program | — |

Sizes are a whole number and a unit in lower case: `512m`, `4g`. Durations
likewise: `90m`, `4h`, `2d`.

## Settings

Your defaults are in the file `~/.config/agent-sandbox/settings`. The
sandbox creates it the first time it needs a setting. An option on the
command line overrides a line in the file.

Each line reads `NAME=value`, with nothing before the name. If a name
appears twice, the last line counts, so the simplest way to change a
setting is to add a line at the end. For example, to give every session a
four-hour time limit:

```bash
echo TTL=4h >> ~/.config/agent-sandbox/settings
```

| Name | Default | Meaning |
|---|---|---|
| `AGENT` | `claude` | The agent `run` starts |
| `AUTH` | `oauth` | `oauth` or `apikey` |
| `TOOLCHAIN` | `node` | `node`, `python` or `full` |
| `MEM` | `4g` | Working memory for the agent |
| `CPUS` | `2` | Processor cores for the agent |
| `PIDS` | `512` | Programs and threads the agent may run |
| `NPROC` | `512` | The same limit across sessions running side by side |
| `TTL` | `none` | Time limit for a session, such as `4h`, or `none` |
| `BUDGET` | `500` | Model requests a session may make |
| `TMP_SIZE` | `1g` | Size of `/tmp` in the container, held in memory |
| `HOME_SIZE` | `1g` | Size of the agent's home folder, held in memory |
| `MEM_OVERCOMMIT` | `1` | How many times the VM's memory may be promised to running sessions in total: `1`, `1.5`, `2`. Above 1, sessions that fill their limits together can exhaust the VM. |
| `WORKSPACE_SIZE` | `4g` | One session's share of the disk store |
| `WORKSPACE_DRIVER` | `auto` | `auto`, `local` (the store) or `memory` |
| `STORE` | empty | The disk store's folder. Filled in automatically if the store exists when the file is first created. |
| `STORE_DEVICE` | empty | Only for `--io-limit` |
| `OUT_DIR` | `~/agent-sandbox-out` | Where `export` writes |

How much memory a session may use:

```
MEM + TMP_SIZE + HOME_SIZE + 64 MB                the agent
+ WORKSPACE_SIZE                                  only without a disk store
+ 528 MB                                          the helper containers
+ 1 GB for postgres, 512 MB for redis             if added with --service
```

## Files and folders

On the VM, with the account and paths from [Install](01-install.md):

| Path | What it is | Holds a secret? |
|---|---|---|
| `~/agent-sandbox/` | This project | No |
| `~/.config/agent-sandbox/settings` | Your settings | No |
| `~/.config/agent-sandbox/allowlist.local` | Sites you allowed | No |
| `~/.config/agent-sandbox/verified` | A note of which setups passed the protection checks | No |
| `~/.local/state/agent-sandbox/<session>/` | One session's records | No |
| `~/agent-sandbox-out/<session>/repo.git` | An exported copy of a session's work | Only if the agent committed one |
| `~/agent-sandbox-out/<session>/export.status` | The result of that export's checks | No |
| `~/.local/share/keyrings/` | The keyring | Yes, protected by its password |
| `~/.local/bin/gitleaks` | The secret scanner | No |
| `/var/lib/agent-sandbox-store/` | The disk store | The agents' work |
| `/var/lib/agent-sandbox-store.img` | The 20 GB file behind the store | The agents' work |

In the project folder:

| Path | What it is |
|---|---|
| `sandbox` | The program you run |
| `VERSION` | The version, currently `2.0.0` |
| `agents/<name>/` | What defines each agent |
| `services/<name>/service.conf` | What defines each service |
| `images/` | How the container images are built; `images/PINS` names the base images |
| `policy/allowlist.base.txt` | The sites every agent may reach |
| `policy/never-allow.txt` | Sites that cannot be allowed |
| `policy/runs-later.txt` | The file-name patterns behind the `RUNS LATER` section |
| `policy/gitleaks.toml` | The settings of the secret scan |
| `scripts/` | The doctor, the checks, export, and helper scripts |
| `extras/` | Optional, untested examples: auditing rules and VM recipes |
| `tests/` | The project's automated tests |

## Network and ports

**agent-sandbox opens no port on the VM.** There is no web page or service
to connect to. You use it through your SSH login, and that is the only
connection that has to reach the VM from outside. This guide does not
change the VM's firewall.

Each session gets two private networks of its own, the first free ones from
`10.201.0.0/24` and `10.202.0.0/24` upward. Inside them:

| Container | Name | Listens on | Reachable by |
|---|---|---|---|
| Agent | `<session>-agent` | Nothing | — |
| Proxy | `<session>-proxy` | 3128 | Agent, credential helper, git relay |
| Credential helper | `<session>-credsidecar` | 8080 | Agent |
| Git relay (optional) | `<session>-gitrelay` | 8081 | Agent |
| PostgreSQL (optional) | `<session>-svc-postgres` | 5432 | Agent |
| Redis (optional) | `<session>-svc-redis` | 6379 | Agent |
| Keeper | `<session>-keeper` | Nothing | — |

The keeper holds the workspace while other containers are stopped. Every
container carries the label `agent-sandbox.session`.

Outgoing connections from the VM go to: the container image registry
`docker.io` and the package sources during image builds; the package
registry `registry.npmjs.org` (also asked at every `run` whether a newer
agent program exists); your git service; the model provider; and the sites
on the allowlist.

## Known limitations

### What has and has not been run on a real machine

| | Status |
|---|---|
| The protections, on Debian 13 with Podman 5.4.2 | Run, October 2026 |
| Ubuntu 26.04 LTS, in any respect | Not run. Earlier plans named Ubuntu 24.04, which was not run either. |
| This install procedure on a fresh system, on either OS | Not run |
| ARM machines | Not run |
| `resume`, and sessions surviving a restart | Not run |
| The disk store opening by itself after a restart | Not run |
| The keyring script; unlocking at the prompt | Not run |
| `--git-token`; `export --commit`; `export --branch`; `run --branch` for a draft request; the question before a push onto the default branch | Not run |
| No time limit by default | Not run. The tested version limited every session to 4 hours. |
| `upgrade` moving agent programs to newer versions | Not run |
| Claude Code 2.1.300, the version installed now | Not run. The run used 2.1.283. |
| Any API-key route; OpenCode with a real provider | Not run |
| Renewal of a Codex subscription login | Not run |
| A second agent continuing from an export | Not run |
| Restoring settings on a new VM | Not run |
| Everything in `extras/` | Not run |

"Not run" means the feature passes the project's automated tests, which
use a stand-in for Podman, and nothing more.

### By design

- One session holds one repository and one agent.
- There is no `status`, `list` or `stop` command, and no backup command.
- Only committed work leaves a session.
- The request budget counts requests, not money, and starts again when a
  stopped session is resumed.
- A session has no time limit unless you set one.
- Logs are limited to 10 MB per container and are deleted with the
  session.
- `destroy` asks no confirmation.
- On Debian and Ubuntu one optional layer of protection, SELinux
  confinement, does not exist. The doctor says so.

### What the sandbox does not protect against

The project states these itself. In brief:

- **Files that run later.** An agent can write harmful changes into build
  scripts, dependency lists or automation files. Reading the export is the
  only safeguard.
- **Uploads to an allowed site.** The proxy checks where the agent
  connects, not what it sends.
- **Web search.** A search is text that leaves the sandbox. It is allowed
  and logged.
- **A fault in the operating system's kernel.** A container is not a
  virtual machine. This is why the sandbox runs in a VM you can throw away,
  from an account without administrator rights.
- **Your model account, up to the request budget.** Your code is also sent
  to the model provider, as with any use of the model.
- **The agent's judgement,** and the reliability of its own session.
- **Work you did not export.**

The full list, with the reasoning, is in the
[Threat model](00-threat-model.md#what-this-does-not-protect-against).

## For developers: running the project's tests

```bash
make test
```

This runs the tests that need no container software. It needs `make`,
`bash`, `git`, `shellcheck`, `jq` and Node.js 22 or newer. Without `make`,
run `tests/run.sh` directly. The last line on success is `All static tests
passed. No barrier has been verified against Podman by this run.`

These tests show what the programs ask Podman to do. They do not show that
Podman does it. That is the job of `./sandbox verify` on a real machine.

## Open questions

These could not be settled from the repository. They need the project
owner's attention.

1. **Ubuntu 26.04 package names.** The package list in the install guide is
   the Debian 13 one. Whether every package exists under the same name on
   Ubuntu 26.04, and which gitleaks version it packages, is unknown.
2. **The crash reporter on Ubuntu.** The doctor's suggested command lasts
   until the next restart. The project has no tested way to make it
   permanent, and has never run on a machine with Ubuntu's crash reporter.
3. **Which helper packages `podman` brings by itself.** The doctor does not
   check for `uidmap`, `slirp4netns`, `passt`, `catatonit` or
   `dbus-user-session`. The install guide names them all to be safe.
4. **The download address.** The install guide uses
   `https://gitlab.nightadapt.org/vbox_code/agent-sandbox-bundle`, as given
   by the project owner. It was not contacted while this guide was written.
   If that repository is private, a new VM cannot download it without a
   login, and the guide does not cover that.
5. **Node.js for the tests.** One test group needs Node.js 22. The
   project's verification record says its Debian 13 machine had Node.js 20,
   although its tests are recorded as passing there. No log settles which
   is right.
6. **Disk size.** No record states how much disk the images take.
7. **Stale notes inside program files.** Comments in `images/PINS`,
   `scripts/pin-images.sh` and both `service.conf` files say the image
   fingerprints "ship UNPINNED", but they are filled in. A comment at the
   top of `topology.sh` says the file has never been run. Comments in the
   two VM examples say the sandbox refuses an account that can use `sudo`,
   but it only warns. These are not documentation files, so this rewrite
   left them alone.
8. **The verification record.** `docs/08-verification.md` was kept as a
   historical record. Reading the logs beside it, its `verify` totals
   appear to be attached to the wrong kinds of session, and the threat
   model's list of protections runs to B33 but skips B17 to B19.
9. **Keeping logs after a session ends.** The changelog says an earlier
   guide showed how to forward logs elsewhere. No program in the
   repository does this, so this guide does not describe it.
