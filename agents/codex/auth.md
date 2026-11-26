# Codex: which credential it takes

Codex runs in the sandbox with one of two credentials. In both cases the
agent's container holds only placeholders; the real credential is held
outside it. The step-by-step instructions are in
[Credentials](../../docs/03-credentials.md).

| `--auth` | Credential | Stored with |
|---|---|---|
| `oauth` (the default) | Your ChatGPT login, as the file `auth.json` written by `codex login` | `./sandbox login --agent codex` |
| `apikey` | An OpenAI API key | `./sandbox login --agent codex --auth apikey` |

## A ChatGPT subscription (`--auth oauth`)

A ChatGPT login has two parts: a short-lived access token and a long-lived
refresh token that obtains new ones. The sandbox keeps them apart.

- `login` asks for the path of `auth.json` and stores the whole file in
  the keyring. This choice therefore needs the keyring; there is no "type
  it each time" alternative.
- At each start, only the access token and the account's identifier are
  handed to the credential helper container. The refresh token never
  enters a container.
- When fewer than ten minutes remain on the access token, the sandbox
  renews the login from the VM, stores the renewed login in the keyring,
  and hands the helper the new access token. This needs `jq` and `curl` on
  the VM.
- Codex insists on a secure connection to its backend, so for this
  credential the helper speaks HTTPS with a certificate the sandbox makes
  for each session. This needs `openssl` on the VM.

After the first renewal, any other copy of that `auth.json` stops working.

Tested: a session with this credential answered through the sandbox on the
project's Debian 13 test machine in October 2026. Not tested: the renewal,
which has never been made against the real service.

## An API key (`--auth apikey`)

`login` asks for the key at a hidden prompt and stores it. Start sessions
with `--agent codex --auth apikey`.

Not tested against the real service.

## What limits the cost

The sandbox stops a session after a set number of model requests (500 by
default, `--budget`). Codex's web searches count as requests. That is a
count, not an amount of money, and it starts again when a stopped session
is resumed. The spending limit is whatever you set on the account or the
API project.

## Revoking

1. Cancel the credential at the provider. The sandbox's own directions:
   - ChatGPT login: sign in to chatgpt.com as that account, open Settings,
     then Security, and log out of all devices;
   - API key: delete the key in the provider's console.
2. End running sessions with `./sandbox destroy`.
3. Delete the stored copy:

   ```bash
   secret-tool clear service agent-sandbox agent codex auth oauth
   ```

   Use `apikey` in place of `oauth` for a key.
