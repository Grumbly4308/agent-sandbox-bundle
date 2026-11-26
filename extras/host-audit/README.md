# Optional: watching a sandbox from outside

This folder holds example rule files for three auditing tools that can
record, from the VM itself, what the sandbox's containers do.

> **Never loaded or tested.** Each file's own header says so. All three need
> administrator rights on the VM. None is one of the sandbox's protections:
> they stop nothing, they only record.

You do not need any of this to use agent-sandbox. The sandbox's own logs
are described in [Maintenance](../../docs/06-maintenance.md#logs).

| File | Tool | What it would record |
|---|---|---|
| `agent-sandbox.rules` | auditd, the Linux audit service | Every program started and every connection opened by the agent's user, and every write to the sandbox's records folder |
| `falco-rules.yaml` | Falco | Program starts and connections in a session's containers |
| `tetragon-policy.yaml` | Tetragon | The network connections of one container |

This guide gives no commands for installing or loading these tools. Follow
each tool's own documentation, and treat the result as unverified.

## What each file needs filled in

Each file has placeholders that must be replaced before use. The files'
headers explain them; in brief:

**`agent-sandbox.rules`**

| Placeholder | Replace with |
|---|---|
| `@AGENT_HOST_UID@` | The agent's user number as seen from the VM: the start of the sandbox account's range in `/etc/subuid`, plus 61000, minus 1. To see the range: `grep sandboxer /etc/subuid`. |
| `@STATE_DIR@` | The sandbox's records folder, for example `/home/sandboxer/.local/state/agent-sandbox`. It must exist when the rules are loaded. |

These rules cannot tell one session from another. They see the agent of
every session of that account, and nothing of the helper containers. On an
ARM machine, the file says to delete its two `arch=b32` lines if the tool
refuses them.

**`falco-rules.yaml`**

| Placeholder | Replace with |
|---|---|
| `SESSION` | The session's name, or `asb-` to cover every session |

Falco learns container names through a Podman service that the sandbox
does not use and, in the file's words, "is better off without". The file
contains an alternative that matches on the user number instead. Its header
suggests checking the file with `falco --validate falco-rules.yaml` first.

**`tetragon-policy.yaml`**

| Placeholder | Replace with |
|---|---|
| `SESSION` | The session's name |
| `PIDNS` | A number that identifies the agent's container. The file's header gives the two commands that print it. It changes each time a container is created, so the file must be prepared again for every session. |
