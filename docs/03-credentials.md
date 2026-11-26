# Credentials

A **credential** is anything that proves who you are to a service: a
password, a login, a token, a key. This page lists the credentials
agent-sandbox deals with, where each one is kept, and how to replace or
cancel one.

Commands are typed on the **VM, as `sandboxer`, inside `~/agent-sandbox`**,
unless a block says **Workstation**. They are the same on Debian 13 and
Ubuntu 26.04.

## The short version

- **The agent never holds a credential of yours.** It is given a
  placeholder that is worth nothing.
- **The VM may hold two:** the model credential and, if you choose, a git
  token for one repository.
- **You decide whether the VM stores the model credential** between
  sessions (in a keyring) or asks for it each time.

| Credential | Used for | Where it is | Until |
|---|---|---|---|
| Model credential | Requests to the AI model | In the keyring, or typed at each start. During a session, in the memory of one helper container. | You delete it |
| Keyring password | Opening the keyring after a restart | With you. Not on the VM. | You make a new keyring |
| Git token (optional) | Copying one repository and pushing to it | In memory on the VM | The session is destroyed, its time limit passes, or the VM restarts |
| Your SSH key | Logging in to the VM | On your workstation | — |

> **Warning.** Type or paste a real credential only at a prompt the sandbox
> shows before the agent starts. Those prompts show nothing as you type.
> Never put a credential in a file, a chat, an email or a command line, and
> never type one into the agent's screen.

## How the agent uses the model without your login

```
agent  --placeholder-->  credential sidecar  --real credential-->  proxy  -->  model provider
```

- The agent's program is started with a placeholder and told to send its
  model requests to the **credential sidecar**, a small helper container.
- The sidecar swaps the placeholder for the real credential and forwards
  the request to the model provider.
- The agent itself is not allowed to reach the model provider.
- The sandbox hands the real credential to the sidecar when a session
  starts. It is not written to a file or placed in the agent's container.

The sidecar also counts requests and refuses more once the session's
**budget** is used up (500 by default; `--budget` changes it).

> **Warning.** The budget counts requests, not money. It also starts again
> from zero whenever a stopped session is resumed. The only limit on
> spending is the one you set on the account itself.

## Which login to use

To let the agent talk to the AI model, you give the sandbox a login:
either a Claude or ChatGPT subscription, or an API key. Any account works.
Nothing in the sandbox checks which account it is.

Two things are worth doing with whichever login you use:

- Know where its spending limit is set. The sandbox does not limit money;
  the plan or the API key's spending cap does.
- Know how to revoke it. See
  [Revoke or replace a credential](#revoke-or-replace-a-credential).

## Which credential each agent takes

| Agent | `--auth oauth` (subscription, the default) | `--auth apikey` |
|---|---|---|
| `claude` (Claude Code) | A token printed by `claude setup-token` | An Anthropic API key |
| `codex` (Codex) | Your ChatGPT login, as the file `auth.json` | An OpenAI API key |
| `opencode` (OpenCode) | Refused | An Anthropic API key |

What has been run against the real services: Claude Code with a
subscription, and Codex with a subscription. Every API-key route, and
OpenCode as a whole, have only been run against a stand-in.

## Store a model credential

Storing needs the keyring from
[Install, step 10](01-install.md#10-optional-create-a-keyring). Without a
keyring, skip this section: `./sandbox run` asks for the credential itself.

### Claude Code with a subscription

1. **Workstation,** where Claude Code is installed and signed in with the
   account you want to use:

   ```bash
   claude setup-token
   ```

   Copy the token it prints. The sandbox describes it as valid for one year
   and able to make model requests and nothing else.

2. **VM, as sandboxer:**

   ```bash
   ./sandbox login
   ```

   At `Paste that token:`, paste and press Enter.

**You should see:** `Stored in your OS keyring as agent-sandbox / claude /
oauth.`

### An API key

Create the key in the provider's console. Then:

```bash
./sandbox login --agent claude --auth apikey
```

Use `--agent codex` or `--agent opencode` for those agents. At
`Paste the API key for <agent>:`, paste and press Enter.

Start sessions for that agent with the same two options:

```bash
./sandbox run <repository> --agent claude --auth apikey
```

### Codex with a ChatGPT subscription

> **Partly tested.** A Codex subscription session ran on the project's test
> machine. The automatic renewal of the login described below has never
> been observed against the real service.

Codex's login is a file named `auth.json`, written by the Codex program
when you sign in. The sandbox stores the whole file in the keyring. During
a session it gives the helper container only a short-lived part of it, and
renews the login from the VM when it is about to run out.

This choice needs the keyring. There is no "type it each time" alternative.

1. **Workstation,** where the Codex program is installed: sign in with
   `codex login`. It writes the file `~/.codex/auth.json`.

2. **Workstation.** Copy the file to the VM:

   ```bash
   scp ~/.codex/auth.json sandboxer@<vm-address>:codex-auth.json
   ```

3. **VM, as sandboxer:**

   ```bash
   ./sandbox login --agent codex
   ```

   At `Path to that file`, type `/home/sandboxer/codex-auth.json` and press
   Enter.

   **You should see:** `Stored in your OS keyring as agent-sandbox / codex /
   oauth.`

4. **VM, as sandboxer.** Delete the copied file:

   ```bash
   rm ~/codex-auth.json
   ```

> **Warning.** Once the VM renews the login, the copy on your workstation
> stops working. Do not rely on that workstation login afterwards; sign in
> there again if you need Codex there.

## The keyring

The keyring belongs to the `sandboxer` account and is protected by the
password you chose when creating it.

- **After every restart of the VM it is locked.** `run`, `resume` and
  `login` notice, print `Your keyring is locked (it is after every reboot).
  Its password opens it for this boot.`, and ask `Keyring password:`. You
  get three tries.
- To unlock it by hand: `scripts/keyring-unlock.py`.
- To see its state: `./sandbox doctor`. The line reads `the keyring is
  unlocked`, `your keyring is locked` or `your account has no keyring`.

What the keyring is good for: the credential is not in any file the sandbox
writes, and not in your command history. What it is not: a defence against
an agent that has escaped its container while the keyring is open.

**Without a keyring** the sandbox asks `Credential for <agent> (<auth>),
used for this session only:` at each start, and saves nothing.

## Git credentials

The agent's container never holds one. Your repository is copied on the VM,
handed in as a single file, and the result is brought out the same way.

Whether the **VM** holds one is your choice, described in
[Everyday use](02-everyday-use.md#before-the-first-session-how-will-the-work-reach-your-repository):

| Choice | What a break-out from the container could find on the VM |
|---|---|
| Nothing on the VM; your workstation moves the code | No git credential |
| `--git-token`: a token for one repository, typed at start | That one token, for as long as the session holds it |
| A key or login kept in the `sandboxer` account | Whatever that key or login can reach |

> **Warning.** Do not keep a personal SSH key, or a token that reaches all
> your repositories, on the VM. Do not connect to the VM with `ssh -A`.

### How `--git-token` behaves

- The repository address must start with `https://`.
- The token is kept by a small git helper program in memory. It is not
  written to a file and not given to any container.
- It is forgotten when the session is destroyed, when the session's time
  limit passes, and when the VM restarts. `resume` then warns: `the
  session's git token is gone`. `push` still works; git asks you for the
  token.
- The sandbox logs in with the user name `oauth2` when the host name
  contains `gitlab`, and `x-access-token` otherwise.

### Letting the agent push by itself: `--git-relay`

```bash
./sandbox run https://<git-host>/<you>/<project>.git --git-relay
```

This adds one more helper container that holds a git token and lets the
agent push its own branch, and only that branch, to that one repository.
The sandbox says plainly what you give up:

```
What it pushes does NOT go through export: no diff review, no secret scan.
```

Use it only if you accept that. Give it a token that can push to that one
repository and nothing else.

## Revoke or replace a credential

**Revoke** means telling the service to stop accepting a credential. Do it
if the VM is lost or deleted, if you suspect a leak, or when you stop using
the sandbox.

### The model credential

1. **Cancel it at the provider.** The sandbox gives these directions:

   | Credential | Where |
   |---|---|
   | Claude subscription token | Sign in to claude.ai as that account, open Settings, then Claude Code, and revoke the token. |
   | ChatGPT login for Codex | Sign in to chatgpt.com as that account, open Settings, then Security, and log out of all devices. |
   | API key | Delete the key in the provider's console. |

   These menus belong to the providers and may have changed.

2. **End running sessions.** A running session keeps the credential in its
   helper container's memory.

   ```bash
   ./sandbox export
   ./sandbox destroy
   ```

3. **Delete the stored copy.** For a Claude subscription token:

   ```bash
   secret-tool clear service agent-sandbox agent claude auth oauth
   ```

   For other credentials, replace `claude` with `codex` or `opencode`, and
   `oauth` with `apikey`. `./sandbox login` prints the exact line whenever
   it stores a credential.

4. **To replace it,** create a new one and run `./sandbox login` again.
   Storing again overwrites the old entry.

### The git token

Delete it on your git service, or let it expire. The sandbox's own copy is
gone when the session is destroyed.

### The keyring password

There is no command to change it and no way to recover it. If it is lost,
the keyring must be made again, which discards what is in it. See
[Troubleshooting](07-troubleshooting.md#the-keyring-password-is-not-accepted).

Next: [Network access](04-network-access.md).
