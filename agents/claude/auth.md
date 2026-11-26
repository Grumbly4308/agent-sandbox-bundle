# Claude Code: which credential it takes

Claude Code runs in the sandbox with one of two credentials. In both cases
the agent's container holds only a placeholder; the real credential is
held by the credential helper container. The step-by-step instructions are
in [Credentials](../../docs/03-credentials.md).

| `--auth` | Credential | Stored with |
|---|---|---|
| `oauth` (the default) | A token printed by `claude setup-token` | `./sandbox login` |
| `apikey` | An Anthropic API key | `./sandbox login --agent claude --auth apikey` |

## A subscription token (`--auth oauth`)

`./sandbox login` tells you to run `claude setup-token` on a machine where
you are signed in to Claude Code, and asks you to paste what it prints. The
sandbox describes that token as valid for one year and able to make model
requests and nothing else.

The login you use with Claude Code on your own computer is not read or
copied.

Tested: a session with this credential answered through the sandbox on the
project's Debian 13 test machine in October 2026, with Claude Code 2.1.283.

## An API key (`--auth apikey`)

`login` asks for the key at a hidden prompt and stores it. Start sessions
with `--agent claude --auth apikey`.

Not tested against the real service: this route has been run against a
stand-in only.

## What limits the cost

The sandbox stops a session after a set number of model requests (500 by
default, `--budget`). That is a count, not an amount of money, and it
starts again when a stopped session is resumed. The spending limit is
whatever you set on the account or the API workspace.

## Revoking

1. Cancel the credential at the provider. The sandbox's own directions:
   - subscription token: sign in to claude.ai as that account, open
     Settings, then Claude Code, and revoke the token;
   - API key: delete the key in the provider's console.
2. End running sessions with `./sandbox destroy`. A running session keeps
   the credential in its helper container's memory.
3. Delete the stored copy:

   ```bash
   secret-tool clear service agent-sandbox agent claude auth oauth
   ```

   Use `apikey` in place of `oauth` for a key.
