# Troubleshooting

Each entry below has three parts: the **symptom** you see, a **safe check**
that only looks and changes nothing, and the **next step**.

Start here, whatever the problem is.

**VM, sandboxer**, inside `~/agent-sandbox`:

```bash
./sandbox doctor
```

It prints one line per check and, under each `FAIL`, a `fix:` line.

> **Ground rules.** Do not switch off a check or a protection to get past
> an error. Do not delete files or run a command you do not understand. If
> an entry here does not match what you see, stop and ask for help with the
> exact message.

Unless an entry names one system, it applies to Debian 13, Ubuntu 26.04
and Fedora alike. The failures the project met on its first real run, with
causes and fixes, are recorded in
[the archive](archive/phase-b/results.md).

## Contents

- [Logging in and the account](#logging-in-and-the-account)
- [Podman and the doctor](#podman-and-the-doctor)
- [The keyring and `login`](#the-keyring-and-login)
- [Starting a session](#starting-a-session)
- [Inside a session](#inside-a-session)
- [Getting back into a session](#getting-back-into-a-session)
- [Export and push](#export-and-push)
- [The disk store](#the-disk-store)
- [Updating](#updating)
- [Fedora and macOS](#fedora-and-macos)

---

## Logging in and the account

### `ssh sandbox` is refused

- **Symptom:** `Permission denied (publickey)` when you connect as
  `sandboxer`.
- **Safe check (VM, admin):**
  `sudo ls -l /home/sandboxer/.ssh/authorized_keys`. The file should exist
  and its owner should be `sandboxer`.
- **Next step:** if it is missing or owned by someone else, repeat the two
  `sudo install` lines in
  [Install, step 4](01-install.md#4-create-the-sandbox-account).

### `XDG_RUNTIME_DIR` is empty

- **Symptom:** `echo "$XDG_RUNTIME_DIR"` prints an empty line, or Podman
  complains about a missing runtime directory or session bus.
- **Safe check:** `whoami`, and think about how you logged in.
- **Next step:** you reached the account with `su` or `sudo -u` rather than
  by SSH. Log out completely and connect with `ssh sandbox`
  ([Install, step 9](01-install.md#9-restart-then-log-in-as-sandboxer)).

### The sandbox says `refusing to run as root`

- **Symptom:** every `./sandbox` command stops with that message.
- **Safe check:** `whoami`.
- **Next step:** log in as `sandboxer`. There is no override, by design.

## Podman and the doctor

### Podman is too old

- **Symptom:** doctor says `Podman ... is too old (4.4 or newer is needed)`.
- **Safe check:** `podman --version` and `cat /etc/os-release`.
- **Next step:** use a VM with Debian 13, Ubuntu 26.04 or Fedora 41 or
  newer. Do not install
  Podman from an unofficial source to get around this.

### Podman uses the cni network backend

- **Symptom:** doctor says `Podman uses the 'cni' network backend, not
  netavark`, or step 10 of the install printed `cni`.
- **Safe check:** `podman info --format '{{.Host.NetworkBackend}}'` and
  `podman ps -a`.
- **Next step:** read the `fix:` line doctor prints. On a **new** account
  with no containers, the project's recorded fix is:

  ```bash
  mkdir -p ~/.config/containers
  printf '[network]\nnetwork_backend = "netavark"\n' > ~/.config/containers/containers.conf
  podman system reset --force
  podman info --format '{{.Host.NetworkBackend}}'
  ```

  > **Warning.** `podman system reset` deletes **all** of this account's
  > containers, images and volumes, including session workspaces that are
  > not on the disk store. Only run it when `podman ps -a` shows nothing you
  > need, and export any session first.

### Doctor says `your user may not set limits for ...`

- **Symptom:** a `FAIL` line with those words.
- **Safe check (VM, admin):**
  `cat /etc/systemd/system/user@.service.d/delegate.conf`.
- **Next step:** if the file is missing, do
  [Install, step 5](01-install.md#5-let-that-account-set-resource-limits).
  Then log out of `sandboxer` and back in.

### Doctor says the subordinate range does not reach 61003

- **Symptom:** a `FAIL` line containing `range does not reach 61003`.
- **Safe check (VM, admin):** `grep sandboxer /etc/subuid /etc/subgid`.
- **Next step:**
  - **No line is printed:** add a range that overlaps no other line in
    those files, as in
    [Install, step 4](01-install.md#4-create-the-sandbox-account).
  - **A line is printed but its last number is below 65536:** it is too
    small. As admin, remove it and add a full-size one, replacing `<start>`
    and `<end>` with the first number on the existing line and that number
    plus the count, minus one:

    ```bash
    sudo usermod --del-subuids <start>-<end> --del-subgids <start>-<end> sandboxer
    sudo usermod --add-subuids 300000-365535 --add-subgids 300000-365535 sandboxer
    ```

  - Then, as `sandboxer`: `podman system migrate`.

### Podman fails with `newuidmap: write to uid_map failed`

- **Symptom:** every Podman command fails with
  `newuidmap: write to uid_map failed: Invalid argument`.
- **Safe check (VM, admin):** `grep sandboxer /etc/subuid /etc/subgid`. You
  will see **two** lines for `sandboxer` in a file, with overlapping
  numbers.
- **Next step:** keep one line per file. As admin, remove the extra one
  with `sudo usermod --del-subuids <start>-<end> --del-subgids
  <start>-<end> sandboxer`, using the numbers of the line to remove. Then,
  as `sandboxer`: `podman system migrate`.

### Doctor warns `crashes are piped to ...`

- **Symptom:** a `warn` line with those words.
- **Safe check:** `cat /proc/sys/kernel/core_pattern`.
- **Next step:** on Ubuntu, do
  [Install, step 8](01-install.md#8-ubuntu-only-switch-off-the-crash-reporter).
  On Debian, the warn line itself names the command for an admin to run.

### Doctor warns about SELinux and AppArmor

- **Symptom:** `no SELinux on this host, and rootless Podman applies no
  AppArmor profile: barrier B05 is absent here`.
- **Next step:** none. This is expected on Debian and Ubuntu, and does not
  appear on Fedora, where SELinux is on. It means one
  optional extra layer is not present; the others do not depend on it.

## The keyring and `login`

### `your account has no keyring`

- **Symptom:** doctor or `login` prints those words.
- **Safe check:** `./sandbox doctor` and read the keyring line.
- **Next step:** `scripts/keyring-unlock.py`
  ([Install, step 13](01-install.md#13-create-a-keyring)). At a terminal,
  `login` and `run` also offer to create one.

### `your keyring is locked`

- **Symptom:** those words, usually after a restart.
- **Next step:** this is normal after every restart. `run`, `resume` and
  `login` ask `Keyring password:` themselves. To unlock by hand:
  `scripts/keyring-unlock.py`.

### The keyring password is not accepted

- **Symptom:** `that is not the keyring's password`.
- **Safe check:** try again slowly, or paste from your password manager.
  Check that Caps Lock is off.
- **Next step:** there is no way to recover a forgotten keyring password.
  You have two choices:
  - **Go without the keyring.** `run` asks for the model credential at each
    start when the keyring will not open.
  - **Make a new keyring.** The script prints the exact commands to do
    this when the password is wrong. They delete the old keyring file, so
    everything stored in it is lost and you must run `./sandbox login`
    again afterwards. Do this only if the keyring holds nothing else you
    need.

### `secret-tool: Cannot create an item in a locked collection`

- **Symptom:** that message from `login`.
- **Next step:** the keyring is missing or locked; see the two entries
  above.

## Starting a session

### `the session may use up to N of memory and this host has M`

- **Symptom:** `run` refuses with that message.
- **Safe check:** `free -h`, and `ls -d ~/.local/state/agent-sandbox/asb-*`
  to see whether another session is holding memory.
- **Next step:** to get back into a session you already have, use
  `./sandbox resume`, which needs no new memory. Otherwise destroy a
  session you no longer need (export it first), or start with a lower
  `--mem`, for example `--mem 2g`.

### `there is more than one session`

- **Symptom:** a command refuses and lists session names.
- **Next step:** put the one you mean in front:
  `SANDBOX_SESSION=<session> ./sandbox export`. See
  [More than one session](02-everyday-use.md#more-than-one-session).

### `there is no session`

- **Symptom:** a command other than `run` prints that.
- **Safe check:** `ls -d ~/.local/state/agent-sandbox/asb-*` and
  `ls ~/agent-sandbox-out/`.
- **Next step:** the session was destroyed. Start a new one with `run`. An
  earlier export, if you made one, is still in `~/agent-sandbox-out/`.

### `could not clone https://...` with `--git-token`

- **Symptom:** `run` stops while copying the repository.
- **Safe check:** on GitHub, open the token's page and check its expiry
  date and which repository it covers.
- **Next step:** create a new fine-grained token with **Contents** access
  on that one repository
  ([Everyday use](02-everyday-use.md#option-1-a-token-for-one-repository-for-one-session)).

### `--git-token is for pushing to an https:// repository`

- **Symptom:** `run` refuses the option.
- **Next step:** give `run` the repository's `https://` address. A token
  cannot be used with an `ssh` address or with a folder that has no remote
  address.

### `the repository's HEAD points at no commit, but it has branches`

- **Symptom:** `run` refuses a repository you pushed to the VM (option 2).
- **Next step:** the empty repository was created with a different branch
  name than the one you pushed. The message prints a
  `git ... symbolic-ref` command that points it at your branch. Run that
  command, then `run` again.

### `images/PINS still has UNPINNED base images`

- **Next step:** `scripts/pin-images.sh`. See
  [About pinned images](06-maintenance.md#about-pinned-images).

### A barrier check fails at start

- **Symptom:** during `checking the barriers`, a line says `FAIL` and the
  session is not started. Or `./sandbox verify` prints a `FAIL`.
- **Safe check:** read the `FAIL` line and the `fix:` line under it. Run
  `./sandbox doctor`.
- **Next step:** follow the `fix:` line. **Do not work around it.** A
  failed barrier means one of the protections does not hold on this VM. If
  the fix does not help, do not use the sandbox on this VM; keep the output
  and report it to the project.

## Inside a session

### A download fails with 403

- **Symptom:** a package install or download inside the session fails with
  `403`.
- **Safe check:** `./sandbox logs proxy` and look for `TCP_DENIED/403`. The
  line names the site.
- **Next step:** if the agent should have that site,
  `./sandbox allow <host> --reason "<why>"`. It applies at once. See
  [Network access](04-network-access.md).

### `Could not resolve host`

- **Next step:** expected for any program that does not use the proxy. See
  [Network access](04-network-access.md#things-that-look-like-faults-but-are-intended).

### `git push` fails inside the session

- **Next step:** by design; there is no git credential inside. Use
  `./sandbox export` and `./sandbox push`.

### The agent says it is not logged in, or model requests fail

- **Safe check:** `./sandbox logs sidecar` and look at the status numbers.
- **Next step:**
  - `503` with `sandbox_credential_not_loaded`: the credential was never
    loaded. Run `./sandbox login`, then start again.
  - `403` with `sandbox_credential_rejected`: the vendor refused it. It was
    revoked or has expired; store a new one
    ([Credentials](03-credentials.md#revoking-and-replacing-a-credential)).
  - `403` with `sandbox_budget_exhausted`: the session used all its model
    requests. Start the next session with a larger `--budget`.

### `No space left on device` in the workspace

- **Safe check:** `df -h /var/lib/agent-sandbox-store`.
- **Next step:** the disk store is full. Export and destroy sessions you no
  longer need.

### The session stopped: `its workspace grew past --workspace-size`

- **Next step:** the work is still there. Run `./sandbox export`. Start the
  next session with a larger share, for example `--workspace-size 8g`.

### `Resource temporarily unavailable`

- **Symptom:** programs inside the session stop starting.
- **Next step:** the session reached its limit on running programs. Start
  the next session with a higher `--pids`. If several sessions run at once
  they also share the `NPROC` limit in your
  [settings file](09-reference.md#settings).

### Chromium will not start

- **Next step:** in the `full` toolchain it must be run with its
  `--no-sandbox` option. See
  [Agents, toolchains and services](05-agents-and-toolchains.md#toolchains-what-is-installed-beside-the-agent).

### A build tries to start a container

- **Next step:** not possible inside the sandbox, by design. See
  [What does not work inside](05-agents-and-toolchains.md#what-does-not-work-inside-the-sandbox-on-purpose).

## Getting back into a session

`./sandbox resume` is the answer to "the agent exited", "the time limit
passed", "the VM restarted" and "I closed the terminal".

### `the agent container ... is not running`

- **Symptom:** `./sandbox shell` prints that.
- **Next step:** `./sandbox resume` starts the session again. The work is
  still there.

### `held its workspace in memory, and this host has rebooted since`

- **Safe check:** `df -h /var/lib/agent-sandbox-store`.
- **Next step:** the session had no disk store, so its workspace was in
  memory and the restart emptied it. There is nothing to recover. Run
  `./sandbox destroy`, set up the disk store
  ([Install, step 6](01-install.md#6-create-the-disk-store)), and start
  again.

### `container ... is gone; the session cannot be resumed`

- **Next step:** something removed one of the session's containers. Run
  `./sandbox export` to bring out what is left, then `./sandbox destroy`.

### `there is no session` after a restart

- **Safe check:** `ls /var/lib/agent-sandbox-store/`.
- **Next step:** this can happen for a session started by version 2.0.0 as
  first released, which kept its records where a restart erased them. If a
  folder named after the session is listed, its files are still on the
  store. Read them with `podman unshare ls
  /var/lib/agent-sandbox-store/<session>/repo`, and copy out what you need
  with `podman unshare cp -r /var/lib/agent-sandbox-store/<session>/repo
  ~/rescued`. Only after that, `./sandbox destroy --all` removes what is
  left. That command deletes **every** session.

## Export and push

### The export has none of the agent's work in it

- **Symptom:** `export` prints that uncommitted changes `are NOT in this
  bundle`, or the diff is empty.
- **Next step:** only commits leave a session. Either
  `./sandbox resume` and ask the agent to commit, or run
  `./sandbox export --commit`, which saves everything uncommitted as one
  commit under your name and then exports. The session must be running for
  that; `resume` first if it is not.

### `export --commit` refuses

- **Symptom:** it says the workspace has another branch or `a detached
  HEAD` checked out, `not the session branch`, and that nothing was
  committed.
- **Next step:** the agent switched branches. Go back in with
  `./sandbox resume` and ask the agent to put its work on the session
  branch (`agent/<session>`) and commit it there.

### Export did not change my repository

- **Next step:** it is not meant to. `export` writes a reviewed copy to
  `~/agent-sandbox-out/<session>/repo.git`. `./sandbox push` is what sends
  it on.

### `push` refuses

| The message mentions | Why | Next step |
|---|---|---|
| `nothing has been exported ... yet` | `push` sends only what `export` has reviewed. | Run `./sandbox export` and read it first. |
| `the secret scan did not pass (SCAN=not-run)` | gitleaks is missing or too old, so no secret scan ran. | Install it ([Install, step 7](01-install.md#7-install-gitleaks)), then `./sandbox export` again. |
| `the secret scan did not pass (SCAN=failed)` | The scan found something that looks like a secret in the agent's commits. | Read the scan's findings in the export output. Do not push. Have the agent remove the secret in a new session, or discard the work. If the secret is real, revoke it. |
| attribution | A commit carries AI attribution that export could not remove. | Have the agent redo the commit in a new session. |
| `the agent rewrote history below the starting commit` | The branch no longer continues from where the session started. | Read the whole export carefully. The message names the exported repository, from which you can push by hand if that is really what you want. |

### `the session's git token is gone`

- **Symptom:** a warning with those words, after a restart or a time limit.
- **Next step:** the `--git-token` was held in memory and is forgotten. The
  warning says `push` and `pr` will ask for one. Or collect the branch from
  your workstation instead
  ([Everyday use](02-everyday-use.md#send-the-work-to-github-or-gitlab)).

## The disk store

### Doctor warns `no disk store is set up`

- **Safe check:** `df -h /var/lib/agent-sandbox-store`. The `Filesystem`
  column should start with `/dev/loop`.
- **Next step:** if it shows the VM's main disk, the store is not mounted.
  As admin, run `sudo mount /var/lib/agent-sandbox-store` and read any
  error. If the folder does not exist at all, do
  [Install, step 6](01-install.md#6-create-the-disk-store).

### `an ordinary directory, not a filesystem of its own`

- **Symptom:** `run` or doctor refuses the store, often after a restart.
- **Safe check (VM, admin):** `grep agent-sandbox-store /etc/fstab`. It
  should print exactly one line.
- **Next step:** the store did not mount at start-up. As admin,
  `sudo mount /var/lib/agent-sandbox-store`. If no line was printed, the
  `/etc/fstab` line from
  [Install, step 6](01-install.md#6-create-the-disk-store) is missing.

### The store belongs to someone else

- **Symptom:** doctor says the disk store `belongs to uid ..., not to you`.
- **Next step:** as admin, `sudo chown sandboxer: /var/lib/agent-sandbox-store`.

## Updating

### `git pull` reports a conflict or local changes

- **Safe check:** `git status` lists the files that differ.
- **Next step:** if the files are under `images/`, `services/` or
  `agents/`, they were rewritten by the update tools. Follow the order in
  [Update agent-sandbox](06-maintenance.md#update-agent-sandbox), which
  puts them back first. If other files are listed, you changed them; copy
  them elsewhere before going on.

### `upgrade` says `the CLI pins were not moved`

- **Symptom:** `./sandbox upgrade` stops before rebuilding.
- **Safe check:** read the lines above the message; they say what the
  package registry answered.
- **Next step:** nothing was changed. Try again later, or rebuild from the
  recorded versions with `./sandbox upgrade --keep-clis`.

### `there is no agent-sandbox image here yet`

- **Next step:** nothing has been built yet, so there is nothing to
  upgrade. `./sandbox run` builds what it needs.

## Fedora and macOS

Neither has been run by the project, so these entries come from the code
and the project's notes rather than from experience.

### Fedora: the workspace cannot be written, `Permission denied`

- **Safe check (VM, admin):** `ls -dZ /var/lib/agent-sandbox-store`. The
  label should contain `container_file_t`.
- **Next step:** if it does not, run the two Fedora-only lines in
  [Install, step 6](01-install.md#6-create-the-disk-store).

### Fedora: `ssh sandbox` is refused although the key file is there

- **Next step:** as admin, `sudo restorecon -R /home/sandboxer/.ssh`
  ([Install, step 4](01-install.md#4-create-the-sandbox-account)).

### macOS: `run` says the session does not fit in memory

- **Safe check:** `podman machine list` shows how much memory Podman's VM
  has.
- **Next step:** workspaces are held in memory on a Mac, so one default
  session needs about 11 GB. Give the VM that with
  `podman machine set --memory 12288` (stop the machine first with
  `podman machine stop`, then start it again), or lower `MEM` and
  `WORKSPACE_SIZE` in your [settings](09-reference.md#settings).

### macOS: doctor fails because a disk store is set

- **Next step:** there is no disk store on a Mac yet. Remove the `STORE`
  line's value from your settings file, as the `fix:` line says.

## Still stuck

Collect these before asking for help. None of them contains a credential,
but read them through before sharing, and remove anything private such as
repository names.

```bash
cat VERSION
cat /etc/os-release
podman --version
./sandbox doctor
```
