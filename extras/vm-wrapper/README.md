# Optional: two recipes for a throwaway VM

This folder holds two example files that each create a virtual machine
ready for agent-sandbox on your own computer.

> **Never run.** The header of each file says its authors never started it.
> Both build **Ubuntu 24.04**, not the Debian 13 or Ubuntu 26.04 LTS that
> the [install guide](../../docs/01-install.md) covers. Treat them as a
> starting point, and run `./sandbox doctor` inside the VM before anything
> else.

| File | For | Start command given in the file |
|---|---|---|
| `agent-sandbox.yaml` | [Lima](https://lima-vm.io) | `limactl start --name=agent-sandbox ./agent-sandbox.yaml` |
| `cloud-init.yaml` | [Multipass](https://multipass.run) | `multipass launch 24.04 --name agent-sandbox --cpus 4 --memory 8G --disk 50G --cloud-init cloud-init.yaml` |

## What each recipe sets up

Both do the same things on first start:

- install `podman`, `uidmap`, `slirp4netns`, `passt`, `catatonit`,
  `dbus-user-session`, `git`, `jq` and `libsecret-tools`;
- try to install `gitleaks` from Ubuntu's packages, and print a note if
  there is none;
- create a user named `sandbox` with no password and no administrator
  rights;
- let ordinary users set resource limits;
- create a 20 GB disk store at `/var/lib/agent-sandbox-store`, owned by
  that user and opened at every start;
- keep that user's background services running when nobody is logged in.

The Lima recipe also mounts none of your folders, does not pass on your SSH
keys, and forwards no ports. Multipass does none of those things unless
asked. Do not name a Multipass VM `primary`: Multipass shares your home
folder with a VM of that name.

## How they differ from the install guide

| | These recipes | The install guide |
|---|---|---|
| Operating system | Ubuntu 24.04 | Debian 13 or Ubuntu 26.04 LTS |
| Account name | `sandbox` | `sandboxer` |
| Memory | 8 GB | 12 GB, or 8 GB with smaller settings |
| gitleaks | Ubuntu's package, whatever version that is | Release 8.30.1, installed by hand |
| Keyring packages | `libsecret-tools` only | Also `gnome-keyring` and `python3-gi` |

Two consequences. With 8 GB, a session with the standard settings may be
refused for lack of memory; see the smaller settings in
[Install, step 9](../../docs/01-install.md#smaller-settings-for-a-vm-with-8-gb).
And if Ubuntu's gitleaks is older than 8.18, `push` and `pr` refuse until a
newer one is installed.

The comments in both files say the sandbox refuses to run as a user who
can become administrator. It does not: it refuses `root`, and only warns
about an account with `sudo`. Use the `sandbox` user anyway.

## Entering and deleting the VM

The Lima file gives these two commands:

| | Lima |
|---|---|
| Enter, as the `sandbox` user | `limactl shell agent-sandbox sudo -iu sandbox` |
| Delete, with everything in it | `limactl delete --force agent-sandbox` |

The Multipass file gives no commands for entering or deleting the VM; use
Multipass's own. Either way, enter through the VM's first user and switch
to `sandbox`.

Inside the VM, continue with the install guide from
[step 8](../../docs/01-install.md#8-download-agent-sandbox).

When you are finished, export your work, copy it out, and delete the VM. A
machine that has run untrusted code is only as trustworthy as that code.
