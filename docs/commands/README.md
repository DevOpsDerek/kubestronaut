# Command guides

What each command does, when to use it, and the traps, for the tools you type in the hands-on exams. The exam
cheat sheets in [../cheatsheets/](../cheatsheets/README.md) are the revision pages per exam; these guides are
the reference per tool.

| Guide | Covers | Most useful for |
|---|---|---|
| [kubectl](kubectl.md) | Contexts, reading and shaping output, imperative creation, YAML generation, editing, rollouts, debugging, nodes, RBAC checks | All hands-on exams |
| [Linux basics](linux-basics.md) | Files, searching, `sed`/`awk`, permissions, processes, disks, `sudo`/`ssh`, shell tricks, `jq`/`yq`, `base64` | All |
| [Networking](networking.md) | `ip`, `ss`, `nc`, `dig`/`nslookup`, `curl`, `tcpdump`, `iptables`, `conntrack`, `nsenter`, a troubleshooting order | CKA, CKNE |
| [crictl](crictl.md) | Containers, Pods and images on a node, logs when the API server is down, `ctr` | CKA, CKS |
| [systemctl and journalctl](systemd-and-logs.md) | Services, logs, the kubelet's files, fixing a NotReady node | CKA, CKS |
| [kubeadm](kubeadm.md) | Join tokens, certificates, upgrading control plane and worker nodes | CKA |
| [etcdctl and etcdutl](etcdctl.md) | Snapshot, restore, health, reading raw keys | CKA, CKS |
| [Ingress and the Gateway API](ingress-and-gateway-api.md) | `kubectl create ingress`, path matching, GatewayClass, Gateway, HTTPRoute matches and filters, ReferenceGrant, why a route does nothing, cert-manager | CKA, CKAD, CKNE |
| [openssl](openssl.md) | Reading certificates, keys and CSRs, self-signed certificates, testing TLS | CKA, CKS, CKNE |
| [Helm](helm.md) | Repositories, install, upgrade, values, history, rollback | CKA, CKAD |
| [Kustomize](kustomize.md) | Bases and overlays, names, labels, images, generators, patches, and the traps | CKA, CKAD |
| [The API without kubectl](api-access.md) | `-v=6`, `--raw`, `kubectl proxy`, curl with tokens and certificates, API paths, impersonation, deprecated APIs | CKA, CKS |
| [Docker and Podman](containers.md) | Building, running, tagging, saving images; a safe Dockerfile | CKAD, CKS |
| [Security tools](security-tools.md) | Trivy, bom, kube-bench, Falco, AppArmor, seccomp, Linux capabilities, gVisor and RuntimeClass, cosign, kubesec, KubeLinter, hadolint, Kyverno, Gatekeeper | CKS, KCSA |
| [Host hardening](host-hardening.md) | Ports, services, packages, users, SSH, file permissions, kernel modules, sysctl, firewall, binary checksums | CKS |
| [cilium, hubble and istioctl](cilium-hubble-istio.md) | Cilium status and datapath, Hubble flows, BGP and LoadBalancer addresses, Istio proxies and policies | CKNE |
| [vim and tmux](vim-and-tmux.md) | Setting vim up for YAML, the keys you need, splitting the terminal | All |

Every command can be tried on the lab cluster (`./lab up local`). For node-level tools, get a shell on a node
with `./lab node kubestronaut-control-plane` (or `kubestronaut-worker`), the lab's equivalent of `ssh` in the exam.
On AKS, `kubectl debug node/<name> -it --image=busybox:1.37` and then `chroot /host` does the same.
