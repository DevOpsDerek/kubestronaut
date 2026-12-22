# 9. How the cluster's own components protect each other

Exam domain: Kubernetes Cluster Component Security (API server, etcd, controller manager, scheduler, kubelet, container
runtime, PKI).

Every component talks to the others over TLS and proves who it is with a certificate. This walkthrough only reads: it
looks at what each component listens on, which flags secure it, and what a stolen node credential can and cannot do.
It works on the local cluster; on AKS the control plane is run for you and hidden (see the end).

## What listens where

```bash
# on the node: ./lab node kubestronaut-control-plane
ss -ltnp | awk 'NR == 1 || /kube|etcd/' | sed -E 's/users:\(\("([^"]+)".*/\1/'
```

| Port | Component | Bound to | Why it matters |
| --- | --- | --- | --- |
| 6443 | kube-apiserver | every address | the only door clients should use |
| 2379 | etcd, for clients | localhost and the node IP | holds every object, Secrets included |
| 2380 | etcd, for its peers | the node IP | other etcd members only |
| 10250 | kubelet API | every address | runs `exec`, `logs` and port-forward on the node |
| 10257, 10259 | controller manager, scheduler | localhost only | nothing outside the node needs them |
| 2381, 10248 | etcd metrics, kubelet health | localhost only | plain HTTP, so kept local |

## The API server's flags

The control plane runs as static Pods, so their flags are visible through the API:

```bash
kubectl -n kube-system get pod -l component=kube-apiserver -o jsonpath='{.items[0].spec.containers[0].command}' |
  jq -r '.[]' | grep -E 'authorization-mode|admission|client-ca|tls-|etcd-|kubelet-client|service-account-(key|signing)'
```

- `--authorization-mode=Node,RBAC`: kubelets are checked by the Node authorizer, everyone else by RBAC. Never
  `AlwaysAllow`.
- `--client-ca-file`: client certificates signed by this CA are accepted as users. The certificate's CN is the user
  name and its O fields are the groups.
- `--tls-cert-file` and `--tls-private-key-file`: the certificate the API server shows to clients.
- `--etcd-*` and `--kubelet-client-*`: the API server itself logs in to etcd and to kubelets with client certificates.
- `--enable-admission-plugins=NodeRestriction`: limits what a kubelet may change (tried below).
- `--service-account-signing-key-file`: the key that signs ServiceAccount tokens; whoever has it can mint a token for
  any ServiceAccount.

What is **missing** matters too. There is no `--audit-log-path` (nothing records who did what), no
`--encryption-provider-config` (Secrets are stored in etcd unencrypted, walkthrough 6) and no `--profiling=false`.
Anonymous requests are allowed by default, and RBAC lets them reach only health and version endpoints. A CIS benchmark
scan (walkthrough 11) lists all of these.

## etcd trusts only its own CA

```bash
kubectl -n kube-system get pod -l component=etcd -o jsonpath='{.items[0].spec.containers[0].command}' |
  jq -r '.[]' | grep -E 'client-cert-auth|trusted-ca|cert-file|listen-client'
```

`--client-cert-auth=true` means no certificate, no access, and `--peer-client-cert-auth=true` does the same between
etcd members. Try it from the node: with no client certificate, with one signed by the cluster CA, and with the API
server's own etcd certificate:

```bash
# on the node: ./lab node kubestronaut-control-plane
cd /etc/kubernetes/pki
curl -sS --cacert etcd/ca.crt https://127.0.0.1:2379/version; echo
curl -sS --cacert etcd/ca.crt --cert apiserver-kubelet-client.crt --key apiserver-kubelet-client.key https://127.0.0.1:2379/version; echo
curl -sS --cacert etcd/ca.crt --cert apiserver-etcd-client.crt --key apiserver-etcd-client.key https://127.0.0.1:2379/version; echo
```

The first is refused (`certificate required`), the second too (`unknown ca`): etcd has its own CA, so even a valid
cluster certificate is no use against it. Only the third works. Anyone who can read `apiserver-etcd-client.key` or
the etcd data directory can read every Secret, so these files are root-only.

## Three CAs and their certificates

```bash
# on the node: ./lab node kubestronaut-control-plane
ls /etc/kubernetes/pki /etc/kubernetes/pki/etcd
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -subject -issuer -enddate -ext subjectAltName
kubeadm certs check-expiration 2>/dev/null | grep -A4 'CERTIFICATE AUTHORITY'
```

| CA | Signs |
| --- | --- |
| `ca` | the API server's serving certificate, users' and components' client certificates, kubelet certificates |
| `etcd/ca` | etcd's server and peer certificates, and the API server's etcd client certificate |
| `front-proxy-ca` | the certificate the API server uses towards extension API servers (such as metrics-server) |

The API server's certificate lists every name clients use for it (`kubernetes.default.svc`, the Service IP
`10.96.0.1`, the node). kubeadm's leaf certificates last a year and the CAs ten; `kubeadm certs renew` renews them.

## Controller manager and scheduler

```bash
for c in kube-controller-manager kube-scheduler; do
  echo "== $c"
  kubectl -n kube-system get pod -l component=$c -o jsonpath='{.items[0].spec.containers[0].command}' |
    jq -r '.[]' | grep -E 'bind-address|use-service-account-credentials|kubeconfig=|service-account-private-key'
done
kubectl -n kube-system get serviceaccounts | grep -E '^(deployment|replicaset|namespace)-controller'
kubectl get clusterrolebinding system:controller:deployment-controller -o jsonpath='{.roleRef.name}{"\n"}'
```

Both bind to 127.0.0.1. `--use-service-account-credentials=true` makes each controller use its own ServiceAccount with
its own narrow ClusterRole, instead of all of them sharing the controller manager's powerful identity: least privilege
inside the control plane.

## What a stolen kubelet credential can do

Every kubelet logs in as `system:node:<node name>`, in group `system:nodes`. An attacker who takes over a node gets
this identity. Use it yourself on a worker:

```bash
# on the node: ./lab node kubestronaut-worker
export KUBECONFIG=/etc/kubernetes/kubelet.conf
openssl x509 -in /var/lib/kubelet/pki/kubelet-client-current.pem -noout -subject
kubectl auth whoami
kubectl get secrets -n kube-system
kubectl get node kubestronaut-worker2
kubectl label node kubestronaut-worker2 owned-by=attacker
kubectl label node kubestronaut-worker node-restriction.kubernetes.io/pool=secure
```

Every one of those is refused. The **Node authorizer** limits a kubelet to what it needs to run its own Pods: its own
Node object, and only the Secrets, ConfigMaps and volumes of the Pods scheduled to it. It cannot even read
`kubestronaut-worker2`, let alone label it. The **NodeRestriction** admission plugin then checks what the authorizer
lets through: a kubelet may change only its own Node and the Pods bound to it, and may not set labels under
`node-restriction.kubernetes.io/`, even on its own Node. That is why those labels are safe for keeping sensitive Pods
on trusted nodes: a compromised node cannot relabel itself to attract them.

The kubelet's own API (port 10250) should refuse anonymous callers and ask the API server who may do what:

```bash
kubectl get --raw /api/v1/nodes/kubestronaut-worker/proxy/configz |
  jq '.kubeletconfig | {anonymous: .authentication.anonymous.enabled, webhook: .authentication.webhook.enabled,
      authorization: .authorization.mode, readOnlyPort, rotateCertificates}'
```

`readOnlyPort` is `null` here, meaning 0: the old unauthenticated port 10255 is off.

## The container runtime

```bash
# on the node: ./lab node kubestronaut-worker
ls -l /run/containerd/containerd.sock
```

The socket is root-only, and whoever can write to it can start any container on the node, privileged ones included,
with no Kubernetes check in the way. A Pod that mounts `containerd.sock` or `docker.sock` through a hostPath volume
owns the node; walkthrough 7 shows how to find such Pods.

## On AKS

Azure runs the API server, etcd, the controller manager and the scheduler, and you cannot see their flags or files.
Your levers are settings on the cluster instead: a private cluster or authorized IP ranges for the API server,
Microsoft Entra ID with Azure RBAC for users, local accounts disabled, and the cluster's diagnostic settings to collect
the API server's audit log. The kubelet and containerd still run on your nodes, so the last two sections still apply.

Check yourself:

1. Why does etcd use its own CA instead of the cluster CA?
2. What does `--use-service-account-credentials=true` change, and why is it safer?
3. A node is compromised. What stops the attacker from reading every Secret in the cluster with the kubelet's
   credentials?
4. Why should nobody be able to mount `/run/containerd/containerd.sock` into a Pod?

Nothing to clean up: this walkthrough only read.
