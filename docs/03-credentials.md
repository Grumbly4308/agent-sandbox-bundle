# Credentials: what is kept where

A **credential** is anything that proves who you are to a service: a
password, a login, a token, a key. This page explains which credentials the
sandbox uses, where each one is kept, and how to change or cancel one.

The rule behind everything here: **nothing that can log in as you is ever
inside the agent's container.** No model login, no git token, no SSH key.

Commands are typed on the **VM as `sandboxer`**, inside `~/agent-sandbox`,
unless a block says **Workstation**. They are the same on Debian 13,
Ubuntu 26.04 and Fedora.

## The credentials at a glance

| Credential | What it is for | Where it is kept | How long |
|---|---|---|---|
| **Model credential** | Sending requests to the AI model on your dedicated account | In the VM's keyring, or typed at each start | Until you remove it |
| **Keyring password** | Opening the keyring after a restart | In your head or your password manager. Not on the VM. | Until you make a new keyring |
| **Git token** (optional) | Copying one repository and pushing to it | In memory on the VM, for one session | Until `destroy` |
| **Your SSH key** | Logging in to the VM | On your workstation only | — |

> **Warning.** Never paste a real credential into a document, a chat, a
> ticket or a command line. The sandbox always asks for credentials at a
> prompt that shows nothing as you type.

## How the agent uses the model without holding your login

```
agent  --placeholder-->  credential sidecar  --real credential-->  proxy  -->  model vendor
```

- The agent is given a **placeholder** credential that is worth nothing.
- A separate small container, the **credential sidecar**, replaces the
  placeholder with the real credential and sends the request to the model
  vendor and nowhere else.
- The agent cannot reach the model vendor directly.
- The sidecar also counts requests and stops at the session's limit
  (`--budget`, 500 by default). This is a count of requests, **not** a
  spending limit. The spending limit is the one you set on the account.

## Three things to do with the model account

`./sandbox login` prints these every time, because they matter most:

1. **Use a dedicated account for the sandbox**, not your everyday one.
2. **Switch off extra usage (overage billing)** on that account. Then the
   most an agent can spend is the plan you already paid for. For an API key,
   use a dedicated workspace with a spending limit.
3. **Know how to revoke the credential.** See [Revoking](#revoking-and-replacing-a-credential).

## Storing a model credential

Which credential each agent takes:

| Agent | Subscription login (`--auth oauth`, the default) | API key (`--auth apikey`) |
|---|---|---|
| Claude Code | A one-year token that can only make model requests | Yes |
| Codex | Your ChatGPT login | Yes |
| OpenCode | **Not available** | Yes, and the only choice |

The details for each agent are in `agents/<name>/auth.md` in this
repository: [Claude Code](../agents/claude/auth.md),
[Codex](../agents/codex/auth.md), [OpenCode](../agents/opencode/auth.md).

### Claude Code with a Claude subscription

This is the default and is described step by step in
[Install, step 14](01-install.md#14-store-the-model-credential). In short:

1. **Workstation:** run `claude setup-token`, sign in as the dedicated
   account, copy the token it prints.
2. **VM, sandboxer:** run `./sandbox login` and paste the token at the
   prompt.

The token is valid for one year and can only make model requests.

### Codex with a ChatGPT plan

Codex has no long-lived token. Its login is a file named `auth.json`. The
VM renews that login as it runs out, which is why this choice **needs the
keyring**.

**Workstation.** You need the Codex CLI installed here; follow OpenAI's own
installation instructions. Then sign in **as the dedicated account**, into a
temporary folder, so an everyday Codex login on this computer is not
touched:

```bash
export CODEX_HOME="$(mktemp -d)"
codex login
```

A browser opens. Sign in and approve. Then copy the file to the VM and
delete it from the workstation:

```bash
scp "$CODEX_HOME/auth.json" sandbox:codex-auth.json
rm -rf "$CODEX_HOME"
unset CODEX_HOME
```

The `rm` line deletes only the temporary folder created two blocks above.
Run all of these lines in the **same terminal window**, so that `CODEX_HOME`
still points at that folder.

> **Warning.** Do not keep using that login anywhere else. The VM replaces
> its tokens at each renewal, and two copies that both renew cancel each
> other.

**VM, sandboxer:**

```bash
./sandbox login --agent codex
```

It asks `Path to that file [/home/sandboxer/.codex/auth.json]:`. Type
`/home/sandboxer/codex-auth.json` and press Enter.

**Success looks like:** a message that begins
`Stored in your OS keyring as agent-sandbox / codex / oauth.`

Then delete the copied file:

```bash
shred -u ~/codex-auth.json
```

`shred -u` overwrites the file and then removes it.

> **Not tested.** The automatic renewal of a Codex login, about ten days
> after signing in, has not been observed on a real machine.

### An API key

Create the key in the vendor's console, in a **workspace or project made
for this purpose, with a spending limit set on it**. Then:

```bash
./sandbox login --agent claude --auth apikey
```

Use `--agent codex` or `--agent opencode` for those agents. It asks
`Paste the API key for <agent>:`. Paste it and press Enter.

To start a session with an API key, add the same choice to `run`:

```bash
./sandbox run <repository> --agent claude --auth apikey
```

> **Not tested.** The API-key route has only been run against a stand-in
> for the vendor, not against the real services.

### OpenCode

OpenCode takes an API key only. `--auth oauth` is refused for it.
[agents/opencode/auth.md](../agents/opencode/auth.md) explains why.

## Where the model credential is kept

In the **keyring** of the `sandboxer` account: a store for secrets,
protected by a password, that you created in
[Install, step 13](01-install.md#13-create-a-keyring). It is not kept in
this repository or in any file the sandbox writes.

- After every restart of the VM the keyring is locked. `run`, `resume` and
  `login` notice and ask `Keyring password:` before they go on.
- To unlock it by hand: `scripts/keyring-unlock.py`.

**What the keyring gives you:** the credential stays out of files, command
lines and command history, and is encrypted while the VM is off. A copy of
the VM's disk does not reveal it.

**What it does not give you:** protection if an agent breaks out of its
container while the keyring is open. What limits the damage then is the
credential itself: a token that can only make model requests, on an account
you chose for the purpose.

**Skipping the keyring** is an equally sound choice. Do not run `login`;
`run` then asks for the credential at every start and nothing is stored.
The exception is a Codex subscription login, which needs the keyring.

## Git credentials

None are ever inside the container. Your repository is copied on the VM and
handed to the sandbox as a file. The work comes out the same way, and
`./sandbox push` sends it from the VM itself.

That keeps the git credential away from the agent. It does **not** keep it
away from a break-out through a software bug, which would land in the
`sandboxer` account and find whatever that account holds. So:

> **Warning.** Never put a personal SSH key, or a token that reaches all of
> your repositories, on the VM. Do not sign in there with tools that store a
> broad login.

Your choices, from safest to least safe:

| Choice | It can reach | For how long | The cost |
|---|---|---|---|
| **No git credential on the VM.** Your workstation sends the code in and collects the result. | Nothing | — | You push from the workstation |
| **`run --git-token`.** A token for one repository with a short expiry, typed at `run`. | One repository | The session | A new token now and then |
| A deploy key for one repository, kept in `~/.ssh` on the VM | One repository | Until you replace it | Set up once per repository |
| A personal key or a broad token | Everything | Years | None, which is the problem |

The first two are described step by step in
[Everyday use](02-everyday-use.md#before-your-first-session-choose-how-work-gets-back-to-github).
The last two are not covered by this guide.

Trust runs one way: from your workstation to the VM, never back. The VM
holds no key to your workstation. **Do not forward your SSH agent** to the
VM (`ssh -A`).

### Letting the agent push by itself (`--git-relay`)

```bash
./sandbox run https://github.com/<you>/<project>.git --git-relay
```

This starts one more container, the **git relay**, which holds a git token
you type in for that session. It lets the agent push only to the session's
own branch in that one repository.

Know what you give up before using it:

- What the agent pushes this way **skips `export`**: no review printout, no
  RUNS LATER section, no secret scan.
- The relay cannot tell a rewrite of history from an ordinary push. Protect
  the branch against force-pushes on GitHub or GitLab.
- Use a token that can push to that one repository only, with a short
  expiry.

## Revoking and replacing a credential

**Revoke** means telling the service to stop accepting a credential. Do it
when the VM is lost or deleted, when you suspect a leak, or when you stop
using the sandbox.

### The model credential

1. **Cancel it at the vendor.**
   - Claude subscription token: sign in to claude.ai as the dedicated
     account, open **Settings**, then **Claude Code**, and revoke the token.
   - ChatGPT login for Codex: sign in to chatgpt.com as the dedicated
     account, open **Settings**, then **Security**, and log out of all
     devices.
   - API key: delete the key in the vendor's console.
2. **End any running session**, because a running session keeps the
   credential in memory. Export first if you want the work:

   ```bash
   ./sandbox export
   ./sandbox destroy
   ```

3. **Delete the stored copy on the VM.** For a Claude subscription token:

   ```bash
   secret-tool clear service agent-sandbox agent claude auth oauth
   ```

   For another agent or an API key, replace `claude` with `codex` or
   `opencode`, and `oauth` with `apikey`. `./sandbox login` prints the exact
   line for the credential it stores.

4. **To replace it,** create a new credential and run `./sandbox login`
   again, as in [Storing a model credential](#storing-a-model-credential).

The Claude subscription token expires after one year. Replace it the same
way before then.

### The git token

Delete it on GitHub under **Settings**, **Developer settings**, **Personal
access tokens**, **Fine-grained tokens**, or let it expire. The sandbox
forgets its copy at `destroy`.

### The keyring password

There is no supported way in this project to change the keyring's password
or to recover a forgotten one. If it is lost, the keyring has to be created
again and the model credential stored again; see
[Troubleshooting](07-troubleshooting.md#the-keyring-password-is-not-accepted).

### Access to the VM

To stop a workstation's SSH key from reaching the VM, an admin removes its
line from `/home/sandboxer/.ssh/authorized_keys` on the VM. This guide has
not tested that procedure.

Next: [Network access](04-network-access.md).
