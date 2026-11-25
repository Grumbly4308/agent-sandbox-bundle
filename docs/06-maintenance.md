# Maintenance: updates, backups, logs and credentials

This page covers what to do after the sandbox is installed and working:
keeping it up to date, protecting your work, reading logs, and looking after
credentials.

Each block says where to type it: **VM, admin** (the account with `sudo`),
**VM, sandboxer** (inside `~/agent-sandbox`), or **Workstation**. Unless a
block names one system, it is the same on Debian 13, Ubuntu 26.04 and Fedora.

## A routine to follow

| How often | What to do | Where on this page |
|---|---|---|
| After every session | Export, read, push, destroy. Delete exports you no longer need. | [Keeping the VM tidy](#keeping-the-vm-tidy) |
| Weekly | Update the operating system. | [Update the operating system](#update-the-operating-system) |
| When a new version is announced, or monthly | Update agent-sandbox and the agent programs. | [Update agent-sandbox](#update-agent-sandbox) |
| After any update or restart | Run `./sandbox doctor`. | [Health check](#health-check) |
| Before one year has passed | Replace the Claude subscription token. | [Credentials](#credentials) |

## Health check

**VM, sandboxer:**

```bash
./sandbox doctor
```

**Success looks like:** the last line is `This host is ready.` The doctor
only reads; it changes nothing. Fix every `FAIL` using its `fix:` line.

To test the protections of a session that is running, run this from a
second terminal on the VM:

```bash
./sandbox verify
```

It attempts each way out of the sandbox that the project knows of and
prints `PASS`, `FAIL` or `SKIP` for each. **Success looks like:** no line
marked `FAIL`. If one fails, stop using the session and see
[Troubleshooting](07-troubleshooting.md#a-barrier-check-fails-at-start).

## Update the operating system

Security updates for the VM matter: the system's kernel is what keeps the
agent inside its container.

1. **VM, sandboxer.** Bring out any work you need first:

   ```bash
   ./sandbox export
   ```

2. **VM, admin — Debian 13 and Ubuntu 26.04:**

   ```bash
   sudo apt update
   sudo apt full-upgrade -y
   ```

   The first line refreshes the list of available updates. The second
   installs them.

   **VM, admin — Fedora:**

   ```bash
   sudo dnf upgrade -y
   ```

3. **VM, admin.** Restart the VM, so that a new kernel takes effect if the
   update brought one. Restarting when none arrived does no harm.

   ```bash
   sudo reboot
   ```

   Your SSH connection closes. Wait about a minute.

4. **VM, sandboxer.** Log in again and check:

   ```bash
   cd ~/agent-sandbox
   ./sandbox doctor
   ./sandbox resume
   ```

   `resume` is only needed if you have a session to go back to. It asks for
   the keyring password after a restart.

A restart stops every session's containers. Workspaces on the disk store
survive; anything held only in memory does not. See
[After the VM restarts](02-everyday-use.md#after-the-vm-restarts).

## Update agent-sandbox

This fetches the newest version of this project, then rebuilds the container
images with the newest agent programs.

> **Warning.** The first command below discards local changes to the files
> `images/PINS` and everything under `services/` and `agents/`. An ordinary
> installation has no changes there that you made by hand; the files are
> rewritten by the update tools themselves. If you edited files in those
> folders on purpose, copy them somewhere else first. Run `git status` to
> see what has changed.

**VM, sandboxer.** Finish and destroy your sessions first, or at least
export them. Then run these one at a time:

```bash
cd ~/agent-sandbox
git status
git checkout -- images/PINS services agents
git pull
./sandbox upgrade
./sandbox doctor
```

What each line does:

| Line | What it does |
|---|---|
| `git status` | Shows which files differ from the published version. It changes nothing. |
| `git checkout -- images/PINS services agents` | Puts those files back to the published version, so the next line cannot conflict. |
| `git pull` | Downloads the newest version of agent-sandbox. |
| `./sandbox upgrade` | Looks up the newest version of each agent program, records it with its checksums in `agents/<agent>/install.sh`, rebuilds every image from scratch, and prints the old and new versions. This takes a while. |
| `./sandbox doctor` | Confirms the VM is still ready. |

**Success looks like:** `git pull` ends without the word `error` or
`conflict`; `upgrade` prints, for each image, a list of programs with either
`(unchanged)` or an old and a new version; `doctor` ends with
`This host is ready.`

After an update, the next `run` checks all protections again before it
starts the agent.

Two variations:

- `./sandbox upgrade --keep-clis` rebuilds the images without looking for
  newer agent programs.
- `git diff agents` shows exactly which versions and checksums the next
  build will trust.

To see which version of agent-sandbox you have:

```bash
cat VERSION
```

[CHANGELOG.md](../CHANGELOG.md) lists what changed between versions.

### About pinned images

The container images are built on top of published base images. This
repository records each base image by its **digest**, an exact fingerprint
of its contents, in the file `images/PINS`. That is called pinning. It means
nobody can swap the contents without the build noticing.

The pins are already filled in when you download the project. You need
`scripts/pin-images.sh` in two cases only:

- `./sandbox doctor` reports `images/PINS still has UNPINNED base images`;
- you want to move to newer base images than the project recorded.

**VM, sandboxer:**

```bash
scripts/pin-images.sh
```

It downloads each base image and prints one `old -> new` line for each,
ending with `pin-images: done.` Follow it with `./sandbox upgrade
--keep-clis` to rebuild on the new base. You do not need to commit anything.

> **Open question.** The recorded pins have not been confirmed by this guide
> on ARM (`aarch64`) machines. If a build fails there with an error about
> the image's platform or architecture, run `scripts/pin-images.sh` and try
> again.

### Update gitleaks

gitleaks was installed by hand, so the operating system does not update it.
To move to a newer release, repeat
[Install, step 7](01-install.md#7-install-gitleaks) with the new version
number in the line `v=8.30.1`. The checksum check in that step applies to
whichever version you choose. Version 8.30.1 is the one the project tested.

## Back up and restore

agent-sandbox has **no built-in backup or restore command**. The sandbox is
designed to be thrown away: sessions are temporary, and the VM itself
should be something you can delete. What matters is getting your work *out*.

### What holds data, and what to do about it

| Data | Where it is on the VM | How to protect it |
|---|---|---|
| The agent's work | The session's workspace on the disk store | `./sandbox export`, then push it. This is the supported way out. |
| Exported work | `~/agent-sandbox-out/<session>/repo.git` | Push it, or collect it from your workstation (below). |
| Your settings | `~/.config/agent-sandbox/settings` | Copy the file to your workstation (below). |
| Sites you allowed | `~/.config/agent-sandbox/allowlist.local` | Copy the file to your workstation (below). |
| The model credential | The keyring | Do not back it up. Create a new one if the VM is lost, and revoke the old one. |
| Session records | `~/.local/state/agent-sandbox/` | Not useful without the session's containers. Do not back it up. |

Work that was never committed and exported exists only in the session's
workspace. If the VM is lost, it is lost.

### Copy exported work to your workstation

**Workstation**, inside your own copy of the repository:

```bash
git fetch sandbox:agent-sandbox-out/<session>/repo.git agent/<session>
git branch agent/<session> FETCH_HEAD
```

The first line collects the branch; the second gives it a name on your
workstation. Once it is pushed to GitHub or GitLab, it is as safe as the
rest of your repository.

### Copy your settings to your workstation

**Workstation:**

```bash
scp sandbox:.config/agent-sandbox/settings ./agent-sandbox-settings.backup
scp sandbox:.config/agent-sandbox/allowlist.local ./agent-sandbox-allowlist.backup
```

The second line reports `No such file or directory` if you have never used
`./sandbox allow`. That is fine. Neither file contains a credential.

### Restore settings on a new VM

> **Not tested.** This procedure follows from where the sandbox reads its
> files, but it has not been run.

1. Set up the new VM by following [Install](01-install.md) to the end.
2. **VM, sandboxer.** Run `./sandbox doctor` once, so the settings folder is
   created.
3. **Workstation:**

   ```bash
   scp ./agent-sandbox-settings.backup sandbox:.config/agent-sandbox/settings
   scp ./agent-sandbox-allowlist.backup sandbox:.config/agent-sandbox/allowlist.local
   ```

4. **VM, sandboxer.** Run `./sandbox doctor` again and read its output.
5. Store the model credential again with `./sandbox login`.

A snapshot of the whole VM, made with your provider's own tools, is another
way to keep a copy. This project has not tested restoring from one.
Remember that a VM that has run untrusted code is only as trustworthy as
that code.

## Logs

Each container of a session writes a log, which Podman collects from
outside the container. The agent cannot edit them.

**VM, sandboxer:**

```bash
./sandbox logs proxy
./sandbox logs sidecar
./sandbox logs agent
./sandbox logs service
./sandbox logs relay
```

| Log | What it holds |
|---|---|
| `proxy` | One line per network request, allowed or refused, with the site asked for. `TCP_DENIED/403` marks a refusal. |
| `sidecar` | One line per model request: time, model, any web search query, the result, and how much of the request limit is left. Never a credential. |
| `agent` | Whatever the agent's program printed. Treat it as written by the agent. |
| `service` | The output of databases started with `--service`. |
| `relay` | Only with `--git-relay`: which branch each push named and whether it was let through. |

With more than one session, name the one you mean:

```bash
SANDBOX_SESSION=<session> ./sandbox logs proxy
```

Only the proxy and sidecar logs are a trustworthy record of what happened.

Limits to know:

- **Each log is capped at 10 MB.** When it is full, Podman empties it and
  starts again. An agent that causes a great deal of logging can push
  earlier entries out.
- **Logs are deleted with the session.** `./sandbox destroy` removes them.
  To keep a log, save it to a file first:

  ```bash
  ./sandbox logs proxy > ~/proxy-<session>.log
  ```

### Advanced: keeping logs after a session ends

> **Not tested, and a change to the program itself.** Skip this unless you
> need a permanent record and are comfortable editing a script.

The way logs are collected is set in one place: the function
`_topo_hardening` in the file `topology.sh`, in these two lines:

```
--log-driver=k8s-file
--log-opt max-size=10m
```

The project's notes say that changing them to the following sends logs to
the system journal instead, where `destroy` does not remove them:

```
--log-driver=journald
--log-opt tag={{.Name}}
```

They are then read with
`journalctl --user CONTAINER_NAME=<session>-proxy`. This is not the default
because the default promise is that nothing of a session remains. A later
`git pull` may conflict with this edit.

`extras/host-audit/` holds optional rules for auditing tools that watch the
containers from outside. They need administrator rights to load and
[have not been tested](../extras/host-audit/README.md) by the project.

## Credentials

Full instructions are in [Credentials](03-credentials.md). The maintenance
tasks are:

| Task | When | How |
|---|---|---|
| Replace the Claude subscription token | Before it is one year old | [Revoking and replacing](03-credentials.md#revoking-and-replacing-a-credential) |
| Revoke the model credential | The VM is lost or deleted, or you suspect a leak | The same section |
| Delete git tokens | When a session is finished | On GitHub or GitLab; or let them expire |
| Check the account's billing settings | Now and then | Confirm extra usage is still switched off on the dedicated account |
| Unlock the keyring | After each restart | `run`, `resume` and `login` ask for the password themselves |

## Keeping the VM tidy

**See which sessions exist:**

```bash
ls -d ~/.local/state/agent-sandbox/asb-*
```

**See how full the disk store is:**

```bash
df -h /var/lib/agent-sandbox-store
```

**Remove a finished session.** Export first; `destroy` does not ask:

```bash
./sandbox export
./sandbox destroy
```

**Remove every session at once:**

> **Warning.** This deletes the workspace of every session, exported or
> not, without asking. Check the list of sessions above first.

```bash
./sandbox destroy --all
```

**Delete an old export** you have already pushed or copied. Check the path
carefully before pressing Enter; replace `<session>` with the one session
name:

```bash
rm -rf ~/agent-sandbox-out/<session>
```

## When you are finished with the VM

1. Export and push or copy out any work you need.
2. Revoke the model credential
   ([Credentials](03-credentials.md#revoking-and-replacing-a-credential)).
3. Delete any git tokens you created.
4. Delete the VM with your provider's tools.

Next: [Troubleshooting](07-troubleshooting.md).
