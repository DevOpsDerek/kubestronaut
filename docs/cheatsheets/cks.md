# CKS cheat sheet

Hands-on; you need to have passed CKA. Domains: microservice vulnerabilities 20%, supply chain 20%, monitoring and
runtime 20%, cluster setup 15%, cluster hardening 15%, system hardening 10%. Practise: `./lab list cks`, walkthroughs
`./lab walk cks`; node commands are in the [host hardening guide](../commands/host-hardening.md).

## Editing the API server safely

```bash
cp /etc/kubernetes/manifests/kube-apiserver.yaml /root/        # never back up inside manifests/
vi /etc/kubernetes/manifests/kube-apiserver.yaml
watch crictl ps                                                # wait for it to restart
crictl ps -a | grep apiserver; crictl logs <id>                # if it does not
journalctl -u kubelet | tail                                   # if there is no container at all
```

A new file needs three things: the **flag**, a **volumeMount** and a **hostPath volume**. Forgetting one of the
last two is the usual mistake.

| Flag | Use |
|---|---|
| `--audit-policy-file`, `--audit-log-path`, `--audit-log-maxage`, `--audit-log-maxbackup`, `--audit-log-maxsize` | Audit logs |
| `--encryption-provider-config` | Encrypt Secrets in etcd |
| `--enable-admission-plugins=NodeRestriction,ImagePolicyWebhook` | Admission plugins |
| `--admission-control-config-file` | Configuration for those plugins |
| `--authorization-mode=Node,RBAC` | Never `AlwaysAllow` |
| `--anonymous-auth=false` | No anonymous requests (check the health probes first) |
| `--tls-min-version`, `--tls-cipher-suites` | TLS strength |

## Audit policy

The first matching rule wins.

```yaml
apiVersion: audit.k8s.io/v1
kind: Policy
omitStages: [RequestReceived]
rules:
  - level: Metadata
    resources: [{ group: "", resources: [secrets, configmaps] }]
  - level: RequestResponse
    verbs: [create, delete]
    resources: [{ group: "", resources: [pods] }]
  - level: None
```

## Secrets at rest

```yaml
apiVersion: apiserver.config.k8s.io/v1
kind: EncryptionConfiguration
resources:
  - resources: [secrets]
    providers:
      - secretbox: { keys: [{ name: key1, secret: <output of: head -c 32 /dev/urandom | base64> }] }
      - identity: {}      # last: can still read unencrypted ones
```

```bash
kubectl get secrets -A -o json | kubectl replace -f -          # encrypt the existing ones
etcdctl <certificate flags> get /registry/secrets/<ns>/<name> | hexdump -C | head   # should show k8s:enc:
```

## Pod hardening

```bash
kubectl label ns x pod-security.kubernetes.io/enforce=restricted
kubectl label --dry-run=server --overwrite ns --all pod-security.kubernetes.io/enforce=baseline   # what would break?
```

```yaml
spec:
  automountServiceAccountToken: false
  runtimeClassName: gvisor                 # sandbox, if a RuntimeClass exists
  securityContext:
    runAsNonRoot: true
    runAsUser: 1000
    seccompProfile: { type: RuntimeDefault }   # or Localhost, with localhostProfile
  containers:
    - name: app
      image: registry.k8s.io/pause:3.10
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities: { drop: [ALL] }
        appArmorProfile: { type: Localhost, localhostProfile: my-profile }
```

- Custom seccomp profiles go in `/var/lib/kubelet/seccomp/`; `localhostProfile` is relative to that.
- AppArmor: `apparmor_parser -q <file>` loads a profile, and `aa-status` lists them. It must be loaded on the node
  where the Pod runs.

## Network and metadata

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: no-metadata }
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
    - to: [{ ipBlock: { cidr: 0.0.0.0/0, except: [169.254.169.254/32] } }]
```

See the [CKNE sheet](ckne.md) for default-deny, Cilium policies and WireGuard encryption.

```bash
openssl req -x509 -newkey rsa:2048 -nodes -days 365 -subj "/CN=app.example.com" -keyout tls.key -out tls.crt
kubectl create secret tls app-tls --cert=tls.crt --key=tls.key
```

## RBAC and ServiceAccounts

```bash
kubectl auth can-i --list --as=system:serviceaccount:ns:sa
kubectl get clusterrolebindings -o wide | grep cluster-admin
kubectl create token sa --duration=10m
```

Look for wildcards, `create pods`, `pods/exec`, reading Secrets, `escalate`, `bind` and `impersonate`.

## Supply chain

```bash
trivy image --severity HIGH,CRITICAL nginx:1.29
trivy image --format cyclonedx -o sbom.json nginx:1.29
trivy image --format spdx-json -o sbom.spdx.json nginx:1.29   # SPDX instead; no vulnerability database needed
grep -l 'libcrypto3@3.3.1-r3' *.json                          # which SBOM lists a package version (its purl)
bom generate -i nginx:1.29-alpine -o sbom.spdx.json            # bom writes SPDX only
bom document query sbom.spdx.json 'name:^libcrypto3$' --fields name,version
trivy sbom sbom.json
kube-linter lint app.yaml
kubesec scan app.yaml
sha512sum kubelet                                    # compare with the published checksum
echo "$(curl -sSL https://dl.k8s.io/release/v1.37.0/bin/linux/amd64/kubelet.sha512)  kubelet" | sha512sum --check   # two spaces
cosign verify --key cosign.pub registry.example.com/app@sha256:...
```

Dockerfile: a small or distroless pinned base, multi-stage build, a non-root `USER`, no secrets in any layer,
nothing you do not need.

## Host and CIS benchmark

```bash
kube-bench run --targets=master                      # prints each failure with its fix; also node, etcd
kube-bench run --targets master,etcd --check 1.2.6,2.2   # only these checks, after a fix
ss -tulpn                                            # what is listening?
systemctl disable --now <service>
stat -c '%a %U:%G' /etc/kubernetes/manifests/*.yaml  # 600 root:root
```

Kubelet, in `/var/lib/kubelet/config.yaml`: `authentication.anonymous.enabled: false`,
`authorization.mode: Webhook`, `readOnlyPort: 0`. Then restart it.

Control plane, in `/etc/kubernetes/manifests/`: `--authorization-mode=Node,RBAC` (never `AlwaysAllow`),
`--profiling=false` on the API server, controller manager and scheduler, `--client-cert-auth=true` on etcd. The checks
read the running processes, so wait for each component to restart before running kube-bench again. Practise: `cks-20`.

## Runtime

```bash
kubectl -n falco logs ds/falco -c falco -f
crictl ps; crictl inspect <id> | grep -i pid         # from container to process
strace -f -p <pid>
kubectl get pods -A -o json | jq -r '.items[] | select(any(.spec.containers[]; .securityContext.privileged == true)) | .metadata.namespace + "/" + .metadata.name'
```

```yaml
# /etc/falco/rules.d/custom.yaml
- rule: Shell in container
  desc: A shell was started in a container
  condition: spawned_process and container and proc.name in (sh, bash)
  output: "shell in container (user=%user.name container=%container.name command=%proc.cmdline)"
  priority: WARNING
```

If you find a compromised Pod: isolate it with a NetworkPolicy, collect evidence, then delete it and fix the cause.
