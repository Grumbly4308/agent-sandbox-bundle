# Network access: which sites the agent can reach

The agent's container has no direct connection to the internet. Everything
it sends out goes through a **proxy**: a gatekeeper program in a separate
container that checks each request against a list of approved sites, the
**allowlist**. Anything not on the list is refused.

Commands on this page are typed on the **VM as `sandboxer`**, inside
`~/agent-sandbox`. They are the same on Debian 13, Ubuntu 26.04 and Fedora.

## What the proxy allows

- Only secure (HTTPS) connections, on port 443.
- Only to sites on the allowlist, named by host name. A bare IP address is
  refused.
- The agent may **not** reach the model vendor's sites at all. Model
  requests go through the credential sidecar instead
  ([Credentials](03-credentials.md#how-the-agent-uses-the-model-without-holding-your-login)).
- Everything else is refused.

The proxy sees **which site** the agent asked for. It does not see or record
what was sent.

## What is allowed by default

Three sites, listed in `policy/allowlist.base.txt`:

| Site | Why |
|---|---|
| `registry.npmjs.org` | Installing JavaScript packages with `npm install` |
| `pypi.org` | Installing Python packages with `pip install`: the index |
| `files.pythonhosted.org` | Installing Python packages with `pip install`: the files |

`github.com` is **not** on the list. Your repository arrives as a file, so
the agent does not need it.

## See what was refused

```bash
./sandbox logs proxy
```

This prints one line per request. A line containing `TCP_DENIED/403` is the
proxy refusing a site, and the line names the site the agent wanted. That is
usually all you need to decide whether to allow it.

## Allow one more site

```bash
./sandbox allow <host> --reason "<why the agent needs it>"
```

For example, with a made-up site:

```bash
./sandbox allow docs.example.com --reason "API documentation the tests quote"
```

- It takes effect at once, for running sessions and all later ones. Nothing
  restarts.
- The reason is required and is stored beside the entry.
- Your entries are kept in `~/.config/agent-sandbox/allowlist.local`, not in
  this repository.

Variations:

| Command | What it does |
|---|---|
| `./sandbox allow <host> --reason "<why>" --until <YYYY-MM-DD>` | The entry stops being used after that date. |
| `./sandbox allow <host>:<port> --reason "<why>"` | Allows a port other than 443. |
| `./sandbox allow --preset github-downloads --reason "<why>"` | Adds three GitHub sites that only serve downloads: `codeload.github.com`, `objects.githubusercontent.com` and `raw.githubusercontent.com`. It does not make `git clone` from GitHub work inside the session. |
| `./sandbox allow --url <url> --reason "<why>"` | For an `https://` address, only the host name is enforced; the command says so when you run it. |

> **Warning.** The proxy checks **who** the agent talks to, not **what** it
> says. Any site that accepts uploads is a way for your code to leave: a
> hostile agent could send it there under somebody else's account. `allow`
> warns you when you add such a site. Add as few sites as you can, and
> prefer `--until` for temporary needs. `registry.npmjs.org` is such a site;
> it is on the default list because `npm install` cannot work without it.

## Remove a site you added

```bash
./sandbox deny <host>
```

This removes an entry you added with `allow`. It applies at once.

## Sites that cannot be added

`policy/never-allow.txt` lists sites that `allow` always refuses: shared
file storage, tunnelling services, paste sites and similar. On those, a host
name says nothing about who is on the other end. The model vendor's sites
cannot be added to the agent's list either.

## Things that look like faults but are intended

- **`Could not resolve host`** inside the session. The agent has no name
  lookup of its own; only the proxy looks names up. Programs that use the
  proxy settings are unaffected. A program that ignores them cannot reach
  the network at all.
- **`git push` fails inside the session.** There is no git credential
  inside. Use `./sandbox export` and `./sandbox push`.
- **A database started with `--service` cannot reach the internet.** Only
  the agent, the sidecar and the git relay may use the proxy.

The design behind these rules is in the
[Threat model](00-threat-model.md).

Next: [Agents, toolchains and services](05-agents-and-toolchains.md).
