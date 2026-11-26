# Network access

The agent's container has no connection of its own to the internet.
Everything it sends out passes through a **proxy**: a gatekeeper program in
a separate container. The proxy compares each request with a list of
approved sites, the **allowlist**, and refuses the rest.

Commands are typed on the **VM, as `sandboxer`, inside `~/agent-sandbox`**.
They are the same on Debian 13 and Ubuntu 26.04. The proxy's rules, and
adding and removing a site without a restart, were run on the project's
Debian 13 test machine.

## What the agent can reach to begin with

Three sites, listed in the file `policy/allowlist.base.txt`:

| Site | Why it is there |
|---|---|
| `registry.npmjs.org` | Installing JavaScript packages |
| `pypi.org` | Installing Python packages: the index |
| `files.pythonhosted.org` | Installing Python packages: the files |

Nothing else. In particular `github.com` is left out on purpose.

The rules the proxy applies:

- Secure connections (HTTPS, port 443) to a listed site are allowed.
- A site must be named. A request to a bare number address is refused.
- Ordinary unencrypted web traffic (port 80) is closed.
- The model provider's own sites are closed to the agent. Only the
  credential helper may reach them
  ([Credentials](03-credentials.md#how-the-agent-uses-the-model-without-your-login)).

The proxy sees which site was asked for. Inside a secure connection it
cannot see the address of the page or what was sent.

## See what was refused

```bash
./sandbox logs proxy
```

This prints the proxy's whole record for the session: one line per request,
allowed or refused, with the name of the site. Refused requests carry a
status of `403`. The site name on such a line is what you would add, if you
decide the agent should have it.

## Allow another site

```bash
./sandbox allow <host> --reason "<why the agent needs it>"
```

For example, for the made-up site `docs.example.com`:

```bash
./sandbox allow docs.example.com --reason "API documentation the tests quote"
```

**You should see:** `==> allowed docs.example.com`, and for each running
session `==> session <session>: the proxy has re-read its lists`.

- A reason is required.
- It applies at once to every running session and to all later ones.
  Nothing restarts.
- Write the name in lower case, without `https://` and without a path.
- A name with a dot in front, such as `.example.com`, means that site and
  everything beneath it.
- Your entries are kept in `~/.config/agent-sandbox/allowlist.local`. All
  sessions share them.

> **Warning.** The proxy checks **where** the agent connects, not **what**
> it sends. A site that accepts uploads is a way for your code to leave: an
> agent that has been led astray can send it there under someone else's
> account. When you allow such a site the sandbox says so:
> `warning: <host> accepts uploads.` Allow as little as you can.
> `registry.npmjs.org` is such a site and is on the list only because
> installing JavaScript packages cannot work without it.

### Other forms

| Command | Effect |
|---|---|
| `./sandbox allow <host> --reason "<why>" --until <YYYY-MM-DD>` | The entry counts up to and including that day. |
| `./sandbox allow <host>:<port> --reason "<why>"` | Opens one other port on one exact site. |
| `./sandbox allow --preset github-downloads --reason "<why>"` | Adds three GitHub sites that serve downloads: `codeload.github.com`, `objects.githubusercontent.com`, `raw.githubusercontent.com`. Copying a repository from `github.com`, and download links that start on `github.com` itself, still do not work. |
| `./sandbox allow --url <url> --reason "<why>"` | For an `https://` address this allows the **whole site**, because the proxy cannot see pages inside a secure connection. The sandbox tells you so. For an `http://` address it opens only addresses that start with the one you gave. |

Two things to know about `--until`:

- An expired entry is dropped the next time the lists are written: at the
  next `run`, `allow` or `deny`. A session that is already running keeps it
  until then.
- Running `allow` again for a site that is already listed does not change
  its end date. Remove the entry with `deny` first, then add it again.

## Remove a site you added

```bash
./sandbox deny <host>
```

Give the value exactly as you allowed it. For a preset, give the preset's
name.

**You should see:** `==> removed <host>`.

Only your own entries can be removed this way.

## Sites that are always refused

`allow` refuses some sites whatever the reason, and says why:

- **The model providers' sites** (`api.anthropic.com`, `chatgpt.com`,
  `api.openai.com`). They are for the credential helper only.
- **Sites on `policy/never-allow.txt`:** shared file storage, tunnelling
  services, paste sites and request catchers. On these, a site name says
  nothing about who is at the other end.
- **A name wide enough to include one of those**, such as `.openai.com`.

## Things that look like faults but are intended

| What you see inside a session | Why |
|---|---|
| A program cannot look up a site's name | The agent's container has no name lookup. Only the proxy looks names up, after the name has matched the list. A program that does not use the proxy settings cannot reach the network at all. |
| `git push` fails | There is no git login inside. Use `./sandbox export` and then push; see [Everyday use](02-everyday-use.md#send-the-work-to-your-repository). |
| A database started with `--service` cannot reach the internet | The proxy answers only the agent, the credential helper and the git relay. |

The reasoning behind these rules is in the
[Threat model](00-threat-model.md).

Next: [Agents, toolchains and services](05-agents-and-toolchains.md).
