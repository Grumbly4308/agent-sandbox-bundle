# Everyday use

This page shows how to start an agent, check on it, stop it, get back to it,
collect its work and remove it. It assumes the VM is set up as described in
[Install](01-install.md).

Unless a block says otherwise, every command is typed on the **VM, as
`sandboxer`, inside the folder `~/agent-sandbox`**. Commands are the same on
Debian 13 and Ubuntu 26.04.

## How it works, in one minute

- You start a **session**: one agent working on one copy of one repository.
- The repository is copied on the VM and handed to the agent as a single
  file. The agent works on a **branch** of its own, named
  `agent/<session name>`.
- The agent cannot send its work anywhere. You **export** it, which brings
  out the agent's saved changes (**commits**) and prints a review.
- You read the review, then **push** the branch to your repository
  yourself.
- You **destroy** the session when you are done.

A session stays until you destroy it. Closing the terminal, losing the
connection or leaving the agent does not end it.

> **How much of this is tested.** Starting a session, the protections,
> export and push were run on the project's Debian 13 test machine in
> October 2026. Features added since then are marked **Not tested** below:
> they pass the project's automated tests, which use a stand-in for Podman,
> but have not been run on a real machine.

## Before the first session: how will the work reach your repository?

Sending the agent's work on needs a git login for your repository. The
agent never gets one. The question is whether the **VM** gets one. Pick one
of these before you start, because it decides how you type the first
command.

| Way | The VM holds | Best when |
|---|---|---|
| **A. Nothing on the VM.** Your workstation sends the code in and fetches the result. | No git login at all | You want the VM to hold as little as possible. |
| **B. A token for one repository, for one session** (`--git-token`). | One token, in memory, until the session is destroyed | You want to push from the VM. **Not tested** on a real machine. |

A third way exists: git logins that the `sandboxer` account already has,
such as an SSH key in its home folder, are used as they are. This guide
does not set that up, and a key or token that reaches all your repositories
should not be kept on the VM.

### Way A: prepare a landing place on the VM

**VM, as sandboxer.** Create an empty repository for the code:

```bash
mkdir -p ~/repos
git init --quiet --bare --initial-branch=main ~/repos/project.git
```

**Workstation,** inside your own copy of the repository:

```bash
git push sandboxer@<vm-address>:repos/project.git main
```

If your main branch has another name, use it in place of `main` in both
blocks.

**You should see:** the push ends with a line containing `[new branch]`.

### Way B: create a token for the one repository

Create the token on your git service, limited to the one repository, with
permission to read and write its contents and the shortest expiry that fits
your work. On GitLab that is a project access token with the
`write_repository` scope. On GitHub it is a fine-grained personal access
token for that single repository. Keep it in a password manager until you
need it.

The repository address must start with `https://`.

## Start a session

**Way A:**

```bash
./sandbox run ~/repos/project.git
```

**Way B:**

```bash
./sandbox run https://<git-host>/<you>/<project>.git --git-token
```

It asks for `A git token that can read and push that one repository and
nothing else:`. Paste the token and press Enter. Nothing shows as you
paste.

To choose another agent or other options, see
[Agents, toolchains and services](05-agents-and-toolchains.md) and the
[option list](09-reference.md#options-for-run).

### What you will see

In this order:

1. `This session may use up to ... of this host's memory:` with a short
   breakdown, then `Its workspace is on disk: up to 4g of the store at
   /var/lib/agent-sandbox-store.`
2. If no credential is stored: a prompt, `Credential for claude (oauth),
   used for this session only:`. Paste your model credential. It is used
   for this session and not saved.
3. `==> cloning ... on this host`.
4. **First time only:** lines starting `==> building`, each followed by a
   long stream of build output. Three container images are built from
   downloads, so this takes several minutes. The project's records do not
   state how long.
5. `==> creating session asb-...`. **This is the session name.** Write it
   down.
6. `==> importing branch agent/asb-...`.
7. **First time, and again whenever the images or the system change:**
   `==> checking the barriers (verify --quick)`, then one line per check,
   each starting `PASS` or `SKIP`, and a closing count. On the project's
   test machine this was 72 passed and 13 skipped.
8. `Session asb-... has no time limit (it runs until you destroy it), at
   most 500 model requests.`
9. `From here on every byte on this screen is the agent's. Do not type a
   password into it.`
10. The agent's own screen.

> **Warning.** If any check says `FAIL`, the session is not started and
> what was made of it is removed. Do not look for a way around it. See
> [Troubleshooting](07-troubleshooting.md#a-barrier-check-says-fail).

> **Warning.** Once the agent's screen is showing, treat everything on it
> as written by the agent. Never type a password or a token into it.

A line starting `warning: agents/.../install.sh pins` may also appear. It
only says a newer version of the agent program exists; see
[Maintenance](06-maintenance.md#update-agent-sandbox-and-the-agent-programs).

### Give the agent a task

Type what you want done. **Ask it to commit when it is finished.** Only
commits leave a session. For example:

> Read the README and fix any spelling mistakes. Commit the change.

The agent asks before it runs commands, unless you started the session with
`--auto`.

### Leave the agent

Leave the agent's program in its own way. In Claude Code, type `/exit` and
press Enter. The sandbox then prints:

```
The agent's CLI has exited. Session <session> is still there, holding its workspace.
  carry on with it:     SANDBOX_SESSION=<session> ./sandbox resume
  bring the work out:   SANDBOX_SESSION=<session> ./sandbox export
  remove the session:   SANDBOX_SESSION=<session> ./sandbox destroy
```

The same happens if your connection drops. Nothing is lost.

## Check what is running

There is no `status` or `list` command. These three only look; they change
nothing.

**Which sessions exist:**

```bash
ls -d ~/.local/state/agent-sandbox/asb-*
```

One line per session. `No such file or directory` means there are none.

**Which of their containers are running:**

```bash
podman ps --filter label=agent-sandbox.session
```

One row per running container. A running session shows four: names ending
in `-keeper`, `-proxy`, `-credsidecar` and `-agent`. An empty table with a
session still listed above means that session is stopped and can be
resumed.

**Whether the machine is still in order:**

```bash
./sandbox doctor
```

## Get back into a session

> **Not tested** on a real machine.

```bash
./sandbox resume
```

What it does depends on the state of the session:

| The session is | `resume` prints | What happens |
|---|---|---|
| Running, and you had only left the agent | `==> session ... is running; attaching` | You are back in the agent at once. Nothing else changes. |
| Stopped: after a restart of the VM, a time limit, or a size limit | `==> session ... is stopped (...); starting it again` | Its containers are started again, the credential is handed over again, and you are put back in the agent. |

After a restart of a stopped session, know what is and is not kept:

- **Kept:** everything in the workspace, which is the repository and its
  package caches.
- **Lost:** the agent's home folder and `/tmp`, which are held in memory.
  If the agent's program keeps its conversation there, the conversation is
  gone. Data in a database started with `--service` is lost too.
- **Reset:** the count of model requests starts again from zero, and a
  time limit starts again in full. `resume` says so.
- **Not remembered:** `--auto`, and a git token typed with `--git-token`.

So ask the agent to write anything you want to keep, such as notes or a
plan, into a file in the repository and commit it.

Anything after `--` is handed to the agent's program. The project's
changelog gives this example for Claude Code, to continue the earlier
conversation while the session has not been stopped in between:

```bash
./sandbox resume -- --continue
```

## Stop a session

There is no `stop` command. The choices are:

| You want | Do this | Result |
|---|---|---|
| To pause your own work | Leave the agent | The session keeps running and keeps its memory. |
| Sessions that stop by themselves | Start with a time limit, for example `./sandbox run <repository> --ttl 4h` | When the time is up, Podman stops the session's containers. The work stays. `resume` starts it again. |
| To end it for good | `./sandbox export`, then `./sandbox destroy` | Everything of the session is removed. |

By default a session has no time limit.

## Bring the work out and read it

```bash
./sandbox export
```

This writes a clean copy of the agent's branch to
`~/agent-sandbox-out/<session>/repo.git` and prints a review. The sections
appear in this order:

| Section heading | What it shows |
|---|---|
| `agent-sandbox export: <session>` | The branch and where it started. |
| `Attribution` | Whether commit messages carried lines naming an AI as co-author. Export removes such lines. |
| `Commits` | Every commit the agent made. |
| `Code diff` | What changed, up to 200 lines per file. |
| `RUNS LATER — read this first` | Changed files that will be **run** later: on your computer, by your build service, or by the next agent. |
| `Secret scan` | The result of the gitleaks scan. |
| `Summary` | One line each for history, attribution and the secret scan. |

**You should see, at the end:** `Clean. Read the diff, then: ./sandbox push`

If the last line instead starts `NEEDS A HUMAN`, one of the summary lines is
not `intact`, `clean`, `stripped` or `passed`. `push` will refuse until that
is resolved. See [Troubleshooting](07-troubleshooting.md#export-and-push).

> **Warning.** Read the `RUNS LATER` section first, although it is printed
> after the code diff. It lists dependency files, build scripts, automation
> files and tool settings. Nothing in the sandbox ran them. They run after
> you accept the work, outside the sandbox, and the review is the only
> thing standing in the way. The list is made from file-name patterns and
> cannot be complete: any source file can also run later.

If export warns that uncommitted changes `are NOT in this bundle`, the agent
left work unsaved. Either `./sandbox resume` and ask it to commit, or let
export commit for you (**not tested** on a real machine):

```bash
./sandbox export --commit
```

To read the exported work again later:

```bash
git --git-dir ~/agent-sandbox-out/<session>/repo.git log --stat
```

Press `q` to leave the viewer.

## Send the work to your repository

### Way A: fetch it from your workstation

**Workstation,** inside your own copy of the repository:

```bash
git fetch sandboxer@<vm-address>:agent-sandbox-out/<session>/repo.git agent/<session>
git log -p FETCH_HEAD
git push origin FETCH_HEAD:refs/heads/agent/<session>
```

The first line collects the branch from the VM. The second shows it, so you
can read it once more; press `q` to leave. The third sends it to your
repository as a branch named `agent/<session>`. Then open a pull request or
merge request on your git service as usual.

### Way B: push from the VM

```bash
./sandbox push
```

**You should see:** `==> pushing agent/<session> to <address> with the
session's token`, followed by git's own report.

`push` sends the branch under the same name. It never overwrites: if the
branch has moved on in your repository, git refuses and you decide what to
do.

To have a request opened as well:

```bash
./sandbox pr
```

`pr` pushes first. It then opens the request itself only if the `gh` tool
(for `github.com`) or the `glab` tool (for every other host) is installed,
which this guide does not do. Otherwise it prints a link for you to open in
a browser.

`push` and `pr` refuse unless the last export was clean.

## Remove a session

> **Warning.** `destroy` asks no question and deletes the session's
> workspace. Run `./sandbox export` first and confirm your work is in it.

```bash
./sandbox destroy
```

**You should see:** `==> removed session <session>`.

| Removed | Kept |
|---|---|
| The session's containers and networks | The container images, so the next start is quick |
| Its workspace on the disk store | The stored model credential |
| Its records | Your settings and your allowlist entries |
| The `--git-token` token | Your exports in `~/agent-sandbox-out/` |

If you made a token for way B, delete it on your git service too.

## After the VM restarts

> **Not tested** on a real machine.

```bash
cd ~/agent-sandbox
./sandbox doctor
./sandbox resume
```

- A restart stops every session's containers. Sessions whose workspace is
  on the disk store can be resumed.
- If you use the keyring, it is locked after a restart. `resume` and `run`
  ask `Keyring password:` and carry on once it is open.
- If the doctor reports that the disk store is `an ordinary directory, not
  a filesystem of its own`, the store did not open at start-up. See
  [Troubleshooting](07-troubleshooting.md#the-disk-store).

## Work on a draft merge or pull request

> **Not tested** on a real machine, for `run --branch` or for `export
> --branch`.

A session can carry on a branch that already exists in your repository,
such as the branch of a draft merge request (GitLab) or pull request
(GitHub). Name it when you start:

```bash
./sandbox run https://<git-host>/<you>/<project>.git --git-token --branch <your-branch>
```

- If `<your-branch>` exists in the repository, the session starts from its
  last commit and the agent works on it under the same name.
- If it does not exist, it is created from the repository's default branch
  (the one its `HEAD` names), as `agent/<session>` would be.
- Without `--branch`, the branch is `agent/<session>`.

Then repeat, as often as you like while the session runs:

```bash
./sandbox export
./sandbox push
```

Each `export` reviews everything the agent has done since the session
started, not only since the last push. Each `push` sends the branch under
its own name, so the commits appear on the open request. `push` never
overwrites: if someone else has pushed to the branch since the session
started, git refuses, and the session cannot take in their commits. Export,
destroy, and start a new session with the same `--branch`.

With way A, fetch the branch by its name in place of `agent/<session>`:

```bash
git fetch sandboxer@<vm-address>:agent-sandbox-out/<session>/repo.git <your-branch>
git log -p FETCH_HEAD
git push origin FETCH_HEAD:refs/heads/<your-branch>
```

### When the agent switches branches

The agent may make a branch of its own inside the session, or you may ask
it to. `export` takes the session branch unless you name another:

```bash
./sandbox export --branch <other-branch>
./sandbox push
```

- `push` and `pr` send the branch that was exported last, under its own
  name.
- Each export replaces the one before it in
  `~/agent-sandbox-out/<session>/`. Export and push one branch before
  exporting the next.
- The review compares the branch with where the **session** started. A
  branch the agent made from the session branch is reviewed like the
  session branch. A branch that does not start from that point is reported
  as `HISTORY WAS REWRITTEN`, and `push` refuses it.
- To see which branches the workspace has: `./sandbox shell`, then
  `git branch`, then `exit`. The names are the agent's, so type the one you
  want rather than copying it from that screen.
- `export --commit --branch <other-branch>` commits uncommitted work on that
  branch, and refuses unless it is the one checked out.

### Pushing onto the default branch

`push` sends to whichever name you exported. If that is the repository's
default branch (usually `main`), the agent's commits would land on it
directly, with no merge or pull request to review them in. `push` stops
first:

```
warning: main is the default branch of <address>. This push adds the agent's commits to it directly, with no merge or pull request to review them in.
Push the agent's commits straight onto main? Type yes to go on:
```

Type `yes` and press Enter to push. Anything else pushes nothing. Without a
terminal, for example in a script, `push` refuses. `pr` asks the same.

The default branch is the one the repository named when the session
started. For a session started before this check existed, `main` and
`master` are treated as the default.

> **Warning.** This question is asked on the VM only. Protect your default
> branch on the git service as well.

## More than one session

One session holds one repository and one agent, by design. For more, start
more sessions.

- **One after another:** export, destroy, then `run` the next repository.
- **Side by side:** one `run` each, in separate terminals.

With more than one session, commands other than `run` do not know which you
mean. They stop and list the names:

```
error: there is more than one session. Set SANDBOX_SESSION to one of:
```

Put the name in front of the command:

```bash
SANDBOX_SESSION=<session> ./sandbox export
```

Sessions side by side share the VM's memory, the disk store, and your
model account. Each may use 6.5 GB with the standard settings. `run`
refuses a session when the limits of all running sessions together are
more than the VM's memory; see
[Troubleshooting](07-troubleshooting.md#starting-a-session).

## Have a second agent continue the first one's work

> **Not tested** on a real machine with two agents.

A session starts from the repository as it is when you run it. So the first
agent's work must come out before a second agent can build on it. The
`--branch` option makes a session continue an existing branch.

```bash
./sandbox export
./sandbox destroy
./sandbox run ~/agent-sandbox-out/<first session>/repo.git --agent codex \
    --branch agent/<first session>
```

The export stays after `destroy`, and `run` accepts it as a repository.
Read the first export, its `RUNS LATER` section above all, before the
second agent builds on it. The second session's export shows only the
second agent's commits, so before accepting the result, read the whole
branch in the pull or merge request.

Next: [Credentials](03-credentials.md).
