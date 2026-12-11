# Troubleshooting

Each entry has three parts:

- **You see:** what appears on the screen.
- **Check:** something safe to look at. Checks only read; they change
  nothing.
- **Then:** what to do next.

Entries marked **(seen)** come from the project's records of its run on a
real Debian 13 machine. The others come from what the programs check and
print.

**Start here, whatever the problem.** On the VM, as `sandboxer`, inside
`~/agent-sandbox`:

```bash
./sandbox doctor
```

> **Ground rules.**
>
> - Do not switch off a check or a protection to get past an error.
> - Do not delete files, or run a command you do not understand, to make an
>   error go away.
> - Run `./sandbox export` before anything that removes a session.
> - If nothing here matches, stop and ask for help with the exact message.

## Find your problem

- [Logging in](#logging-in)
- [Podman problems](#podman-problems)
- [The doctor reports a FAIL](#the-doctor-reports-a-fail)
- [The keyring and the model credential](#the-keyring-and-the-model-credential)
- [Starting a session](#starting-a-session)
- [Inside a session](#inside-a-session)
- [Getting back into a session](#getting-back-into-a-session)
- [Export and push](#export-and-push)
- [The disk store](#the-disk-store)
- [Updating](#updating)
- [Ask for help](#ask-for-help)

---

## Logging in

### `Permission denied (publickey)` when connecting as sandboxer

- **Check (VM, as admin):**
  `sudo ls -l /home/sandboxer/.ssh/authorized_keys`. The file should exist
  and its owner should be `sandboxer`.
- **Then:** if it is missing or has another owner, run the two `sudo
  install` lines of [Install, step 4](01-install.md#4-create-the-account-that-runs-the-sandbox)
  again.

### `refusing to run as root`

- **You see:** `error: refusing to run as root. Use an ordinary account
  without sudo; there is no override.`
- **Check:** `whoami`.
- **Then:** log in as `sandboxer`. This cannot be overridden.

## Podman problems

### `podman info` prints an error, or the doctor says `podman info failed`

- **Check:** `whoami`, and how you reached this account. Then
  `echo "$XDG_RUNTIME_DIR"`, which should print `/run/user/` and a number.
- **Then:** if that line is empty, you switched to the account with `su`
  or `sudo -u`. Log out completely and connect with
  `ssh sandboxer@<vm-address>`. If it is not empty, read the first line of
  Podman's own error; it names the cause.

### Podman does not use netavark

- **You see:** `Podman uses the '...' network backend, not netavark`.
- **Check:** `podman ps -a` and `podman images`, to see whether this
  account has anything to lose.
- **Then:** the doctor's fix is `install netavark and run 'podman system
  reset' (this deletes existing containers and images), or upgrade
  Podman`. The `netavark` package is installed in step 3.

  > **Warning.** `podman system reset` deletes every container, image and
  > volume of this account, including the workspace of any session that
  > is not on the disk store. Export every session first. On a new
  > account that has never run a session there is nothing to lose.

### `Podman is pointed at another machine`

- **Check:** `echo "$CONTAINER_HOST $CONTAINER_CONNECTION"`.
- **Then:** the sandbox only uses Podman on this machine. The doctor's fix
  is `unset CONTAINER_HOST CONTAINER_CONNECTION`.

### Every Podman command fails with `newuidmap: write to uid_map failed`

- **Check (VM, as admin):** `grep sandboxer /etc/subuid /etc/subgid`. Two
  lines for `sandboxer` in one file, with overlapping numbers, cause this.
  The project's changelog records it happening after a range was added to
  an account that already had one.
- **Then:** keep one line per file. As admin, remove the extra range with
  `sudo usermod --del-subuids <start>-<end> --del-subgids <start>-<end>
  sandboxer`, where `<start>` is the first number on the extra line and
  `<end>` is that number plus the second number, minus one. Then, as
  `sandboxer`, run `podman system migrate`.

## The doctor reports a FAIL

Every `FAIL` has a `fix:` line beneath it. The common ones on a new VM are
explained in [Install, step 9](01-install.md#9-check-the-machine-with-the-doctor).
Two need more room.

### The subordinate range does not reach 61003

- **You see:** `your subordinate UID range does not reach 61003`, or the
  same with `GID`.
- **Why:** the sandbox's containers run under user numbers 61000 to 61003.
  The account needs a block of spare numbers large enough to cover them.
- **Check (VM, as admin):** `grep sandboxer /etc/subuid /etc/subgid`.
- **Then:**
  - **Nothing is printed:** add a block that overlaps no other line in
    those two files. Look first with `cat /etc/subuid /etc/subgid`; each
    line reads `user:start:count`. If no line reaches into 300000 to
    365535:

    ```bash
    sudo usermod --add-subuids 300000-365535 --add-subgids 300000-365535 sandboxer
    ```

  - **A line is printed, but its last number is below 61004:** it is too
    small. Remove it first, as described under `newuidmap` above, then add
    the block. Never add a second line beside an existing one.
  - Afterwards, as `sandboxer`: `podman system migrate`, then
    `./sandbox doctor`.

### `this host uses cgroup v1`

- **Then:** the system cannot enforce the sandbox's memory and processor
  limits. Debian 13 and Ubuntu 26.04 do not start this way unless they
  were changed. This guide cannot help further; the doctor's fix line
  names the boot setting involved.

## The keyring and the model credential

### `secret-tool: The name org.freedesktop.secrets was not provided` (seen)

- **Why:** no keyring service is installed or running. An account reached
  only by SSH has none of its own accord.
- **Check:** `./sandbox doctor` and read the keyring lines.
- **Then:** make sure step 3's packages are installed (`gnome-keyring` in
  particular), log out and in again, then run `scripts/keyring-unlock.py`.

### `your account has no keyring`

- **Then:** `scripts/keyring-unlock.py`
  ([Install, step 10](01-install.md#10-optional-create-a-keyring)). Or go
  without: `run` then asks for the credential each time.

### `your keyring is locked`

- **Then:** normal after every restart. `run`, `resume` and `login` ask
  `Keyring password:` themselves. By hand: `scripts/keyring-unlock.py`.

### The keyring password is not accepted

- **You see:** `that is not the keyring's password.`
- **Check:** type it again slowly, or paste it from your password manager.
- **Then:** a forgotten password cannot be recovered. Either go without the
  keyring, or make a new one. The message itself prints the two commands
  that remove the old keyring. They delete everything stored in it, so use
  them only if it holds nothing else you need. Afterwards run
  `scripts/keyring-unlock.py` and `./sandbox login` again.

### The doctor shows `keyring tool (secret-tool) is present` and nothing more

- **Why:** the doctor could not ask the keyring service for its state. It
  prints no line in that case.
- **Check:** `echo "$DBUS_SESSION_BUS_ADDRESS"`. An empty line means this
  login has no session services.
- **Then:** log in by SSH directly as `sandboxer`, not with `su`.

### `that does not look like a token`

- **Why:** what was pasted has spaces, line breaks or other characters a
  token does not have, or is shorter than 8 characters.
- **Then:** copy the token again, taking care to select all of it and
  nothing more.

### The agent reports `403 the model vendor rejected the sandbox's credential` (seen)

- **Why:** the provider refused the credential. It is wrong, expired or
  revoked.
- **Then:** store a working one with `./sandbox login`, or type a working
  one at the next start. See [Credentials](03-credentials.md).

### The agent reports that the session has used its whole budget

- **You see:** `this sandbox session has used its whole budget of model
  requests.`
- **Then:** the session reached its request limit, 500 by default. Start
  the next session with a larger one, for example `--budget 1000`.

## Starting a session

### `the session may use up to ... of memory and running sessions already hold ...`

The sandbox adds up the memory limits of every session that is running,
adds the new one, and refuses if the total is more than the VM's memory.
The message gives all three figures and the shortfall. How much memory
happens to be free at that moment plays no part, so restarting the VM does
not change the answer.

- **Check:** `ls -d ~/.local/state/agent-sandbox/asb-*` to see which
  sessions exist.
- **Then:** to return to a session you already have, use
  `./sandbox resume`, which needs no new memory. Otherwise export and
  destroy a session you no longer need, or use the smaller settings in
  [Install, step 9](01-install.md#smaller-settings-for-a-vm-with-8-gb).
- **If your sessions rarely fill their limits:** you can let the sandbox
  promise more memory than the VM has. This line allows one and a half
  times:

  ```bash
  echo MEM_OVERCOMMIT=1.5 >> ~/.config/agent-sandbox/settings
  ```

  > **Warning.** Each session still keeps its own limit. But if several
  > fill their limits at once, the VM runs out of memory and the system
  > stops programs to recover. Work in a stopped program is lost.

### `warning: only ... of memory is free right now`

The session fits by the count above, but less memory is free at this
moment than the session may use. It starts anyway.

- **Check:** `free -h`, to see what is using the memory.
- **Then:** nothing, if the session will stay well under its limit.
  Otherwise close what is using the memory, or destroy a session.

### `could not clone ...`

- **Check:** can the `sandboxer` account reach that repository at all?
  With `--git-token`, check on your git service that the token has not
  expired and covers this repository.
- **Then:** correct the address or the token. The project's records note
  that a GitHub token needs read and write permission for the repository's
  **Contents**; a token with less was refused even for reading.

### `--git-token is for pushing to an https:// repository`

- **Then:** give `run` the repository's `https://` address. A token cannot
  be used with an SSH address, or with a folder that has no remote address.

### `the repository's HEAD points at no commit, but it has branches`

- **Why:** the empty repository on the VM was created with one branch name
  and you pushed another.
- **Then:** the message prints a `git ... symbolic-ref` command that points
  the repository at your branch. Run it, then `run` again.

### `... did not come up within 30 seconds` (seen, in an earlier version)

- **You see:** for example `the proxy did not come up within 30 seconds.
  Look at: ./sandbox logs`.
- **Then:** the session was removed again. Run the command once more. If
  it repeats, keep the output and ask for help.

### A barrier check says FAIL

- **You see:** during `checking the barriers`, a line starting `FAIL` with
  a `fix:` line under it, then `a barrier check failed, so the session was
  not started.`
- **Check:** read the `FAIL` line and its `fix:`. Run `./sandbox doctor`.
- **Then:** follow the `fix:` line. A failed check means one of the
  protections does not hold on this machine. Do not use the sandbox there
  until the check passes. Keep the output; it is what the project needs to
  see.

### `images/PINS: ... is still UNPINNED`

- **Then:** the file `images/PINS` has lost its contents. Restore it with
  `git checkout -- images/PINS`.

## Inside a session

### A download or package install fails with `403`

- **Check:** `./sandbox logs proxy` and look for lines showing `403`. They
  name the site that was refused.
- **Then:** if the agent should have that site:
  `./sandbox allow <host> --reason "<why>"`. See
  [Network access](04-network-access.md).

### `No space left on device`

- **Check:** `df -h /var/lib/agent-sandbox-store`.
- **Then:** the disk store is full. Export and destroy sessions you no
  longer need.

### The session stopped: `its workspace grew past --workspace-size`

- **Why:** each session may take 4 GB of the store by default. The sandbox
  checks every 30 seconds and stops a session that has gone over.
- **Then:** the work is still there. Run `./sandbox export`. Start the next
  session with a larger share, for example `--workspace-size 8g`.

### Programs inside the session stop starting

- **You see:** messages such as `Resource temporarily unavailable`.
- **Then:** the session reached its limit on running programs, 512 by
  default. Start the next session with a higher `--pids`.

### `git push` fails inside the session, or a site's name cannot be found

- **Then:** both are intended. See
  [Network access](04-network-access.md#things-that-look-like-faults-but-are-intended).

## Getting back into a session

### `the agent container of ... is not running`

- **Then:** `./sandbox resume` starts the session again. The work is still
  there.

### `held its workspace in memory, and this host has rebooted since: the work is gone`

- **Why:** the session had no disk store, so its work was in memory, and a
  restart cleared it.
- **Then:** there is nothing to recover. Run `./sandbox destroy`, set up
  the disk store ([Install, step 5](01-install.md#5-create-the-disk-store)),
  and start again.

### `container ... is gone; the session cannot be resumed`

- **Then:** one of the session's containers was removed. Run
  `./sandbox export` to bring out what is left, then `./sandbox destroy`.

### `there is no session`

- **Check:** `ls -d ~/.local/state/agent-sandbox/asb-*` and
  `ls ~/agent-sandbox-out/`.
- **Then:** the session was destroyed. An export, if you made one, is
  still in `~/agent-sandbox-out/`.

### `there is more than one session`

- **Then:** name the one you mean:
  `SANDBOX_SESSION=<session> ./sandbox resume`.

## Export and push

### Export says uncommitted changes `are NOT in this bundle`

- **Then:** only commits leave a session. `./sandbox resume` and ask the
  agent to commit, or run `./sandbox export --commit`.

### `export --commit` refuses: `not the session branch`

- **Why:** the agent switched to another branch. Export takes one branch,
  the session's own unless `--branch` names another, so nothing was
  committed.
- **Then:** either export the branch the agent is on, typing the name the
  message gives: `./sandbox export --branch <that-branch> --commit` (see
  [Everyday use](02-everyday-use.md#when-the-agent-switches-branches)). Or
  `./sandbox resume` and ask the agent to put its work on the session
  branch and commit it there.
- **Not tested** on a real machine.

### The summary says `secret scan:  not-run`

- **Why:** gitleaks is missing, or older than 8.18. Debian 13's own
  package is too old **(seen)**.
- **Check:** `gitleaks version`.
- **Then:** do [Install, step 7](01-install.md#7-install-the-secret-scanner),
  then `./sandbox export` again.

### gitleaks: command not found

- **Check:** `ls -l ~/.local/bin/gitleaks` and `echo "$PATH"`.
- **Then:** if the file is there but `~/.local/bin` is not in the path
  shown, log out and in again. Debian and Ubuntu add that folder at login
  only if it already exists. If the file is not there, repeat step 7.

### The summary says `secret scan:  failed`

- **Why:** the scan found something that looks like a password or key in
  the agent's commits, or could not run.
- **Check:** read the `Secret scan` section of the export.
- **Then:** do not push. If the finding is a real secret, treat it as
  leaked and revoke it. Discard the work, or have the agent remove the
  secret in a new session.

### `HISTORY WAS REWRITTEN`

- **Why:** the branch no longer continues from the point where the session
  started. Commits you already had may have been altered.
- **Then:** `push` refuses. Read the whole export; it shows every file as
  new. If you are not sure the result is what you want, discard it.

### `AI attribution could not be removed`

- **Why:** a commit names an AI as its author. Export removes such lines
  from commit messages but cannot change who the author is.
- **Then:** have the agent make the commits again under your name in a new
  session.

### `nothing has been exported from ... yet`

- **Then:** `push` only sends what `export` has reviewed. Run
  `./sandbox export` and read it first.

### Push asks for a user name and password

- **Why:** the session's `--git-token` is gone. It is forgotten at a
  restart and when a time limit passes.
- **Then:** fetch the branch from your workstation instead; see
  [Everyday use](02-everyday-use.md#way-a-fetch-it-from-your-workstation).

## The disk store

### The doctor says `no disk store is set up`, but you created one

- **Why:** the sandbox looks for the store only when it first creates your
  settings file.
- **Check:** `df -h /var/lib/agent-sandbox-store` should show a
  `/dev/loop` device.
- **Then:** if it does, run the line the doctor prints, which starts
  `then: echo STORE=`. If it shows the VM's main disk, see the next entry.

### `an ordinary directory, not a filesystem of its own`

- **Why:** the store is not open, often after a restart.
- **Check (VM, as admin):** `grep -c agent-sandbox-store /etc/fstab` should
  print `1`.
- **Then:** as admin, `sudo mount /var/lib/agent-sandbox-store`, and read
  any error. If the check printed `0`, the line from
  [Install, step 5](01-install.md#5-create-the-disk-store) is missing.

### `the disk store ... belongs to uid ..., not to you`

- **Then:** as admin, `sudo chown sandboxer: /var/lib/agent-sandbox-store`.

### The doctor warns that the store's file `is sparse` (seen)

- **Why:** the 20 GB file does not hold all its space yet, so filling the
  store would take that space from the VM's disk later.
- **Then:** the warning prints a `sudo fallocate` command. Run it as admin.

## Updating

### `git pull` reports local changes or a conflict

- **Check:** `git status --short`.
- **Then:** files under `agents/` were rewritten by an earlier
  `./sandbox upgrade`. Follow the order in
  [Maintenance](06-maintenance.md#update-agent-sandbox-and-the-agent-programs).
  Other files are your own changes; copy them elsewhere first.

### `the CLI pins were not moved`

- **Then:** nothing was changed or rebuilt. The lines above the message say
  why, usually that the package registry could not be reached. Try again
  later.

### `there is no agent-sandbox image here yet`

- **Then:** nothing has been built yet, so there is nothing to upgrade.
  `./sandbox run` builds what it needs.

### A warning that the agent program's pin is behind

- **You see:** `warning: agents/.../install.sh pins ...; npm's latest
  is ...`
- **Then:** it never stops anything. Update when it suits you; see
  [Maintenance](06-maintenance.md#update-agent-sandbox-and-the-agent-programs).

## Ask for help

Collect this first. None of it contains a credential, but read it through
and remove anything private, such as repository names, before sharing it.

```bash
cat VERSION
cat /etc/os-release
podman --version
./sandbox doctor
```
