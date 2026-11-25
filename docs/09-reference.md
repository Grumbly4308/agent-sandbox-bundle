# Reference and known limitations

Everything on this page was taken from the files in this repository. Where
something has not been tested on a real machine, it says so.

## Requirements

| Requirement | Value | Where it comes from |
|---|---|---|
| Operating system | Debian 13 "trixie" (tested); Ubuntu 26.04 LTS, Fedora 41 or newer, macOS (none of the three tested). Each assumed freshly installed and unmodified. | [What has been verified](08-verification.md) |
| Podman | 4.4 or newer, running rootless (as an ordinary user), on the same machine | `scripts/doctor.sh`. 5.4.2 is the only version that was run. |
| Podman network backend | `netavark` | `scripts/doctor.sh` |
| Resource control | cgroup v2 with `cpu`, `memory` and `pids` delegated to the user | `scripts/doctor.sh` |
| Account | An ordinary user that is not `root`. No `sudo` is strongly advised; doctor warns otherwise. | `scripts/doctor.sh` |
| Spare user numbers | The account's ranges in `/etc/subuid` and `/etc/subgid` must reach 61003 | `scripts/doctor.sh` |
| `git` | Installed | `scripts/doctor.sh` |
| `bash`, `jq`, `openssl`, `curl` | Installed; used by the launcher. `jq` and `curl` are also what `upgrade` uses to look up new agent versions when `npm` is absent. | `sandbox`, `scripts/pin-clis.sh` |
| `ip` (package `iproute2` or `iproute`) | Optional; used to avoid network ranges the machine already uses | `sandbox` |
| Python 3 with GObject bindings, `gnome-keyring`, `busctl` | Only for the keyring | `scripts/keyring-unlock.py`, `sandbox` |
| `gh` or `glab` | Optional; lets `pr` open the request itself | `sandbox` |
| gitleaks | 8.18 or newer; needed for `push` and `pr` | `scripts/doctor.sh` |
| Keyring tool | `secret-tool`; optional | `scripts/doctor.sh` |
| VM size | 4 CPU cores, 8 GB memory, 50 GB disk | The machine used for the project's test had 8 GB and a 20 GB store |
| Internet access from the VM | Needed to download packages, base images, agent programs and to reach the model vendor | — |

`./sandbox doctor` checks most of these and is the final word on any
machine.

## Commands

All are run on the VM as the sandbox account, inside the project folder.

| Command | What it does |
|---|---|
| `./sandbox doctor` | Checks that this machine is safe to run on. Changes nothing. |
| `./sandbox login [--agent <name>] [--auth oauth\|apikey]` | Stores the model credential in the keyring. |
| `./sandbox run <repo-url\|path> [options]` | Starts a session and attaches you to the agent. |
| `./sandbox resume [-- <args>]` | Gets back into a session: after the agent exited, a time limit, or a restart. |
| `./sandbox shell` | Opens a command line inside the agent's container. |
| `./sandbox verify [--quick]` | Attempts every known way out of a running session and reports each result. |
| `./sandbox allow <host>[:<port>] --reason "<why>" [--until <YYYY-MM-DD>]` | Lets the agent reach one more site. Also `--url <url>` and `--preset <name>`. |
| `./sandbox deny <host>` | Removes an entry you added. |
| `./sandbox logs [agent\|proxy\|sidecar\|relay\|service]` | Prints what a container of the session logged. Defaults to `proxy`. |
| `./sandbox export [--out <dir>] [--commit]` | Brings the session's branch out and prints a review. `--commit` first commits uncommitted work. |
| `./sandbox push` | Pushes the exported branch to the repository. |
| `./sandbox pr` | Pushes, then opens a pull or merge request. |
| `./sandbox destroy [--all]` | Removes the session, or every session. Does not ask. |
| `./sandbox upgrade [--keep-clis]` | Moves each agent program to its newest version and rebuilds every image. `--keep-clis` rebuilds without looking for new versions. |

Commands other than `run` act on the only session there is. With several
sessions, put `SANDBOX_SESSION=<session>` in front.

Helper scripts:

| Script | What it does |
|---|---|
| `scripts/keyring-unlock.py` | Creates the keyring, or unlocks it after a restart. |
| `scripts/pin-images.sh` | Records the exact fingerprint of each base image. See [About pinned images](06-maintenance.md#about-pinned-images). |

## Options for `run`

| Option | What it does | Default |
|---|---|---|
| `--agent claude\|codex\|opencode` | Which agent. | `claude` |
| `--auth oauth\|apikey` | Subscription login or API key. | `oauth` |
| `--branch <name>` | Work on that branch. If it exists, continue from its last commit. | A new branch `agent/<session>` |
| `--toolchain node\|python\|full` | What is installed beside the agent. | `node` |
| `--service <name>:<version>` | Start a database beside the agent. May be repeated. | None |
| `--auto` | The agent acts without asking you. | Off |
| `--strict` | Run the barrier checks even if this image passed them before. | Off |
| `--git-token` | Type a git token for this session. | Off |
| `--git-relay` | Let the agent push the session branch itself. Skips export. | Off |
| `--mem <size>` | Memory for the agent. | `4g` |
| `--cpus <number>` | Processor cores for the agent. | `2` |
| `--pids <number>` | How many programs and threads the agent may run. | `512` |
| `--ttl <duration>\|none` | Time limit after which the session's containers are stopped. | `none` |
| `--budget <number>` | How many model requests the session may make. | `500` |
| `--workspace-size <size>` | This session's share of the disk store. | `4g` |
| `--workspace-driver memory\|local` | Keep the workspace in memory or on the disk store. | Disk store if there is one |
| `--io-limit <size>` | Limit on bytes written per second, written as a size. Works only with the disk store and extra setup that `doctor` checks. | None |
| `-- <args>` | Everything after `--` is passed to the agent's program unchanged. | — |

Sizes are written as a whole number and a unit: `512m`, `4g`. Durations
likewise: `90m`, `4h`, `2d`.

## Settings

Your defaults live in the file `~/.config/agent-sandbox/settings`. It is
created the first time the sandbox runs. Each line reads `NAME=value`. An
option on the command line wins over a line in the file. The file is read
as text and never run as a program.

To change a setting, open the file with a text editor, for example
`nano ~/.config/agent-sandbox/settings`, change the value after the `=`, and
save.

| Name | Default | What it is |
|---|---|---|
| `AGENT` | `claude` | Which agent `run` starts. |
| `AUTH` | `oauth` | `oauth` (subscription login) or `apikey`. |
| `TOOLCHAIN` | `node` | `node`, `python` or `full`. |
| `MEM` | `4g` | Memory for the agent. |
| `CPUS` | `2` | Processor cores for the agent. |
| `PIDS` | `512` | Programs and threads the agent's container may have. |
| `NPROC` | `512` | The same limit per user number, shared by sessions running side by side. |
| `TTL` | `none` | Time limit for a session, such as `4h`, or `none`. |
| `BUDGET` | `500` | Model requests a session may make. |
| `TMP_SIZE` | `1g` | Size of `/tmp` in the container, held in memory. |
| `HOME_SIZE` | `1g` | Size of the agent's home folder, held in memory. |
| `WORKSPACE_SIZE` | `4g` | One session's share of the disk store. |
| `WORKSPACE_DRIVER` | `auto` | `auto`, `local` (disk store) or `memory`. |
| `STORE` | empty | Path of the disk store. Filled in by itself when a store exists at the usual path. |
| `STORE_DEVICE` | empty | The store's block device. Only needed for `--io-limit`. |
| `OUT_DIR` | `$HOME/agent-sandbox-out` | Where `export` writes. |

## Files and folders

On the VM, with the account and paths used in [Install](01-install.md):

| Path | What it is |
|---|---|
| `~/agent-sandbox/` | This project. Run commands from here. |
| `~/.config/agent-sandbox/settings` | Your settings. |
| `~/.config/agent-sandbox/allowlist.local` | Sites you added with `allow`. |
| `~/.local/state/agent-sandbox/` | One folder per session with its records. Holds no credential. |
| `~/agent-sandbox-out/<session>/repo.git` | The exported, reviewed copy of a session's work. |
| `/var/lib/agent-sandbox-store/` | The disk store, where workspaces are kept. |
| `/var/lib/agent-sandbox-store.img` | The 20 GB file that holds the disk store. |
| `/etc/systemd/system/user@.service.d/delegate.conf` | Lets ordinary users set resource limits (install step 5). |
| `/etc/sysctl.d/60-agent-sandbox-core.conf` | Ubuntu only: switches the crash reporter off (install step 8). |
| `/usr/local/bin/gitleaks` | The secret scanner (install step 7). |
| `~/.local/share/keyrings/` | The keyring files of the account. |

In this repository:

| Path | What it is |
|---|---|
| `VERSION` | The version of agent-sandbox. |
| `images/PINS` | The pinned base images. |
| `policy/allowlist.base.txt` | Sites every agent may reach. |
| `policy/never-allow.txt` | Sites that can never be allowed. |
| `policy/presets/` | Named groups of sites for `allow --preset`. |
| `policy/runs-later.txt` | Which changed files `export` lists under RUNS LATER. |
| `agents/<name>/` | One folder per agent. |
| `services/<name>/service.conf` | One file per service. |

Inside the agent's container, the repository is at `/workspace/repo`.

## Network and ports

**agent-sandbox opens no network port on the VM.** There is no web page or
service to connect to from outside. You use it through the SSH login to the
VM, and nothing else needs to be reachable. This guide makes no changes to
the VM's firewall.

Inside a session, on private networks that exist only for that session:

| What | Port | Who can reach it |
|---|---|---|
| The proxy | 3128 | The agent, the credential sidecar and the git relay |
| Outgoing connections through the proxy | 443 (HTTPS) only, unless you allow another port | Sites on the allowlist |
| PostgreSQL, with `--service postgres:16` | 5432 | The agent |
| Redis, with `--service redis:7` | 6379 | The agent |

Containers of a session are named `<session>-agent`, `<session>-proxy`,
`<session>-credsidecar`, `<session>-keeper` and, when used,
`<session>-gitrelay` and `<session>-svc-...`. Each carries the label
`agent-sandbox.session`.

## For developers: what the tests need

`make test` needs `make`, `bash`, `git`, `jq`, `shellcheck` and Node.js
**22 or newer** (`tests/sidecar/run.sh` refuses anything older). None of
them is needed to use the sandbox. Without `shellcheck`, the lint step and
the tests under `tests/images` and `tests/verify` fail.

**Debian 13 and Ubuntu 26.04:**

```bash
sudo apt install -y make shellcheck nodejs jq git
```

**Fedora:**

```bash
sudo dnf install -y make ShellCheck nodejs jq git
```

These package names are the ones in the project's own test plan.

> **Open question.** The project's record of its Debian 13 test machine
> lists Node.js 20 there, which is older than the sidecar tests accept. If
> `node --version` prints a number below 22 after the command above, those
> tests stop with `Node 22 or newer is needed`, and Node.js has to come
> from somewhere other than the system's package. This guide does not
> cover that.

## Known limitations

These are stated by the project in
[What has been verified](08-verification.md) or follow from how this guide
was written.

**Operating systems**

- **Ubuntu 26.04 LTS has not been tested.** The Ubuntu steps were written
  for Ubuntu's own packages and never run by the project. The project's
  automated tests that need no containers are set up to run on Ubuntu 24.04
  (`.github/workflows/ci.yml`); they do not test the protections.
- **Debian 13 is the only system on which the protections were tested**,
  with Podman 5.4.2, on an x86-64 machine with 8 GB of memory.
- **Fedora and macOS have not been tested.** The Fedora commands and the
  macOS section come from the project's earlier notes. On Fedora, SELinux
  confinement of the containers (barrier B05) is the part with no real run
  behind it. On macOS everything is unproven, the Keychain in particular,
  and there is no disk store.
- **The package lists assume an unmodified system** and were extended for
  that (`libpam-systemd`, `adduser`, `iproute2`, `procps`, `nano`,
  `software-properties-common`; on Fedora `tar`, `gzip`, `iproute`,
  `procps-ng`, `nano`, `e2fsprogs`, `util-linux`). The additions were
  chosen by reading which programs the scripts and these guides call. They
  have not been installed on any of the systems.
- On Debian and Ubuntu, one optional protection layer (SELinux
  confinement, barrier B05) is absent. Doctor reports this as a warning.

**Features not tested on a real machine**

- `resume` after a real restart, and sessions that outlive a restart.
- The automatic renewal of a Codex subscription login.
- Every API-key route, and OpenCode as a whole.
- Carrying work from one agent to another straight from an export
  ("way B").
- Restoring settings from a backup, and restoring a VM snapshot.
- Everything under `extras/`: the host auditing rules and the VM recipes.

**By design**

- A session holds one repository and one agent.
- There is no `status`, `list` or `stop` command, and no built-in backup.
- Only committed work leaves a session.
- The request limit (`--budget`) counts requests, not money, and starts
  again from zero when a session's containers are restarted.
- Logs are capped at 10 MB per container and deleted with the session.
- The sandbox cannot stop an agent from writing harmful changes into files
  that run later on your machine. Reading the RUNS LATER section of each
  export is your job.
- The sandbox does not protect against a bug in the operating system's
  kernel. That is why the account has no `sudo`, why the VM holds nothing
  of value, and why system updates matter.

The full list of what is and is not protected is in the
[Threat model](00-threat-model.md#what-this-does-not-protect-against).

## Open questions

These could not be settled from the repository and need the project
owner's review.

1. **The download address.** [Install, step 11](01-install.md#11-download-agent-sandbox)
   uses `https://gitlab.nightadapt.org/vbox_code/agent-sandbox-bundle`, as
   given by the project owner. It was not contacted while writing this
   guide. If the repository is private, a new VM cannot download it without
   a login, and this guide does not cover that case.
2. **Ubuntu 26.04 package names.** The package list is the one written for
   Ubuntu 24.04 and newer. Whether every package has the same name on
   26.04, and whether `universe` still needs to be switched on, was not
   confirmed.
3. **gitleaks on Ubuntu 26.04.** Whether Ubuntu's own package is 8.18 or
   newer is unknown, so the guide installs the project's tested release on
   both systems.
4. **The crash reporter on Ubuntu 26.04.** Step 8 was written for Ubuntu
   24.04's `apport`. Whether 26.04 behaves the same was not confirmed. The
   doctor's warning is the check.
5. **Pinned images on ARM.** `images/PINS` is already filled in. Whether the
   recorded fingerprints work on `aarch64` machines was not confirmed.
6. **Stale comments.** `images/PINS` and the two `service.conf` files still
   say the values "ship as UNPINNED", but the repository has them pinned.
   The guide follows the files' actual contents.
7. **Installing Claude Code and Codex on the workstation.** The previous
   guide gave download commands for these vendor tools. They cannot be
   verified from this repository, so the guide points to the vendors' own
   instructions instead.
