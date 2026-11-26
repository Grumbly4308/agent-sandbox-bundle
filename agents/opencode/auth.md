# OpenCode: which credential it takes

OpenCode runs in the sandbox with **an Anthropic API key only**.

```bash
./sandbox login --agent opencode --auth apikey
./sandbox run <repository> --agent opencode --auth apikey
```

`--auth oauth` is refused for this agent, by `./sandbox` before anything
is created and again inside the container.

The agent's container holds only a placeholder key; the real one is held
by the credential helper container. General instructions are in
[Credentials](../../docs/03-credentials.md).

## Why no subscription login

The project recorded two reasons when it made this decision:

- OpenCode is not made by a model provider. As the project reads the
  providers' terms, a Claude or ChatGPT subscription login is meant for
  the provider's own programs. Check the terms of your own plan.
- In a trial on 1 October 2026, OpenCode's subscription sign-in ignored
  the address it was configured with and contacted the provider directly.
  The sandbox depends on every model request passing through its
  credential helper, so such a login would have to be placed inside the
  agent's container, which the sandbox never does.

## Not tested

OpenCode's image builds and the program starts. It has never completed a
request to a real provider through the sandbox.

## What limits the cost

The sandbox stops a session after a set number of model requests (500 by
default, `--budget`). That is a count, not an amount of money. The
spending limit is whatever you set on the API workspace the key belongs
to.

## Revoking

1. Delete the key in the provider's console.
2. End running sessions with `./sandbox destroy`.
3. Delete the stored copy:

   ```bash
   secret-tool clear service agent-sandbox agent opencode auth apikey
   ```
