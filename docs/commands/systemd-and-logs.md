# systemctl and journalctl: services and logs on a node

The kubelet and the container runtime run as systemd services, not as Pods. When a node is NotReady, the
answer is usually in `systemctl status kubelet` and `journalctl -u kubelet`. Used in the CKA (troubleshooting)
and CKS (Falco, AppArmor, kubelet hardening). Lab exercises: `cka-06`, `cks-11`.

## systemctl

| Command | What it does |
|---|---|
| `systemctl status kubelet` | Whether it is running, since when, its main process and the last log lines. Start here. |
| `systemctl restart kubelet` | Restarts it. Needed after changing `/var/lib/kubelet/config.yaml` or its flags. |
| `systemctl start` / `stop kubelet` | Starts or stops it. |
| `systemctl enable --now kubelet` | Starts it now **and** at every boot. A service that is running but not enabled will be gone after a reboot. |
| `systemctl disable --now kubelet` | The opposite. |
| `systemctl is-active kubelet` / `is-enabled kubelet` | One-word answers, for scripts. |
| `systemctl daemon-reload` | Re-reads unit files. Required after editing a unit or drop-in file, before restarting. |
| `systemctl cat kubelet` | Shows the unit file **and** its drop-ins, with their paths. This is how you find where the kubelet's flags come from. |
| `systemctl list-units --type=service --state=failed` | Services that have failed. |
| `systemctl list-unit-files \| grep enabled` | Services that start at boot. Use it to find unnecessary services when hardening a node. |
| `systemctl edit kubelet` | Creates a drop-in override file for the unit (safer than editing the packaged file). |

## journalctl

| Command | What it does |
|---|---|
| `journalctl -u kubelet` | All logs from the kubelet unit. Opens in a pager: `G` jumps to the end. |
| `journalctl -u kubelet -n 50 --no-pager` | The last 50 lines, printed straight out. |
| `journalctl -u kubelet -f` | Follows new lines as they arrive. Restart the kubelet in another terminal and watch. |
| `journalctl -u kubelet --since "10 min ago"` | Only recent lines. Also `--since "2026-12-22 10:00" --until "10:30"`. |
| `journalctl -u kubelet -p err` | Only errors and worse. |
| `journalctl -u containerd` | The container runtime's logs. |
| `journalctl -k` | Kernel messages (the same as `dmesg`): OOM kills, AppArmor denials, network driver errors. |
| `journalctl -u falco` | Falco alerts, when Falco runs as a service. |
| `journalctl --disk-usage` / `--vacuum-size=500M` | How much space logs use / trim them. |

## The kubelet's configuration

| File | What it holds |
|---|---|
| `/var/lib/kubelet/config.yaml` | The main settings: `authentication`, `authorization`, `clusterDNS`, `cgroupDriver`, `staticPodPath`, `readOnlyPort`, `seccompDefault`, `rotateCertificates`. |
| `/usr/lib/systemd/system/kubelet.service.d/10-kubeadm.conf` | The kubeadm drop-in that starts the kubelet with its kubeconfig and config file (some systems use `/etc/systemd/system/...`). |
| `/var/lib/kubelet/kubeadm-flags.env` | Extra flags, such as the container runtime endpoint. |
| `/etc/default/kubelet` | Optional extra flags (`KUBELET_EXTRA_ARGS`). |
| `/etc/kubernetes/kubelet.conf` | The kubelet's kubeconfig: which API server, and its client certificate. |
| `/var/lib/kubelet/pki/` | The kubelet's certificates. |

## A broken node, step by step

```bash
kubectl get nodes                       # NotReady?
kubectl describe node NODE | sed -n '/Conditions/,/Addresses/p'
ssh NODE
systemctl status kubelet                # inactive? failed? restarting?
journalctl -u kubelet -n 50 --no-pager  # read the actual error
# typical causes: a typo in config.yaml, a wrong path in the kubeconfig or certificate,
# the service stopped or disabled, the container runtime down (systemctl status containerd)
vi /var/lib/kubelet/config.yaml
systemctl daemon-reload && systemctl restart kubelet
systemctl enable kubelet                # make sure it survives a reboot
```
