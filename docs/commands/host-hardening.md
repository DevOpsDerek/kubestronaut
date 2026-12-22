# Host hardening: the node under Kubernetes

The CKS "System Hardening" domain is about the Linux machine under the kubelet: fewer packages, services, users and
open ports, tighter file permissions, and kernel settings. These are the commands for it. Get a shell on a lab node
with `./lab node kubestronaut-worker` (in the exam, `ssh` to the node and `sudo -i`). Walkthrough: `./lab walk cks 3`.
Labs: `cks-11`, `cks-15`.

Change one thing at a time, and check the node is still `Ready` afterwards (`kubectl get nodes`).

## What is running and listening

| Command | What it does |
|---|---|
| `ss -tulpn` | Listening TCP and UDP sockets, with the owning process. The first thing to run. |
| `ss -tlnpH 'sport = :8888'` | Only the socket on one port, without the header. |
| `lsof -i :8888` | The process that has a port open (if `lsof` is installed). |
| `ps -eo pid,user,comm,args --sort=-pcpu \| head` | The busiest processes, with their full command lines. |
| `systemctl status <PID>` | The systemd unit a process belongs to. Turns "something on port 8888" into a service name. |
| `ls -l /proc/<PID>/exe` | The program a process is running, even if the file was deleted. |

## Services

| Command | What it does |
|---|---|
| `systemctl list-units --type=service --state=running` | Services running now. |
| `systemctl list-unit-files --type=service --state=enabled` | Services that start at boot. |
| `systemctl disable --now <unit>` | Stops it and removes it from boot. `stop` alone comes back at the next reboot. |
| `systemctl mask <unit>` | Links the unit to `/dev/null`: nothing can start it, not even by hand or as a dependency. `unmask` undoes it. |
| `systemctl cat <unit>` | The unit file and its drop-ins: what it runs, and from where. |
| `systemctl daemon-reload` | Reloads unit files after you edit or delete one. |

## Packages

| Command | What it does |
|---|---|
| `apt list --installed` or `dpkg -l` | Installed packages (Debian and Ubuntu). `rpm -qa` on RHEL-like systems. |
| `dpkg -S /usr/sbin/mount.nfs` | Which package a file came from. |
| `apt-get purge --auto-remove <pkg>` | Removes a package, its configuration and dependencies nobody else needs. |
| `apt-mark hold kubelet kubeadm kubectl` | Stops `apt upgrade` from changing the Kubernetes packages. `apt-mark showhold` lists them. |

## Users, sudo and SSH

| Command | What it does |
|---|---|
| `awk -F: '$3 == 0' /etc/passwd` | Accounts with UID 0. Only `root` should be listed. |
| `awk -F: '$7 !~ /nologin$/ && $7 !~ /false$/' /etc/passwd` | Accounts that can log in with a shell. |
| `id jane`, `groups jane` | A user's groups. Membership of `sudo`, `wheel` or `docker` means root in practice. |
| `usermod -L jane` or `passwd -l jane` | Locks the password. `usermod -s /usr/sbin/nologin jane` also removes the shell. |
| `userdel -r jane` | Deletes the user and their home directory. |
| `gpasswd -d jane sudo` | Removes a user from a group. |
| `sudo -l -U jane` | What a user may run with sudo. Rules live in `/etc/sudoers` and `/etc/sudoers.d/`; edit with `visudo`. |
| `chage -l jane` | Password ageing and expiry. |

In `/etc/ssh/sshd_config` (or a file in `/etc/ssh/sshd_config.d/`):

```text
PermitRootLogin no
PasswordAuthentication no        # keys only
PermitEmptyPasswords no
```

Test with `sshd -t` (no output means valid), then `systemctl reload ssh` (the unit is `sshd` on RHEL-like systems).
Keep your current session open until a new login works.

## File permissions on Kubernetes files

The CIS benchmark (`kube-bench`) checks these. Read the mode and owner with `stat -c '%a %U:%G %n' <file>`:

| Files | Expected |
|---|---|
| `/etc/kubernetes/manifests/*.yaml` | `600 root:root` |
| `/etc/kubernetes/admin.conf`, `super-admin.conf`, `scheduler.conf`, `controller-manager.conf`, `kubelet.conf` | `600 root:root` |
| `/etc/kubernetes/pki/*.key` | `600 root:root` |
| `/var/lib/kubelet/config.yaml` | `600 root:root` (kubeadm leaves `644`: a common finding) |
| `/var/lib/etcd` | `700`, owned by the user etcd runs as |

| Command | What it does |
|---|---|
| `chmod 600 /var/lib/kubelet/config.yaml` | Owner can read and write; nobody else can read. |
| `chown root:root <file>` | Sets owner and group. |
| `find / -xdev -perm -4000 -type f 2>/dev/null` | Set-user-ID programs: each runs as its owner, usually root. Remove the bit with `chmod u-s`. |
| `find / -xdev -type f -perm -o+w 2>/dev/null` | Files anyone can write to. |

## Kernel modules and settings

| Command | What it does |
|---|---|
| `lsmod` | Loaded kernel modules. |
| `modprobe -r sctp` | Unloads a module now (fails if it is in use). |
| `echo 'blacklist sctp' > /etc/modprobe.d/blacklist-sctp.conf` | Stops it loading automatically at boot. Add `install sctp /bin/false` to stop `modprobe sctp` too. |
| `sysctl net.ipv4.ip_forward` | Reads one kernel setting. `sysctl -a` lists them all. |
| `sysctl -w kernel.kptr_restrict=2` | Changes it until the next reboot. |
| `echo 'kernel.kptr_restrict = 2' > /etc/sysctl.d/90-hardening.conf && sysctl --system` | Makes it permanent, and loads every file now. |

Do not turn off `net.ipv4.ip_forward` or `net.bridge.bridge-nf-call-iptables` on a node: Pod networking needs them.

## Host firewall

Cloud and exam nodes often have no host firewall, and security groups do the job. Where `ufw` is used:

| Command | What it does |
|---|---|
| `ufw status verbose` | Rules and the default policy. |
| `ufw allow 22/tcp` | Allow SSH **before** you turn on a deny-by-default policy. |
| `ufw allow from 10.0.0.0/16 to any port 10250 proto tcp` | Only the cluster network may reach the kubelet. |
| `ufw default deny incoming && ufw enable` | Deny everything else. |

For raw `iptables` and `nft`, see the [networking guide](networking.md).

## Verify a binary

```text
sha512sum /usr/bin/kubelet
curl -sSL https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubelet.sha512    # compare the two
echo "$(curl -sSL https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubelet.sha512)  /usr/bin/kubelet" | sha512sum --check
```

Two spaces between the checksum and the file name. A binary that runs in a container is reachable from the node at
`/proc/<PID>/root/<path>`. See also [systemd and logs](systemd-and-logs.md) for the kubelet's own files and
[security tools](security-tools.md) for AppArmor, seccomp and kube-bench.
