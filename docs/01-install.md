# Install: from a new VM to a ready sandbox

This page takes you from a newly created virtual machine (VM) to a machine
that is ready to run an AI coding agent safely. Every command is written out.
Copy one block at a time, in order, and check the result before moving on.

Allow about 45 minutes the first time. Most of it is waiting for downloads.

> **What has been tested.** The steps for **Debian 13** were run by the
> project on a real machine in October 2026. The steps for **Ubuntu 26.04
> LTS** use Ubuntu's own packages for the same pieces but have **not been
> run** by the project. On either system, the `./sandbox doctor` command in
> [step 12](#12-run-the-doctor) checks everything the sandbox depends on and
> tells you what to fix. See [Known limitations](09-reference.md#known-limitations).

## How to read this page

You will type commands in **three places**. Every block says which one.

| Label | Where it is | Who you are there |
|---|---|---|
| **Workstation** | Your own laptop or desktop | Yourself |
| **VM, admin** | The new VM, logged in as the user it came with (often `debian`, `ubuntu` or `root`) | An administrator, who can use `sudo` |
| **VM, sandboxer** | The new VM, logged in as `sandboxer`, an account you create in step 4 | An ordinary user who **cannot** use `sudo` |

A few words used on this page:

- **Terminal**: the window where you type commands.
- **SSH**: the standard way to open a terminal on another machine.
- **`sudo`**: put in front of a command to run it with administrator rights.
- **Container**: a walled-off group of programs. **Podman** is the software
  that runs containers.
- **Placeholder**: text in angle brackets, such as `<vm-address>`. Replace
  it, brackets included, with your own value.

When a step has separate blocks for Debian and Ubuntu, run **only the block
for your system**.

## Contents

1. [What you need](#1-what-you-need)
2. [Create the VM and log in](#2-create-the-vm-and-log-in)
3. [Install the packages](#3-install-the-packages)
4. [Create the sandbox account](#4-create-the-sandbox-account)
5. [Let that account set resource limits](#5-let-that-account-set-resource-limits)
6. [Create the disk store](#6-create-the-disk-store)
7. [Install gitleaks](#7-install-gitleaks)
8. [Ubuntu only: switch off the crash reporter](#8-ubuntu-only-switch-off-the-crash-reporter)
9. [Restart, then log in as sandboxer](#9-restart-then-log-in-as-sandboxer)
10. [Check the account](#10-check-the-account)
11. [Download agent-sandbox](#11-download-agent-sandbox)
12. [Run the doctor](#12-run-the-doctor)
13. [Create a keyring](#13-create-a-keyring)
14. [Store the model credential](#14-store-the-model-credential)

---

## 1. What you need

**A new VM** that you can delete afterwards, running one of:

| System | Version | Status |
|---|---|---|
| Debian | **13 "trixie"** | Tested by the project. |
| Ubuntu | **26.04 LTS** | Not tested by the project. |

Older releases are too old: the sandbox needs Podman 4.4 or newer, and
Debian 12 and Ubuntu 22.04 ship older versions.

**VM size:** 4 CPU cores, 8 GB of memory, 50 GB of disk.

- 20 GB of the disk becomes the place where the agent's work is kept.
- With the default settings one session can use about 6.6 GB of memory, so
  8 GB fits one session at a time. Choose 16 GB to run two at once.

Any VM provider works: a cloud provider, or VM software on your own
computer. When you create the VM, give it **your SSH public key** so you can
log in with a key instead of a password. Most providers ask for one.

**On your workstation:**

- An SSH client. The `ssh` command is built in on Linux, macOS and Windows 10
  or newer.
- An SSH key. If you have none, create one with `ssh-keygen -t ed25519` and
  press Enter at every question. The public half is the file
  `~/.ssh/id_ed25519.pub`. That is the part you give to the VM provider.
  Never share the other file, `id_ed25519`.
- A web browser.

**Accounts:**

- A **dedicated** Claude Pro or Max account, or a dedicated ChatGPT account
  that includes Codex. Use it only for the sandbox, not for everyday work.
  Switch **extra usage (overage billing) off** on it. Then the most an agent
  can spend is the plan you already paid for. An API key from a dedicated
  workspace with a spending limit also works; see
  [Credentials](03-credentials.md).
- A repository on GitHub or GitLab for the agent to work on.

## 2. Create the VM and log in

Create the VM with your provider, using the system and size above and your
SSH key. Write down its **IP address**.

**Workstation:**

```bash
ssh <admin-user>@<vm-address>
```

`<admin-user>` is the user the VM image came with. It is usually `debian` on
Debian and `ubuntu` on Ubuntu, and sometimes `root`. Your provider's page for
the VM says which. `<vm-address>` is the IP address.

The first time, `ssh` asks whether you want to continue connecting. Type
`yes` and press Enter.

**Success looks like:** the prompt changes to show the VM's name instead of
your own computer's.

> **Warning.** Never connect with `ssh -A` (agent forwarding) to this VM. It
> would put your workstation's SSH key within reach of the VM.

If your image only gave you `root`, steps 3 to 8 work the same. You may leave
out `sudo` or keep it.

## 3. Install the packages

This brings the system up to date and installs what the sandbox needs.

**VM, admin — Debian 13:**

```bash
sudo apt update
sudo apt full-upgrade -y
sudo apt install -y podman netavark aardvark-dns uidmap slirp4netns passt catatonit \
  dbus-user-session git jq openssl curl ca-certificates tmux \
  libsecret-tools gnome-keyring python3-gi
```

**VM, admin — Ubuntu 26.04 LTS** (not tested by the project):

```bash
sudo add-apt-repository -y universe
sudo apt update
sudo apt full-upgrade -y
sudo apt install -y podman netavark aardvark-dns uidmap slirp4netns passt catatonit \
  dbus-user-session git jq openssl curl ca-certificates tmux \
  libsecret-tools gnome-keyring python3-gi
```

The first Ubuntu line turns on `universe`, the part of Ubuntu's software
catalogue where Podman lives. If it is already on, the line changes nothing.

If a full-screen notice about outdated libraries or a pending kernel upgrade
appears, press Enter to accept it. Step 9 restarts the VM anyway.

**Success looks like:** the last command ends without a line starting with
`E:`. A line starting with `E:` is an error; read it before going on.

What each package is for:

| Package | Why it is needed |
|---|---|
| `podman` | Runs the containers as an ordinary user, with no background service running as administrator. |
| `netavark`, `aardvark-dns` | Podman's networking. The sandbox needs it to build a network with no way out. |
| `uidmap`, `slirp4netns`, `passt`, `catatonit` | Let Podman run as an ordinary user and give its containers networking. |
| `dbus-user-session` | Gives an SSH login the session services that Podman's limits and the keyring need. |
| `git`, `jq`, `openssl`, `curl`, `ca-certificates` | Used by the launcher and by the download in step 7. |
| `tmux` | Keeps the agent running if your SSH connection drops. |
| `libsecret-tools`, `gnome-keyring`, `python3-gi` | The keyring that holds the model credential between sessions (step 13). |

## 4. Create the sandbox account

If a software bug ever let an agent out of its container, it would land in
the account that started the container. So the sandbox runs from an account
that **cannot become administrator**: no `sudo`, no password. The `./sandbox`
program refuses to run as `root`, and there is no way to override that.

**VM, admin — Debian 13 and Ubuntu 26.04:**

```bash
sudo adduser --disabled-password --gecos "" sandboxer
```

This creates a user named `sandboxer` with no password.

```bash
sudo loginctl enable-linger sandboxer
```

This lets the account's containers keep running when you are not logged in.

```bash
sudo install -d -m 700 -o sandboxer -g sandboxer /home/sandboxer/.ssh
sudo install -m 600 -o sandboxer -g sandboxer ~/.ssh/authorized_keys /home/sandboxer/.ssh/authorized_keys
```

These two lines let you log in as `sandboxer` with the same SSH key you just
used. If the second line says `No such file or directory`, you are logged in
as `root` and the key is elsewhere. Use `/root/.ssh/authorized_keys` in place
of `~/.ssh/authorized_keys`.

**Check** that the account received a range of spare user numbers, which
Podman needs:

```bash
grep sandboxer /etc/subuid /etc/subgid
```

**Success looks like:** exactly **one line from each file**, each starting
with the file name and `sandboxer` followed by two numbers. Go on to step 5.

**Only if nothing is printed**, add a range. First look at the ranges already
taken. Each line reads `user:start:count`.

```bash
cat /etc/subuid /etc/subgid
```

If no existing line covers the numbers 300000 to 365535, run:

```bash
sudo usermod --add-subuids 300000-365535 --add-subgids 300000-365535 sandboxer
```

> **Warning.** Do not add a range when one is already there. Two overlapping
> lines for the same account make every Podman command fail. The fix is in
> [Troubleshooting](07-troubleshooting.md#podman-fails-with-newuidmap-write-to-uid_map-failed).

## 5. Let that account set resource limits

Each session has limits on memory, CPU and the number of programs it may
run. The system has to allow ordinary users to set those limits. Recent
systems allow most of them already; this makes sure all are allowed. It is
harmless if they already are.

**VM, admin — Debian 13 and Ubuntu 26.04:**

```bash
sudo mkdir -p /etc/systemd/system/user@.service.d
printf '[Service]\nDelegate=cpu cpuset io memory pids\n' | sudo tee /etc/systemd/system/user@.service.d/delegate.conf
sudo systemctl daemon-reload
```

**Success looks like:** the second command prints the two lines it wrote,
`[Service]` and `Delegate=cpu cpuset io memory pids`, and nothing else.

## 6. Create the disk store

Sessions keep their work on a **disk store**: a fixed-size storage area made
only for this. If an agent fills it, the agent gets "no space left on
device" and the VM's own disk is not affected. The commands below make a
20 GB store. That is the most all sessions together can put on disk.

**VM, admin — Debian 13 and Ubuntu 26.04.** Run these one at a time:

```bash
sudo fallocate -l 20G /var/lib/agent-sandbox-store.img
sudo mkfs.ext4 -q -m 0 /var/lib/agent-sandbox-store.img
sudo mkdir -p /var/lib/agent-sandbox-store
echo '/var/lib/agent-sandbox-store.img /var/lib/agent-sandbox-store ext4 loop,nosuid,nodev,nofail 0 0' | sudo tee -a /etc/fstab
sudo systemctl daemon-reload
sudo mount /var/lib/agent-sandbox-store
sudo chown sandboxer: /var/lib/agent-sandbox-store
```

In order, they: create a 20 GB file, put a filesystem in it, create the
folder where it will appear, tell the system to open it at every start (the
`/etc/fstab` line), open it now, and hand it to `sandboxer`.

> **Warning.** Run the line containing `/etc/fstab` **once only**. Running
> it twice adds the line twice. If that happens, open the file with
> `sudo nano /etc/fstab`, delete one of the two identical lines, and save.
> Do not change any other line in that file.

**Check:**

```bash
df -h /var/lib/agent-sandbox-store
```

**Success looks like:** one line under the header, with a `Size` of about
`20G` and a `Filesystem` that starts with `/dev/loop`.

**Something is wrong if:** the `Filesystem` is the VM's main disk (for
example `/dev/sda1` or `/dev/vda1`). Then the `mount` line did not work. Read
the error it printed.

The sandbox finds a store at this exact path by itself. There is nothing to
configure.

## 7. Install gitleaks

When you bring the agent's work out, the sandbox scans it for secrets such
as passwords and keys, using a tool called **gitleaks**. Without it you can
still bring work out, but the `push` and `pr` commands refuse to send it on.

Version **8.18 or newer** is needed. Debian 13's own package is older
(8.16), so this step takes the program from the gitleaks project and checks
that the download is genuine. Use the same steps on Ubuntu 26.04: this guide
has not confirmed which version Ubuntu 26.04 packages.

**VM, admin — Debian 13 and Ubuntu 26.04.** Download it and check it:

```bash
cd "$(mktemp -d)"
case "$(uname -m)" in
  x86_64)  arch=x64 ;;
  aarch64) arch=arm64 ;;
  *) echo "unknown processor: $(uname -m)" ;;
esac
v=8.30.1
curl -fsSLO "https://github.com/gitleaks/gitleaks/releases/download/v$v/gitleaks_${v}_linux_${arch}.tar.gz"
curl -fsSLO "https://github.com/gitleaks/gitleaks/releases/download/v$v/gitleaks_${v}_checksums.txt"
grep "linux_${arch}.tar.gz" "gitleaks_${v}_checksums.txt" | sha256sum -c
```

The block moves to a new temporary folder, works out your processor type,
downloads version 8.30.1 with its list of checksums, and compares the two.

**Success looks like:** the last line prints the file name followed by
`OK`.

> **Warning.** If it prints `FAILED`, or `unknown processor`, **stop**. Do
> not run the next block. A `FAILED` download is not what the project
> published; try again later.

Then install it, in the same terminal:

```bash
tar -xzf "gitleaks_${v}_linux_${arch}.tar.gz" gitleaks
sudo install -m 755 gitleaks /usr/local/bin/gitleaks
cd ~
gitleaks version
```

**Success looks like:** the last line prints `8.30.1`.

## 8. Ubuntu only: switch off the crash reporter

**Skip this step on Debian.**

Ubuntu normally sends every program crash to a crash reporter called
`apport`. The system starts it with administrator rights for every crash,
including crashes inside a container. The doctor in step 12 warns about
that.

> **Not tested.** This step was written for Ubuntu 24.04 and has not been
> run by the project on any Ubuntu release.

**VM, admin — Ubuntu 26.04 only.** First look at the current setting:

```bash
cat /proc/sys/kernel/core_pattern
```

If the output starts with `|/usr/share/apport/`, switch it off:

```bash
sudo systemctl disable --now apport.service
echo 'kernel.core_pattern=core' | sudo tee /etc/sysctl.d/60-agent-sandbox-core.conf
sudo sysctl --system >/dev/null
cat /proc/sys/kernel/core_pattern
```

**Success looks like:** the last line prints `core`.

If the first output started with something else, leave it alone. The doctor
will tell you in step 12 whether anything needs doing.

## 9. Restart, then log in as sandboxer

Step 3 may have installed a new system kernel, and a restart also proves
that the disk store comes back by itself.

**VM, admin — Debian 13 and Ubuntu 26.04:**

```bash
sudo reboot
```

Your SSH connection closes. Wait about a minute.

**Workstation.** From now on you log in **as `sandboxer`**. To save typing,
add these lines to the file `~/.ssh/config` on your workstation. Create the
file if it does not exist. On Windows it is `C:\Users\<you>\.ssh\config`.

```
Host sandbox
    HostName <vm-address>
    User sandboxer
    ForwardAgent no
```

Then connect:

```bash
ssh sandbox
```

**Success looks like:** a prompt that starts with `sandboxer@`.

> **Warning.** Always log in this way: over SSH, directly as `sandboxer`. Do
> **not** log in as the admin and then switch with `su sandboxer` or
> `sudo -u sandboxer`. That gives no proper login session, and Podman's
> limits and the keyring then do not work.

## 10. Check the account

**VM, sandboxer — Debian 13 and Ubuntu 26.04.** Run each line and compare:

```bash
whoami
```

Must print `sandboxer`.

```bash
id
```

The list of groups must **not** contain `sudo`, `wheel` or `admin`.

```bash
sudo -n true
```

Must **fail** with a message that a password is required or that the user
may not run `sudo`. A failure is the correct result here.

```bash
echo "$XDG_RUNTIME_DIR"
```

Must print `/run/user/` followed by a number. If it prints an empty line,
you did not log in over SSH as `sandboxer`. Log out and repeat step 9.

```bash
df -h /var/lib/agent-sandbox-store
```

Must show about `20G` again, now after the restart.

```bash
podman info --format '{{.Host.Security.Rootless}} {{.Version.Version}} {{.Host.NetworkBackend}}'
```

Must print three things: `true`, a version number of 4.4 or higher, and
`netavark`.

- If the last word is `cni` instead of `netavark`, see
  [Troubleshooting](07-troubleshooting.md#podman-uses-the-cni-network-backend).
- If `podman info` prints an error, read its first line and look it up in
  [Troubleshooting](07-troubleshooting.md).

## 11. Download agent-sandbox

**VM, sandboxer — Debian 13 and Ubuntu 26.04:**

```bash
git clone https://github.com/Grumbly4308/agent-sandbox-bundle.git ~/agent-sandbox
cd ~/agent-sandbox
```

This copies the project into a folder named `agent-sandbox` in your home
folder and moves into it.

**Every `./sandbox` and `scripts/...` command from here on is run inside
`~/agent-sandbox`.** Whenever you log in again, run `cd ~/agent-sandbox`
first.

Next, tell git who you are. The agent's saved changes ("commits") carry this
name and address, and saving fails without them. Replace both placeholders.
Use the name and email address you use on GitHub or GitLab.

```bash
git config --global user.name  "<Your Name>"
git config --global user.email "<you@example.com>"
```

**Check:**

```bash
git config --global --get user.name
git config --global --get user.email
```

**Success looks like:** your name and your email address, one per line.

## 12. Run the doctor

The doctor checks everything the sandbox depends on. It changes nothing.

**VM, sandboxer — Debian 13 and Ubuntu 26.04:**

```bash
./sandbox doctor
```

It prints one line per check, marked `ok`, `warn` or `FAIL`. Under every
`FAIL` is a line starting with `fix:` that says what to do.

**Success looks like:** the last line is `This host is ready.`

**Not ready yet:** the last line is
`Not safe to run yet: fix the FAIL lines above.` Every `FAIL` must be fixed
before the sandbox will run. Some fixes need the admin account: open a
second terminal, log in as the admin, run the fix there, then run
`./sandbox doctor` again as `sandboxer`.

> **Warning.** Read a `fix:` line before you run it, and never work around a
> `FAIL` in another way. Each check exists because a protection depends on
> it.

Some `warn` lines are expected at this point:

| `warn` line contains | What to do |
|---|---|
| `no SELinux on this host, and rootless Podman applies no AppArmor profile` | Nothing. This is normal on Debian and Ubuntu. |
| `your account has no keyring` or a keyring that is locked | Step 13 deals with it. |
| `crashes are piped to ...` | On Ubuntu, step 8 was skipped; do it now. On Debian, read the line: it names the command an admin can run. |
| `gitleaks is not installed` or `gitleaks ... is too old` | Step 7 was skipped or did not work. |
| `no disk store is set up` | Step 6 did not work. Run `df -h /var/lib/agent-sandbox-store` to see what is there. |

The `FAIL` lines you are most likely to see on a new VM:

| `FAIL` line contains | Fix |
|---|---|
| `your user may not set limits for` | Step 5 was skipped. Do it as admin, then log out of `sandboxer` and back in. |
| `range does not reach 61003` | The account has no spare user numbers, or too few. See [Troubleshooting](07-troubleshooting.md#doctor-says-the-subordinate-range-does-not-reach-61003). |
| `Podman ... is too old` | The system is too old. See step 1. |
| `network backend, not netavark` | See [Troubleshooting](07-troubleshooting.md#podman-uses-the-cni-network-backend). |
| `images/PINS still has UNPINNED base images` | Run `scripts/pin-images.sh` once. See [Maintenance](06-maintenance.md#about-pinned-images). |

## 13. Create a keyring

A **keyring** is a locked box, protected by a password, where the system
keeps secrets for your account. The sandbox keeps the model credential there
between sessions, so you paste it once and not at every start.

An account that is only reached over SSH has no keyring yet. This script
creates one.

**VM, sandboxer — Debian 13 and Ubuntu 26.04:**

```bash
scripts/keyring-unlock.py
```

It asks `Choose a password for the new keyring:`. Type a new password and
press Enter. Nothing appears as you type; that is normal.

> **Warning.** It asks **only once**, with no second prompt to catch a typing
> mistake. The safest way is to create the password in a password manager and
> paste it. **Keep this password.** After every restart of the VM the keyring
> is locked again and the sandbox asks you for it.

**Success looks like:** it prints `created a keyring and made it the default`
and `the keyring is unlocked; ./sandbox login can store the credential now`.

**Check:**

```bash
./sandbox doctor
```

It should now include a line saying `ok    the keyring is unlocked`.

**You may skip the keyring.** Then the sandbox asks for the model credential
at every start and nothing is stored on the VM. That is a sound choice too.
One exception: a Codex subscription login needs the keyring.
[Credentials](03-credentials.md#where-the-model-credential-is-kept) compares
the two.

## 14. Store the model credential

The **model credential** is what lets the sandbox send requests to the AI
model on your dedicated account. You create it on your **workstation**,
because that needs a web browser, and then paste it into the VM.

This step covers **Claude Code with a Claude subscription**, the default.
For Codex, or for an API key, follow
[Credentials](03-credentials.md#storing-a-model-credential) instead and then
come back.

**Workstation.** You need Claude Code installed here to create the token.
If it is not installed, follow Anthropic's own installation instructions for
Claude Code. Then run:

```bash
claude setup-token
```

A browser opens. **Sign in as the dedicated sandbox account**, not your
everyday one, and approve. The terminal then prints a token: a long line of
letters and digits. It is valid for one year and can only make model
requests. Copy it.

> **Warning.** Treat the token like a password. Do not paste it into a chat,
> an email, a document or a file. Paste it only at the prompt below.

**VM, sandboxer — Debian 13 and Ubuntu 26.04:**

```bash
./sandbox login
```

It asks `Paste that token:`. Paste the token and press Enter. Nothing
appears as you paste; that is on purpose. In most terminals you paste with a
right-click, Ctrl+Shift+V, or Cmd+V on a Mac.

**Success looks like:** a message that begins
`Stored in your OS keyring as agent-sandbox / claude / oauth.` It then lists
three things to do: use a dedicated account, switch overage billing off, and
how to revoke the token. Read them.

## You are ready

The VM is set up. You do steps 1 to 14 once.

Next: [Everyday use](02-everyday-use.md) starts your first session.
