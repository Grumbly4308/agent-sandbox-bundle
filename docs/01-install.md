# Install agent-sandbox on a virtual machine

This page prepares a new virtual machine (VM) to run agent-sandbox. Follow
it from top to bottom, one block at a time. After each block, compare what
you see with the "You should see" line before going on.

It covers two operating systems, each freshly installed with nothing added:

- **Debian 13 "trixie"**
- **Ubuntu 26.04 LTS**

Where the commands differ, the block is labelled with the system it is for.
Run only the block for your system.

## How far this page has been tested

Be clear about this before you start.

| | Debian 13 | Ubuntu 26.04 LTS |
|---|---|---|
| The sandbox's protections, checked on a real machine | Yes, in October 2026, with Podman 5.4.2 | No |
| This install procedure, run start to finish on a fresh system | No | No |

The project's records show its protections holding on one Debian 13 machine.
That machine was not freshly installed, and no log shows the setup commands
being typed, so nobody has yet followed this page from an empty system to the
end. The commands come from the project's own test plan, from what its
programs check for, and from the fixes they print.

The safety net is step 9. The `./sandbox doctor` command tests the machine
itself and prints the fix for anything that is wrong.

## Words used on this page

| Word | Meaning |
|---|---|
| **Terminal** | The window where you type commands. |
| **SSH** | The usual way to open a terminal on another machine. |
| **Workstation** | Your own laptop or desktop. |
| **Admin** | The VM's first user, who may run commands with `sudo`. |
| **`sudo`** | Put before a command to run it with administrator rights. |
| **Container** | A walled-off group of programs. **Podman** is the software that runs containers. |
| **Session** | One AI agent working on one copy of one repository. |
| **`<like-this>`** | A placeholder. Replace it, angle brackets included, with your own value. |

Every block says where to type it:

- **Workstation**
- **VM, as admin**
- **VM, as sandboxer** — the account you create in step 4

## Steps

1. [Decide the size of the VM](#1-decide-the-size-of-the-vm)
2. [Create the VM and log in](#2-create-the-vm-and-log-in)
3. [Install the packages](#3-install-the-packages)
4. [Create the account that runs the sandbox](#4-create-the-account-that-runs-the-sandbox)
5. [Create the disk store](#5-create-the-disk-store)
6. [Restart, then log in as sandboxer](#6-restart-then-log-in-as-sandboxer)
7. [Install the secret scanner](#7-install-the-secret-scanner)
8. [Download agent-sandbox](#8-download-agent-sandbox)
9. [Check the machine with the doctor](#9-check-the-machine-with-the-doctor)
10. [Optional: create a keyring](#10-optional-create-a-keyring)
11. [Optional: store the model credential](#11-optional-store-the-model-credential)

---

## 1. Decide the size of the VM

| Resource | Amount | Why |
|---|---|---|
| Memory | **12 GB** for one session with the standard settings | One session may use up to 6.5 GB, and the system needs memory of its own. `run` refuses a session when the limits of all running sessions together are more than the VM's memory. |
| Memory, smaller option | **8 GB**, with the smaller settings at the end of step 9 | That is what the project's test used: 3.5 GB per session, because only 6.3 GB of its 8 GB was free. Two such sessions fit in 8 GB. |
| Processor cores | **2 or more** | The agent is given 2 by default. |
| Disk | **50 GB** | 20 GB becomes the store for the agents' work. The rest holds the system and the container images. This figure is the one in the project's own VM examples; the images' exact size is not recorded. |

For two sessions at the same time, add another 6.5 GB of memory.

You also need:

- **On your workstation:** an SSH program (`ssh` is built into Linux, macOS
  and current Windows) and a web browser.
- **An SSH key on your workstation.** If you have none, run
  `ssh-keygen -t ed25519` there and press Enter at each question. It creates
  two files. `id_ed25519.pub` is the public half, which you may hand out.
  `id_ed25519` is the private half. Never share it.
- **Internet access from the VM.** The setup downloads packages, container
  images and the agent programs.
- **An account with an AI model provider.** See step 11.
- **A git repository** for the agent to work on, for example on GitHub or
  GitLab.

## 2. Create the VM and log in

1. Create the VM with your provider or VM software. Choose Debian 13 or
   Ubuntu 26.04 LTS and the size from step 1. When asked for an SSH key,
   give the **public** half.
2. Note the VM's IP address and the name of its first user. Your provider
   shows both. The user is often `debian`, `ubuntu` or `root`.

**Workstation:**

```bash
ssh <admin-user>@<vm-address>
```

The first time, `ssh` asks whether to continue connecting. Type `yes` and
press Enter.

**You should see:** a prompt that shows the VM's name, not your
workstation's.

> **Warning.** Do not add `-A` to the `ssh` command. That option lends your
> workstation's SSH key to the VM. Nothing in this guide needs it.

**If your first user is `root`,** or a command later answers
`sudo: command not found`: you are on a system without `sudo`. Log in as
`root` and type every "as admin" command **without** the word `sudo`.

## 3. Install the packages

### Debian 13

**VM, as admin:**

```bash
sudo apt update
sudo apt full-upgrade -y
sudo apt install -y podman netavark uidmap slirp4netns passt catatonit \
  dbus-user-session adduser procps iproute2 \
  git jq curl ca-certificates openssl \
  libsecret-tools gnome-keyring python3-gi
```

### Ubuntu 26.04 LTS

Podman lives in the part of Ubuntu's software catalogue called `universe`.
Check first that your system can see it.

**VM, as admin:**

```bash
sudo apt update
apt-cache policy podman
```

Look at the line that starts with `Candidate:`.

- It shows a version number: go on to the next block.
- It shows `(none)`: switch `universe` on, then check again.

  ```bash
  sudo apt install -y software-properties-common
  sudo add-apt-repository -y universe
  sudo apt update
  apt-cache policy podman
  ```

Then install:

```bash
sudo apt full-upgrade -y
sudo apt install -y podman netavark uidmap slirp4netns passt catatonit \
  dbus-user-session adduser procps iproute2 \
  git jq curl ca-certificates openssl \
  libsecret-tools gnome-keyring python3-gi
```

### Both systems

The first line fetches the list of available software. `full-upgrade`
brings the system up to date. The last command installs what the sandbox
uses.

**You should see:** the last command finishes without a line that starts
with `E:`. Such a line is an error. Read it before going on.

If a full-screen notice about restarting services or a new kernel appears,
press Enter to accept it. Step 6 restarts the VM.

### What each package is for

| Package | Why the sandbox needs it |
|---|---|
| `podman` | Runs the containers. Version 4.4 or newer is required; the doctor checks. |
| `netavark` | The networking Podman must use. The doctor refuses any other. |
| `uidmap`, `slirp4netns`, `passt`, `catatonit` | Let Podman run as an ordinary user with working networking, and provide the small starter program the sandbox puts in one of its containers. |
| `dbus-user-session` | Lets Podman ask the system to enforce memory and processor limits, and lets the keyring work over SSH. |
| `adduser` | Provides the command that creates the account in step 4. |
| `procps`, `iproute2` | Small system tools the launcher calls (`ps`, `ip`). |
| `git` | Copies your repository in and brings the agent's work out. Required. |
| `jq`, `curl`, `openssl` | Needed for a Codex subscription login and for updating the agent programs. `curl` also downloads the secret scanner in step 7. |
| `ca-certificates` | Lets `curl` and `git` verify secure connections. |
| `libsecret-tools`, `gnome-keyring`, `python3-gi` | The keyring that can hold the model credential between sessions (step 10). Only needed if you want that. |

Node.js is **not** needed on the VM. It is inside the container images.

## 4. Create the account that runs the sandbox

If a software fault ever let an agent out of its container, it would land in
the account that started it. So the sandbox runs from an account of its own
that cannot become administrator. The sandbox refuses outright to run as
`root`. For an account that can use `sudo`, the doctor prints a warning.

**VM, as admin (Debian 13 and Ubuntu 26.04):**

```bash
sudo adduser --disabled-password --gecos "" sandboxer
```

This creates a user named `sandboxer` with no password and no `sudo`
rights.

```bash
sudo loginctl enable-linger sandboxer
```

This lets the account's containers keep running after you log out.

```bash
sudo install -d -m 700 -o sandboxer -g sandboxer /home/sandboxer/.ssh
sudo install -m 600 -o sandboxer -g sandboxer ~/.ssh/authorized_keys /home/sandboxer/.ssh/authorized_keys
```

These two lines let you log in as `sandboxer` with the SSH key you already
use. If the second line answers `No such file or directory` and you are
logged in as `root`, use `/root/.ssh/authorized_keys` in place of
`~/.ssh/authorized_keys`.

**Check:**

```bash
grep sandboxer /etc/subuid /etc/subgid
```

**You should see:** one line from each file, each naming `sandboxer` with
two numbers after it. These are spare user numbers that Podman hands to
containers. If nothing is printed, carry on; the doctor in step 9 gives the
fix.

## 5. Create the disk store

The **disk store** is a storage area of fixed size, used only for the
agents' work. If an agent fills it, the agent is told the disk is full and
the VM's own disk is unaffected. Without a store, each session's work is
held in memory instead, which needs about 4 GB more memory per session and
is lost when the VM restarts.

Do this step **before** step 8. The sandbox notices the store only the
first time it runs.

**VM, as admin (Debian 13 and Ubuntu 26.04).** Run these one at a time:

```bash
sudo fallocate -l 20G /var/lib/agent-sandbox-store.img
```

Creates a 20 GB file.

```bash
sudo mkfs.ext4 -q -m 0 /var/lib/agent-sandbox-store.img
```

Puts an empty filesystem inside that file.

```bash
sudo mkdir -p /var/lib/agent-sandbox-store
```

Creates the folder where it will appear.

```bash
echo '/var/lib/agent-sandbox-store.img /var/lib/agent-sandbox-store ext4 loop,nosuid,nodev,nofail 0 0' | sudo tee -a /etc/fstab
```

Tells the system to open the store at every start, by adding one line to
the file `/etc/fstab`.

> **Warning.** Run that line **once only**. Run twice, it adds the line
> twice. Check with `grep -c agent-sandbox-store /etc/fstab`, which must
> print `1`. If it prints `2`, stop and ask someone experienced to remove
> the duplicate line; a damaged `/etc/fstab` can stop a machine from
> starting.

```bash
sudo mount /var/lib/agent-sandbox-store
sudo chown sandboxer: /var/lib/agent-sandbox-store
```

Opens the store now and hands it to `sandboxer`.

**Check:**

```bash
df -h /var/lib/agent-sandbox-store
```

**You should see:** one line under the heading, with a size of about `20G`
and a first column that starts with `/dev/loop`.

**Something is wrong if** the first column names the VM's main disk, such as
`/dev/sda1` or `/dev/vda1`. Then the `mount` line failed. Read the error it
printed.

## 6. Restart, then log in as sandboxer

The update in step 3 may have installed a new system core (kernel), which
takes effect at a restart. A restart also shows whether the store opens by
itself.

**VM, as admin:**

```bash
sudo reboot
```

The connection closes. Wait about a minute.

From here on you log in **as `sandboxer`**.

**Workstation:**

```bash
ssh sandboxer@<vm-address>
```

**You should see:** a prompt that starts with `sandboxer@`.

> **Warning.** Always reach this account this way, by SSH. Do not log in as
> admin and switch with `su` or `sudo -u`. Podman needs a real login
> session, and without one its limits do not work.

**VM, as sandboxer.** Check three things:

```bash
whoami
```

Must print `sandboxer`.

```bash
df -h /var/lib/agent-sandbox-store
```

Must again show about `20G` on a `/dev/loop` device. If it shows the main
disk instead, the store did not open at start-up. Log in as admin, run
`sudo mount /var/lib/agent-sandbox-store`, and note that you will have to do
so after each restart until `/etc/fstab` is corrected. That the store opens
by itself after a restart is not in the project's records.

```bash
podman info --format '{{.Host.Security.Rootless}} {{.Version.Version}} {{.Host.NetworkBackend}}'
```

Must print three words: `true`, a version of 4.4 or higher, and `netavark`.
If Podman prints an error instead, see
[Troubleshooting](07-troubleshooting.md#podman-problems).

## 7. Install the secret scanner

Before the agent's work may be sent on, the sandbox scans it for passwords
and keys with a program called **gitleaks**. Version 8.18 or newer is
required. Debian 13's own package is version 8.16, which the sandbox
refuses to use, so install the release the project tested, 8.30.1, directly
from the gitleaks project. Which version Ubuntu 26.04 packages is not
known to this guide, so do the same there.

This installs it for the `sandboxer` account only. No `sudo` is needed.

**VM, as sandboxer (Debian 13 and Ubuntu 26.04).** First find your
processor type:

```bash
uname -m
```

- `x86_64`: use the block below as it is.
- `aarch64`: replace `x64` with `arm64` in **all four** places below. The
  project's test used `x64` only.
- Anything else: stop. This guide does not cover it.

```bash
cd "$(mktemp -d)"
curl -fsSLO https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_linux_x64.tar.gz
curl -fsSLO https://github.com/gitleaks/gitleaks/releases/download/v8.30.1/gitleaks_8.30.1_checksums.txt
grep linux_x64.tar.gz gitleaks_8.30.1_checksums.txt | sha256sum -c
```

The first line moves to a new, empty temporary folder. The next two
download the program and the project's list of checksums. The last compares
the download with that list.

**You should see:** the file's name followed by `OK`.

> **Warning.** If you see `FAILED`, or nothing at all, **stop**. Do not run
> the next block. The download is not what the gitleaks project published.

```bash
tar -xzf gitleaks_8.30.1_linux_x64.tar.gz gitleaks
install -Dm755 gitleaks ~/.local/bin/gitleaks
cd ~
```

This unpacks the program and puts it in `~/.local/bin`, a folder for your
own programs.

Now log out and back in, so the system notices the new folder:

```bash
exit
```

**Workstation:**

```bash
ssh sandboxer@<vm-address>
```

**VM, as sandboxer:**

```bash
gitleaks version
```

**You should see:** `8.30.1`. If you see `command not found`, see
[Troubleshooting](07-troubleshooting.md#gitleaks-command-not-found).

## 8. Download agent-sandbox

**VM, as sandboxer (Debian 13 and Ubuntu 26.04):**

```bash
git clone https://gitlab.nightadapt.org/vbox_code/agent-sandbox-bundle ~/agent-sandbox
cd ~/agent-sandbox
```

This copies the project into the folder `agent-sandbox` in your home folder
and moves into it.

**You should see:** `ls` lists a file named `sandbox`.

**From now on, run every `./sandbox` and `scripts/` command from inside
`~/agent-sandbox`.** After each login, type `cd ~/agent-sandbox` first.

Next, tell git your name and email address. The agent's saved changes carry
them. Replace both placeholders.

```bash
git config --global user.name "<Your Name>"
git config --global user.email "<you@example.com>"
```

**Check:**

```bash
git config --global --get user.name
git config --global --get user.email
```

**You should see:** your name, then your address.

## 9. Check the machine with the doctor

The doctor examines the machine and reports. Apart from creating your
settings file the first time, it changes nothing.

**VM, as sandboxer:**

```bash
./sandbox doctor
```

It prints one line per check. Each starts with `ok`, `warn` or `FAIL`.
Under each `FAIL` is a line starting with `fix:`.

**You should see, as the last line:** `This host is ready.`

**If the last line is** `Not safe to run yet: fix the FAIL lines above.`,
every `FAIL` must be dealt with. Most fixes need administrator rights, which
`sandboxer` does not have. Open a second terminal, log in as admin, run the
fix there, come back and run `./sandbox doctor` again.

> **Warning.** Do not work around a `FAIL`. Each check is there because a
> protection depends on it.

### `FAIL` lines you may meet on a new VM

| The line says | What to do |
|---|---|
| `cgroup v2, but your user may not set limits for: ...` | The system has not handed resource limits to ordinary users. As admin, run the three commands below this table. Then log out of `sandboxer` and back in. |
| `your subordinate UID range does not reach 61003` (or `GID`) | The account has no spare user numbers, or too few. See [Troubleshooting](07-troubleshooting.md#the-subordinate-range-does-not-reach-61003). |
| `Podman uses the '...' network backend, not netavark` | See [Troubleshooting](07-troubleshooting.md#podman-does-not-use-netavark). |
| `Podman ... is too old` | The operating system is older than this guide covers. |
| `the session may use up to ... of memory and running sessions already hold ...` | The VM's memory is smaller than one session with the standard settings. Use the smaller settings below. |

The three commands for the first row, **VM, as admin:**

```bash
sudo mkdir -p /etc/systemd/system/user@.service.d
printf '[Service]\nDelegate=cpu cpuset io memory pids\n' | sudo tee /etc/systemd/system/user@.service.d/delegate.conf
sudo systemctl daemon-reload
```

On the project's Debian 13 test machine this was not needed.

### `warn` lines and what they mean

Warnings do not stop the sandbox. Decide about each one.

| The line says | What it means |
|---|---|
| `no SELinux on this host, and rootless Podman applies no AppArmor profile: barrier B05 is absent here` | Expected on Debian and Ubuntu. One optional extra layer of protection does not exist on these systems. Nothing to do. |
| `no disk store is set up` | The sandbox did not find the store from step 5. Check `df -h /var/lib/agent-sandbox-store`. If the store is there, the doctor prints a line starting `then: echo STORE=`; run that line as `sandboxer`, then run the doctor again. |
| `your account has no keyring` | Expected until step 10. |
| `gitleaks is not installed` or `gitleaks ... is too old` | Step 7 did not succeed. |
| `this account is in a sudo group` or `can run sudo without a password` | You are not logged in as `sandboxer`, or `sandboxer` was given administrator rights. |
| `crashes are piped to ...` | Likely on Ubuntu, whose crash reporter runs with administrator rights for every program crash, including crashes inside a container. See the note below. |
| `the store's file ... is sparse` | The 20 GB file does not yet hold its full space. The line prints a command for an admin that fixes it. |

**About `crashes are piped to ...`.** The doctor prints the command
`sudo sysctl kernel.core_pattern=core`, which an admin can run to switch the
reporter off. That setting lasts until the next restart. How to make it
permanent on Ubuntu 26.04 has not been established by this project; see
[Open questions](09-reference.md#open-questions). The sandbox also forbids
its containers from writing crash files, whatever this setting is.

### Smaller settings for a VM with 8 GB

Skip this if the VM has 12 GB or more.

With 8 GB, one session with the standard settings passes the doctor's
check but leaves the system very little, and a second session is refused.

These are the settings the project's own test used. They reduce a session
from 6.5 GB to 3.5 GB by giving the agent 2 GB of working memory instead of
4 GB, and half the temporary space.

**VM, as sandboxer:**

```bash
printf '%s\n' MEM=2g TMP_SIZE=512m HOME_SIZE=512m >> ~/.config/agent-sandbox/settings
./sandbox doctor
```

**You should see:** a line starting
`ok    memory: the session may use up to 3.5 GB`, followed by what running
sessions hold and the VM's total.

## 10. Optional: create a keyring

A **keyring** is a locked box for secrets, protected by a password you
choose. With one, you give the sandbox your model credential once. Without
one, the sandbox asks for the credential every time you start a session and
stores nothing on the VM. Both are sound choices. A Codex subscription
login is the exception: it needs the keyring.

> **Not tested.** The script below was written after the project's test on
> a real machine and has only been run in its automated tests.

**VM, as sandboxer:**

```bash
scripts/keyring-unlock.py
```

It asks `Choose a password for the new keyring:`. Type a password and press
Enter. Nothing shows while you type.

> **Warning.** It asks only once and there is no way to recover a forgotten
> password. Create the password in a password manager and paste it. You
> will need it after every restart of the VM.

**You should see:** `created a keyring and made it the default`, then
`the keyring is unlocked; ./sandbox login can store the credential now`.

Run `./sandbox doctor` again. It should now show
`ok    the keyring is unlocked`.

## 11. Optional: store the model credential

Skip this if you skipped step 10. The sandbox will ask for the credential
when you start a session.

The **model credential** lets the sandbox send requests to an AI model on
your account. Which one you need depends on the agent:

| Agent | Credential |
|---|---|
| Claude Code (the default) | A token from the command `claude setup-token`, or an Anthropic API key |
| Codex | Your ChatGPT login, or an OpenAI API key |
| OpenCode | An Anthropic API key |

[Credentials](03-credentials.md) explains each. This step shows the
default: Claude Code with a Claude subscription.

1. **Workstation.** On a computer where Claude Code is installed and signed
   in with the account you want the sandbox to use, run:

   ```bash
   claude setup-token
   ```

   It prints a token. According to the sandbox, the token is valid for one
   year and can make model requests and nothing else. Copy it. This guide
   does not cover installing Claude Code; see its maker's instructions.

2. **VM, as sandboxer:**

   ```bash
   ./sandbox login
   ```

   It asks `Paste that token:`. Paste the token and press Enter. Nothing
   shows as you paste.

> **Warning.** Paste the token only at that prompt. Never put it in a file,
> a message or a command line.

**You should see:** a message starting
`Stored in your OS keyring as agent-sandbox / claude / oauth.` It ends with
how to cancel the token later. Read it.

## Done

The VM is ready. Continue with [Everyday use](02-everyday-use.md) to start
your first session.
