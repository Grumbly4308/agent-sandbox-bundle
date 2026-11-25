# Everyday use: start, check, stop and clean up

This page assumes the VM is set up as described in [Install](01-install.md).
It shows how to start an agent, check on it, get back into it, bring its
work out, and remove it.

All commands on this page are typed on the **VM as `sandboxer`**, inside the
folder `~/agent-sandbox`, unless a block says **Workstation**. They are the
same on Debian 13, Ubuntu 26.04 and Fedora.

## Words used on this page

- **Session**: one agent working on one copy of one repository. A session is
  created by `./sandbox run` and stays until you remove it with
  `./sandbox destroy`.
- **Session name**: the name `run` prints for a session. It looks like
  `asb-<project>-<six characters>`.
- **Workspace**: the session's copy of your repository.
- **Commit**: a saved set of changes in git. **Only committed work can leave
  a session.**
- **Export**: bringing the session's commits out for you to read.

## The normal cycle

```bash
ssh sandbox                     # on your workstation
tmux new -s sandbox             # or: tmux attach -t sandbox
cd ~/agent-sandbox
./sandbox run <repository>      # start a session
#   ... give the agent a task, ask it to commit, leave the agent ...
./sandbox export                # bring the work out and read it
./sandbox push                  # send it to GitHub or GitLab
./sandbox destroy               # remove the session
```

The rest of this page explains each line.

## Before your first session: choose how work gets back to GitHub

The agent works on a copy of your repository inside the VM. Sending its work
to GitHub or GitLab needs a git credential. Where that credential lives
matters: never put your personal SSH key or a token that reaches all your
repositories on the VM. Choose one of two ways **before** you start, because
the first one is chosen at `run`.

### Option 1: a token for one repository, for one session

You create a token that can reach **only this one repository** and type it
in when you start the session. The sandbox holds it in memory, uses it on
the VM to copy the repository and to push, never writes it to a file, never
gives it to the agent, and forgets it at `destroy`.

**Workstation, in the browser, on GitHub:**

1. Click your profile picture, then **Settings**.
2. At the bottom of the left menu, click **Developer settings**.
3. Click **Personal access tokens**, then **Fine-grained tokens**, then
   **Generate new token**.
4. Give it a name such as `sandbox <repository name>`. Choose the shortest
   expiration that fits your work, for example 7 days.
5. Under **Repository access**, choose **Only select repositories** and pick
   the one repository.
6. Under **Repository permissions**, set **Contents** to **Read and write**.
   If you want `./sandbox pr` to open the pull request for you, also set
   **Pull requests** to **Read and write**. Leave everything else alone.
7. Click **Generate token** and copy it. GitHub shows it only once. Keep it
   in your password manager until you are done.

GitHub's menus change from time to time; these names are as recorded by the
project in 2026.

On GitLab, use a project access token with the `write_repository` scope,
created under the project's **Settings**, then **Access tokens**.

### Option 2: no git credential on the VM at all

The VM never holds a git credential. Your workstation, which already has
your git login, sends the code to the VM over SSH and collects the result.

**VM, sandboxer.** Create an empty repository for the code to land in:

```bash
mkdir -p ~/repos
git init --quiet --bare --initial-branch=main ~/repos/project.git
```

**Workstation**, inside your own copy of the repository:

```bash
cd <your-clone>
git push sandbox:repos/project.git main
```

`sandbox` is the name you set up in `~/.ssh/config` during install. If your
main branch has another name, such as `master`, use that name instead of
`main` in **both** blocks.

**Success looks like:** the push ends with a line containing `[new branch]`.

## Start a session

### 1. Open tmux

`tmux` keeps your terminal alive on the VM if your SSH connection drops.

```bash
tmux new -s sandbox
cd ~/agent-sandbox
```

- To leave tmux running in the background: press Ctrl+B, release, then
  press D.
- To come back after a dropped connection: `ssh sandbox`, then
  `tmux attach -t sandbox`.

### 2. Run

**Option 1** (a token):

```bash
./sandbox run https://github.com/<you>/<project>.git --git-token
```

It asks for `A git token that can read and push that one repository and
nothing else:`. Paste the token and press Enter. Nothing appears as you
paste.

**Option 2** (no git credential):

```bash
./sandbox run ~/repos/project.git
```

To use Codex instead of Claude Code, add `--agent codex` to either line.
Store its credential first; see
[Credentials](03-credentials.md#codex-with-a-chatgpt-plan).

More options, such as limits and a database, are listed in
[Reference](09-reference.md#options-for-run).

### 3. What to expect on the first run

In this order:

1. A summary of how much of the VM's memory the session may use, and where
   its workspace is kept.
2. A line starting `==> cloning`. The repository is copied **on the VM**,
   outside the container, and handed to the sandbox as a single file.
3. **First run only:** the container images are built. This prints many
   screens of text and took 10 to 20 minutes in the project's test. Let it
   run. Later sessions skip it.
4. A line `==> creating session asb-...`. **That is the session name.** Write
   it down.
5. A line `==> checking the barriers (verify --quick)`, followed by many
   lines marked `PASS` or `SKIP`. This happens the first time and again when
   something underneath has changed.
6. A line saying the session `has no time limit (it runs until you destroy
   it)` and how many model requests it may make.
7. The agent itself, with **no login prompt**. If it asks a first-time
   question, such as a colour theme or whether to trust the folder, answer
   it.

> **Warning.** If any barrier line says `FAIL`, the session is not started.
> Read the line and go to [Troubleshooting](07-troubleshooting.md#a-barrier-check-fails-at-start).
> Do not work around it.

> **Warning.** From here on, everything on screen comes from the agent.
> **Never type a password or a token into it.**

### 4. Give the agent a task

Type what you want, and **always end with "and commit it"**. Only committed
work leaves the session. For example:

> Read the README and fix the first typo you find. Commit it.

By default the agent asks before it runs commands. Answer its questions.

### 5. Leave the agent

Type `/exit` in Claude Code, or `/quit` in Codex, and press Enter. You are
back at the VM's prompt. The sandbox prints that the session `is still
there, holding its workspace`. Nothing is lost until you destroy it.

## Check what is running

There is no `status` or `list` command. Use these instead. Both only read;
they change nothing.

**Which sessions exist:**

```bash
ls -d ~/.local/state/agent-sandbox/asb-*
```

Each line that ends in a session name is a session. `No such file or
directory` means there are none.

**Which of their containers are running:**

```bash
podman ps --filter label=agent-sandbox.session
```

Each row is one container of a session. A session normally has an agent, a
proxy, a credential sidecar and a keeper. An empty table means nothing is
running, although sessions may still exist and can be resumed.

**Is the machine itself still in good order:**

```bash
./sandbox doctor
```

## Get back into a session (resume)

```bash
./sandbox resume
```

`resume` is the answer to "the agent exited", "I closed the terminal", "the
time limit passed" and "the VM restarted". It starts whatever part of the
session is stopped and puts you back in the agent, in the same workspace.

What does **not** come back after a restart or a time limit is anything that
was only in memory: the agent's conversation, its home folder, `/tmp`, and
the data of a database started with `--service`. The files in the workspace
do come back. So ask the agent to write anything you want to keep, such as
notes or a plan, **into a file in the repository, and to commit it**.

With Claude Code, this picks up the earlier conversation, as long as the
session's container has not been stopped in between:

```bash
./sandbox resume -- --continue
```

If `resume` had to restart the session, the count of model requests starts
again from zero, and `resume` says so.

## Stop a session

There is no separate `stop` command. You have three choices:

| You want to | Do this | What happens |
|---|---|---|
| Pause your own work | Leave the agent (`/exit` or `/quit`) | The session's containers keep running and keep their memory. `resume` returns at once. |
| Have sessions stop on their own | Start with `--ttl`, for example `./sandbox run <repository> --ttl 4h` | After that time Podman stops the session's containers. The workspace stays. `resume` starts them again. |
| End the session for good | `./sandbox export`, then `./sandbox destroy` | Everything of the session is removed. See below. |

## Bring the work out and read it

```bash
./sandbox export
```

This writes a clean copy of the session's work to
`~/agent-sandbox-out/<session>/repo.git` and prints a review, in this order:

1. **Commits**: every commit the agent made.
2. **The code diff**: what changed.
3. **RUNS LATER**: changed files that will be *run* on your computer or by
   your build service after you accept the work: dependency lists,
   lockfiles, build scripts, automation files, git hooks.
4. **The secret scan**: you want to see `secret scan: passed`.
5. A summary.

> **Warning.** Read the **RUNS LATER** section first and most carefully.
> Planting something there is a hostile agent's best move, and it is the one
> attack the sandbox cannot stop for you.

If `export` says uncommitted changes were left behind, either go back in
with `./sandbox resume` and ask the agent to commit, or run
`./sandbox export --commit`, which first saves them as one commit under your
name. See [Troubleshooting](07-troubleshooting.md#the-export-has-none-of-the-agents-work-in-it).

To look again later (replace `<session>` with the session name):

```bash
git --git-dir ~/agent-sandbox-out/<session>/repo.git log --stat
git --git-dir ~/agent-sandbox-out/<session>/repo.git show
```

Press `q` to leave the viewer.

## Send the work to GitHub or GitLab

**Option 1** (you started with `--git-token`):

```bash
./sandbox push
```

This pushes a branch named `agent/<session>` from the clean copy. To also
open a pull request:

```bash
./sandbox pr
```

`pr` opens the request itself if the `gh` (GitHub) or `glab` (GitLab) tool
is installed on the VM. Otherwise it prints a link to open in your browser.
This guide does not install either tool.

`push` refuses when the secret scan did not pass, when a commit names an AI
as its author, or when the agent rewrote earlier history.
[Troubleshooting](07-troubleshooting.md#push-refuses) covers each case.

**Option 2** (no git credential on the VM). **Workstation**, inside your own
copy of the repository:

```bash
git fetch sandbox:agent-sandbox-out/<session>/repo.git agent/<session>
git log -p FETCH_HEAD -3
git push origin FETCH_HEAD:refs/heads/agent/<session>
```

The first line collects the branch from the VM, the second shows its last
three commits so you can read them again, and the third sends it to your
repository. Then open the pull request on the website as usual.

## Remove a session

> **Warning.** `destroy` does not ask for confirmation, and it deletes the
> workspace. **Run `./sandbox export` first** and check that your work is in
> it.

```bash
./sandbox destroy
```

**Removed:** the session's containers, networks, workspace and records, and
the `--git-token` token.

**Kept:** the built images (so the next start is fast), the stored model
credential, your settings, your allowlist entries, and your exports in
`~/agent-sandbox-out/`.

If you created a GitHub token for option 1, delete it on GitHub when you are
done, or let it expire.

## After the VM restarts

```bash
ssh sandbox                # on your workstation
cd ~/agent-sandbox
./sandbox doctor
./sandbox resume
```

- `doctor` should end with `This host is ready.` A locked keyring is a
  warning, not a failure.
- `resume` notices the locked keyring and asks `Keyring password:`. Type the
  password you chose during install.

A restart stops every session's containers, but the sessions survive: their
workspaces are on the disk store. Exports in `~/agent-sandbox-out/` survive
too.

> **Not tested.** Resuming after a real restart is covered by the project's
> automated tests against a stand-in for Podman, but a full cycle on a real
> machine has not been run. See [Known limitations](09-reference.md#known-limitations).

## More than one session

A session holds **one repository and one agent**, on purpose. Two
repositories in one session would let a hostile agent, steered by something
it read in one, write to the other.

**One repository after another:** `export`, `destroy`, then `run` the next
one. A private repository needs `--git-token` again each time.

**Several at once:** one `run` each, each in its own tmux window (Ctrl+B,
then C, opens a new window). Every command other than `run` then needs to
know which session you mean, and refuses until you say:

```bash
SANDBOX_SESSION=<session> ./sandbox export
```

Or set it for every command in this terminal:

```bash
export SANDBOX_SESSION=<session>
./sandbox export
unset SANDBOX_SESSION
```

Sessions side by side share the VM:

- **Memory.** Each default session may use about 6.6 GB. `run` refuses a
  session that does not fit.
- **The disk store.** All sessions share its 20 GB. Each has a share
  (4 GB by default) that is checked every 30 seconds.
- **The model account.** Each session counts its own requests, but they all
  spend the same plan.

## Another agent on the same repository

A session's agent is fixed when it starts. To use another agent, start
another session with `--agent`. Store that agent's credential first
([Credentials](03-credentials.md#storing-a-model-credential)).

**A fresh start:**

```bash
./sandbox run https://github.com/<you>/<project>.git --agent codex
```

**Carrying on from the first agent's work.** The first agent's work has to
come out first. `--branch` with the first session's branch makes the second
agent continue from the first one's last commit.

*Way A, through GitHub* (needs option 1):

```bash
./sandbox export
./sandbox push
./sandbox destroy
./sandbox run https://github.com/<you>/<project>.git --agent codex \
    --branch agent/<first session> --git-token
```

*Way B, straight from the export, nothing pushed in between:*

```bash
./sandbox export
./sandbox destroy
./sandbox run ~/agent-sandbox-out/<first session>/repo.git --agent codex \
    --branch agent/<first session>
```

The second session in way B is named after the path, so it is called
`asb-repo-<six characters>`. Its export holds both agents' commits. To send
it on, use the workstation commands from option 2 above with the second
session's name in the path and the first session's branch name.

To push the result of way B from the VM instead, give the first export the
real repository's address **before** the second `run`, and add `--git-token`
to that `run`:

```bash
git --git-dir ~/agent-sandbox-out/<first session>/repo.git \
    remote add origin https://github.com/<you>/<project>.git
```

Read each export, the RUNS LATER section above all, **before** the next
agent builds on it. Each export shows only the commits of its own session,
so before you accept the work, read the whole branch against your main
branch in the pull request.

The second agent sees the code, not the first agent's conversation. To pass
on what was tried, ask the first agent to write a short `HANDOFF.md` file
and commit it, tell the second agent to read it, and remove the file before
you accept the work.

> **Not tested.** Way B is covered by the project's automated tests. A whole
> run with two agents on a real machine has not been done.

Next: [Maintenance](06-maintenance.md).
