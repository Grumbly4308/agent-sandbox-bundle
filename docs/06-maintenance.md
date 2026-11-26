# Maintenance

This page covers the upkeep of a working installation: checking its health,
updating it, protecting your work, reading its logs, looking after
credentials and tidying up.

Each block says where to type it: **VM, as admin**, **VM, as sandboxer**
(inside `~/agent-sandbox`), or **Workstation**. Commands are the same on
Debian 13 and Ubuntu 26.04 unless a block names one of them.

## A routine

| When | Task | Section |
|---|---|---|
| After each session | Export, read, push, destroy | [Tidy up](#tidy-up) |
| Every week or two | Update the operating system | [Update the operating system](#update-the-operating-system) |
| When the sandbox tells you a newer agent program exists, or when the project publishes changes | Update agent-sandbox | [Update agent-sandbox and the agent programs](#update-agent-sandbox-and-the-agent-programs) |
| After any update or restart | Run the doctor | [Check the health of the machine](#check-the-health-of-the-machine) |
| Before a stored Claude token is a year old | Replace it | [Look after credentials](#look-after-credentials) |

## Check the health of the machine

**VM, as sandboxer:**

```bash
./sandbox doctor
```

**You should see, as the last line:** `This host is ready.`

The doctor only examines. A `FAIL` line comes with a `fix:` line; a `warn`
line is for you to judge. [Install, step 9](01-install.md#9-check-the-machine-with-the-doctor)
explains the lines you are likely to meet.

### Test the protections of a running session

```bash
./sandbox verify
```

This tries each known way out of the session, from inside and from outside,
and prints one line per attempt starting `PASS`, `FAIL` or `SKIP`. It takes
longer than the check at start, because it also fills the memory-backed
folders and starts programs up to the limit.

**You should see, as the last line:** a count such as `75 passed, 0 failed,
10 skipped for a stated reason.` Those were the numbers on the project's
test machine.

Conditions:

- Every container of the session must be running. Run it from a second
  terminal while the agent is open, or after `./sandbox resume`.
- The model credential must be in the keyring. For a session started by
  typing the credential, one check cannot be done and is counted as a
  failure. That is a limit of the test, not a fault in the session.

If a line says `FAIL` for another reason, stop using the session and see
[Troubleshooting](07-troubleshooting.md#a-barrier-check-says-fail).

## Update the operating system

The system's core, the kernel, is what keeps an agent inside its container.
Keep it current.

1. **VM, as sandboxer.** Bring out any work you want to keep:

   ```bash
   ./sandbox export
   ```

2. **VM, as admin (Debian 13 and Ubuntu 26.04):**

   ```bash
   sudo apt update
   sudo apt full-upgrade -y
   sudo reboot
   ```

   The first line fetches the list of updates, the second installs them,
   and the third restarts the VM so that a new kernel takes effect. Your
   connection closes; wait about a minute.

3. **VM, as sandboxer.** Log in again, then:

   ```bash
   cd ~/agent-sandbox
   ./sandbox doctor
   ```

After the restart, sessions are stopped.
[Everyday use](02-everyday-use.md#after-the-vm-restarts) describes getting
back into one. Because the system changed, the next `./sandbox run` checks
all protections again before it starts the agent.

> **Not tested.** Resuming a session after a restart has not been run on a
> real machine.

## Update agent-sandbox and the agent programs

There are two things to update, and one command sequence does both:

- **agent-sandbox itself**, which you downloaded with git.
- **The agent programs** inside the container images. Each `run` asks the
  public package registry whether a newer one exists and, if so, prints
  `warning: agents/<agent>/install.sh pins ... ; npm's latest is ... .
  ./sandbox upgrade moves the pin and rebuilds`.

> **Not tested.** The step that moves the agent programs to a newer version
> was written after the project's test on a real machine. Rebuilding all
> images with `upgrade` was run there.

Before you start, export and destroy your sessions. A session keeps using
the images it was started with.

**VM, as sandboxer.** One line at a time:

```bash
cd ~/agent-sandbox
git status --short
```

This lists files that differ from the published project. After an earlier
upgrade you will see lines such as ` M agents/claude/install.sh`. Those
were written by the upgrade itself. If you see **other** files, you changed
them; copy them somewhere safe before going on.

```bash
git checkout -- agents
```

This puts the files under `agents/` back as published, so that the next
line cannot collide with them. It discards the changes listed above.

```bash
git pull
```

This fetches the current version of agent-sandbox.

```bash
./sandbox upgrade
```

This looks up the newest version of each agent program you have an image
for, records it with the checksums of its files in
`agents/<agent>/install.sh`, and rebuilds every existing image from
scratch. Expect it to take a while.

```bash
./sandbox doctor
```

**You should see:**

- from `git pull`, no line containing `error` or `CONFLICT`;
- from `upgrade`, for each image, its name followed by lines such as
  `  claude 2.1.300 (unchanged)` or `  claude <old> -> <new>`;
- from `doctor`, `This host is ready.`

Useful to know:

- `./sandbox upgrade --keep-clis` rebuilds the images without looking for
  newer agent programs.
- `git diff agents` shows which versions and checksums the next build will
  accept. The build checks every downloaded file against them.
- `cat VERSION` prints the version of agent-sandbox you have.
  [CHANGELOG.md](../CHANGELOG.md) lists what changed.
- If `upgrade` stops with `the CLI pins were not moved`, nothing was
  changed. Read the lines above that message.

### The base images

The container images are built on two published base images. The file
`images/PINS` names each by an exact fingerprint, so a build always starts
from the same contents. The project fills these in; you do not need to do
anything.

The script `scripts/pin-images.sh` moves them to whatever is current. It
rewrites `images/PINS` and the files under `services/`. Use it only if you
intend that, and follow it with `./sandbox upgrade --keep-clis`. The
fingerprints in the project were recorded on an x86-64 machine; whether
they work unchanged on an ARM machine has not been checked.

### The secret scanner

gitleaks was installed by hand, so system updates do not touch it. To move
to another release, repeat
[Install, step 7](01-install.md#7-install-the-secret-scanner) with the new
version number in place of `8.30.1` everywhere in that step. The sandbox
needs 8.18 or newer; 8.30.1 is the release the project ran.

## Back up and restore

agent-sandbox has no backup or restore command. It is built to be thrown
away: a session is temporary, and so is the VM. What needs protecting is
your work, and the way to protect it is to get it off the VM.

| What | Where on the VM | What to do |
|---|---|---|
| The agent's work in a session | The session's workspace | `./sandbox export`. Work that is not committed and exported exists nowhere else. |
| Exported work | `~/agent-sandbox-out/<session>/repo.git` | Push it, or fetch it from your workstation. |
| Your settings | `~/.config/agent-sandbox/settings` | Copy to your workstation if you changed them. |
| Sites you allowed | `~/.config/agent-sandbox/allowlist.local` | Copy to your workstation. |
| The model credential | The keyring | Do not copy it. Create a new one on a new VM. |
| Session records | `~/.local/state/agent-sandbox/` | Nothing to back up. They are of no use without the session's containers. |

### Copy exported work to your workstation

**Workstation,** inside your own copy of the repository:

```bash
git fetch sandboxer@<vm-address>:agent-sandbox-out/<session>/repo.git agent/<session>
git branch agent/<session> FETCH_HEAD
```

The first line collects the branch. The second keeps it under its name in
your copy.

### Copy your settings to your workstation

**Workstation:**

```bash
scp sandboxer@<vm-address>:.config/agent-sandbox/settings agent-sandbox-settings.txt
scp sandboxer@<vm-address>:.config/agent-sandbox/allowlist.local agent-sandbox-allowlist.txt
```

The second line answers `No such file or directory` if you never used
`./sandbox allow`. Neither file holds a credential.

### Restore on a new VM

> **Not tested.** These steps follow from where the sandbox reads its
> files. Nobody has run them.

1. Set up the new VM with [Install](01-install.md), through step 9. Running
   the doctor there creates the settings folder.
2. **Workstation:**

   ```bash
   scp agent-sandbox-settings.txt sandboxer@<vm-address>:.config/agent-sandbox/settings
   scp agent-sandbox-allowlist.txt sandboxer@<vm-address>:.config/agent-sandbox/allowlist.local
   ```

3. **VM, as sandboxer:** run `./sandbox doctor` and read every line.
4. Create the keyring and store the credential again
   ([Install, steps 10 and 11](01-install.md#10-optional-create-a-keyring)).

Sessions cannot be moved to another VM. Export their work instead.

## Logs

Each container of a session writes a log. Podman collects the logs from
outside the containers, so the agent cannot edit them.

**VM, as sandboxer:**

```bash
./sandbox logs proxy
```

| Command | What the log holds |
|---|---|
| `./sandbox logs proxy` | One line for each network request: when, which site, and whether it was let through. Refused requests show `403`. |
| `./sandbox logs sidecar` | One line for each model request: when, which model, the result, how many requests are left in the budget, and any web search made. No credential is ever written. |
| `./sandbox logs agent` | Whatever the agent's own program printed. Treat it as written by the agent. |
| `./sandbox logs service` | The output of databases started with `--service`. |
| `./sandbox logs relay` | Only with `--git-relay`: what the agent tried to push. |

`./sandbox logs` with no word after it shows the proxy's log. Each command
prints the whole log once; it does not follow along.

With more than one session:

```bash
SANDBOX_SESSION=<session> ./sandbox logs proxy
```

Limits to know:

- **Only the proxy's and the helper's logs are a record of what happened.**
  The agent's log is whatever the agent chose to print.
- **Each log is limited to 10 MB.** An agent that causes a great deal of
  logging can push older lines out.
- **Logs go when the session goes.** `destroy` removes them. To keep one,
  save it to a file first:

  ```bash
  ./sandbox logs proxy > ~/proxy-log.txt
  ```

Two more places hold diagnostic notes, inside
`~/.local/state/agent-sandbox/<session>/`: the file `watchdog.log` and, if
a session was stopped for growing too large, the file `stopped`.

The folder `extras/host-audit/` contains optional rule files for three
auditing tools. They need administrator rights, they only record and stop
nothing, and their own headers say they were never loaded or tested.

## Look after credentials

[Credentials](03-credentials.md) has the instructions. The recurring tasks:

| Task | When |
|---|---|
| Replace the stored Claude subscription token | Before it is a year old. Run `claude setup-token` and `./sandbox login` again. |
| Revoke the model credential | When the VM is deleted or lost, or you suspect a leak. |
| Delete git tokens you created for sessions | When each session is finished. |
| Check the billing settings of the model account | Now and then. |
| Type the keyring password | After each restart; the sandbox asks. |

## Tidy up

**See which sessions exist:**

```bash
ls -d ~/.local/state/agent-sandbox/asb-*
```

**See how full the disk store is:**

```bash
df -h /var/lib/agent-sandbox-store
```

**Remove one finished session.** Export first; `destroy` asks nothing.

```bash
./sandbox export
./sandbox destroy
```

**Remove all sessions:**

> **Warning.** This deletes the workspace of every session, exported or
> not, without asking.

```bash
./sandbox destroy --all
```

**Delete an export** you no longer need. List them first:

```bash
ls ~/agent-sandbox-out/
```

Then delete one, replacing the placeholder with a name from that list:

```bash
rm -rf ~/agent-sandbox-out/<session>
```

> **Warning.** `rm -rf` deletes without asking and cannot be undone. Check
> the name before you press Enter.

## When you no longer need the VM

1. Export, and push or fetch, the work you want.
2. Revoke the model credential
   ([Credentials](03-credentials.md#revoke-or-replace-a-credential)).
3. Delete the git tokens you made.
4. Delete the VM with your provider's tools.

Next: [Troubleshooting](07-troubleshooting.md).
