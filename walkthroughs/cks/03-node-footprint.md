# 3. What runs on a node, and are the binaries genuine?

Exam domain: System Hardening (minimise the host OS footprint), Cluster Setup (verify platform binaries).

**Local cluster:** `./lab node kubestronaut-worker` opens a shell on the node. **AKS:** run
`kubectl debug node/<name> -it --image=busybox:1.37`, then `chroot /host`, and the same commands work.

## What listens, and who owns it

Every open port is a way in. List them with the process that owns each one (`-t` TCP, `-l` listening, `-n` numbers,
`-p` process):

```bash
# on the node: ./lab node kubestronaut-worker
ss -tlnp | awk 'NR > 1 { print $4, $6 }' | sed 's/,pid=[0-9]*,fd=[0-9]*//g' | sort -u
```

| Port | Owner | Notes |
| --- | --- | --- |
| 10250 | kubelet | the kubelet API, on every interface: walkthrough 1 |
| 10248 | kubelet | health check, localhost only |
| 6443 | kube-apiserver | control plane nodes only |
| 2379, 2380 | etcd | control plane nodes only; clients and peers |
| 10257, 10259 | controller manager, scheduler | control plane nodes only, localhost |
| 4240, 4244, 9964 | Cilium | health, Hubble and Envoy metrics |

Now set the scene for a typical task: someone left a debug service running. (In the exam it would already be there.)

```bash
# on the node: ./lab node kubestronaut-worker
cat > /usr/local/bin/debug-agent <<'PERL'
#!/usr/bin/perl
use IO::Socket::INET;
my $s = IO::Socket::INET->new(LocalPort => 8888, Listen => 5, ReuseAddr => 1) or die "listen: $!";
while (my $c = $s->accept) { print $c "debug shell\n"; close $c }
PERL
chmod +x /usr/local/bin/debug-agent
cat > /etc/systemd/system/debug-agent.service <<'UNIT'
[Unit]
Description=Debug agent left over from testing
[Service]
ExecStart=/usr/local/bin/debug-agent
[Install]
WantedBy=multi-user.target
UNIT
systemctl daemon-reload
systemctl enable --now debug-agent
```

Your task: find what listens on port 8888, stop it, and make sure it does not start again after a reboot.

```bash
# on the node: ./lab node kubestronaut-worker
sleep 1
ss -tlnp | grep ':8888 '
PID=$(ss -tlnpH 'sport = :8888' | grep -o 'pid=[0-9]*' | head -n 1 | cut -d= -f2)
systemctl status "$PID" --no-pager | head -n 3     # systemctl status takes a PID and names its unit
systemctl cat debug-agent --no-pager
```

`stop` ends it now; `disable` removes it from boot. `disable --now` does both. Then remove what it ran:

```bash
# on the node: ./lab node kubestronaut-worker
systemctl disable --now debug-agent
systemctl is-enabled debug-agent; systemctl is-active debug-agent
ss -tlnp | grep ':8888 ' || echo "port 8888 is closed"
rm /etc/systemd/system/debug-agent.service /usr/local/bin/debug-agent
systemctl daemon-reload
```

If the task says to remove a *package*, find the package that owns a file with `dpkg -S`, then remove it:

```bash
# on the node: ./lab node kubestronaut-worker
dpkg -S /usr/sbin/mount.nfs
systemctl list-unit-files --type=service --state=enabled --no-pager --no-legend
```

```text
apt-get remove --purge nfs-common      # do not run this here; it is the exam pattern
```

## Other things to reduce

```bash
# on the node: ./lab node kubestronaut-worker
find / -xdev -perm -4000 -type f 2>/dev/null          # set-user-ID programs: each runs as its owner (root)
awk -F: '$7 !~ /(nologin|false)$/ { print $1, $3, $7 }' /etc/passwd   # accounts that can log in
lsmod | head -n 5                                      # loaded kernel modules
```

To stop a kernel module from loading, add it to a file in `/etc/modprobe.d/`. It has no effect in a kind node, which
shares the kernel of the Docker VM:

```text
# /etc/modprobe.d/blacklist.conf
blacklist sctp
install sctp /bin/false      # also stops "modprobe sctp" loading it by hand
```

## Verify the binaries

Kubernetes publishes a SHA-512 checksum for every binary at `https://dl.k8s.io/release/<version>/bin/linux/<arch>/`.
Check the kubelet on this node against it:

```bash
# on the node: ./lab node kubestronaut-worker
V=$(kubelet --version | awk '{ print $2 }')
ARCH=$(dpkg --print-architecture)
echo "$V $ARCH"
curl -sSL "https://dl.k8s.io/release/$V/bin/linux/$ARCH/kubelet.sha512" -o /tmp/kubelet.sha512
echo "$(cat /tmp/kubelet.sha512)  /usr/bin/kubelet" | sha512sum --check
```

Note the **two spaces** between the checksum and the file name: `sha512sum --check` expects that format. A changed
binary fails the check:

```bash
# on the node: ./lab node kubestronaut-worker
cp /usr/bin/kubelet /tmp/kubelet && echo >> /tmp/kubelet
echo "$(cat /tmp/kubelet.sha512)  /tmp/kubelet" | sha512sum --check || echo "this binary was modified"
rm /tmp/kubelet /tmp/kubelet.sha512
```

The control plane binaries run inside containers. You can still reach the file through the process:
`/proc/<PID>/root` is the container's file system, seen from the node.

```bash
# on the node: ./lab node kubestronaut-control-plane
P=$(pgrep -x kube-apiserver)
readlink "/proc/$P/exe"
V=$(curl -sk https://localhost:6443/version | grep -o '"gitVersion": "[^"]*"' | cut -d'"' -f4)
echo "$V"
sha512sum "/proc/$P/root/usr/local/bin/kube-apiserver" | awk '{ print $1 }'
curl -sSL "https://dl.k8s.io/release/$V/bin/linux/$(dpkg --print-architecture)/kube-apiserver.sha512"; echo
```

In the exam you may instead get binaries in a folder and checksums in a file: run `sha512sum` on each, compare, and
delete the ones that do not match. `sha256sum` works the same way for checksums given as SHA-256.

Check yourself:

1. `ss -tlnp` shows an unknown process on port 8888. Which two commands find the systemd unit that started it?
2. What is the difference between `systemctl stop`, `systemctl disable` and `systemctl disable --now`?
3. Why does the checksum line need two spaces before the file name?
4. How do you checksum the `kube-apiserver` binary when it runs in a container?

Then practise: `./lab begin cks-21` (verify binaries against the published checksums), `./lab begin cks-15` (find a
process) and `./lab begin cks-11` (kubelet hardening); cks-21 and cks-11 are local only.

Clean up: nothing to do; you removed the debug agent above.
