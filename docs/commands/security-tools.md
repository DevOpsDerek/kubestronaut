# Security tools for the CKS

The CKS expects you to use a handful of security tools from the command line: scanners, benchmarks, runtime
detection, kernel confinement, sandboxes and policy engines. This guide covers what each command does. The exam
environment has the tools installed; in this lab, `./lab addon falco`, `./lab addon trivy` and `./lab addon kyverno`
install some of them (see `./lab addon`).

## Trivy: scan images and configuration

| Command | What it does |
|---|---|
| `trivy image nginx:1.27` | Lists known vulnerabilities (CVEs) in the image's OS packages and libraries. |
| `trivy image --severity HIGH,CRITICAL nginx:1.27` | Only the serious ones. A common task: "find which images have CRITICAL vulnerabilities". |
| `trivy image --ignore-unfixed IMAGE` | Hides vulnerabilities with no fix available yet. |
| `trivy image --exit-code 1 --severity CRITICAL IMAGE` | Fails (exit code 1) if any are found: how pipelines block bad images. |
| `trivy image -q -f json IMAGE \| jq` | JSON output, for scripting. `--format table` is the default. |
| `trivy image --format cyclonedx -o sbom.json IMAGE` | Produces an SBOM (software bill of materials). `--format spdx-json` writes SPDX JSON, and `--format spdx` the SPDX text form. SBOM formats turn scanning off and list packages only, so no vulnerability database is downloaded; add `--scanners vuln` to include vulnerabilities. |
| `grep -l 'libcrypto3@3.3.1-r3' *.json` | Finds which SBOMs list a package version. Every package has a purl (package URL), such as `pkg:apk/alpine/libcrypto3@3.3.1-r3`, that holds its name and version, so `grep` works where `jq` is not installed. |
| `trivy sbom sbom.json` | Scans an SBOM for vulnerabilities, without pulling the image again. |
| `trivy config ./manifests/` | Scans Kubernetes YAML, Dockerfiles and Terraform for misconfigurations. |
| `trivy fs .` | Scans a folder (dependencies and secrets). |

To scan every image running in a namespace:

```bash
for i in $(kubectl get pods -n NS -o jsonpath='{.items[*].spec.containers[*].image}' | tr ' ' '\n' | sort -u); do
  echo "== $i"; trivy image -q --severity CRITICAL "$i" | grep -c CVE- ; done
```

## bom: SPDX SBOMs from the Kubernetes project

`bom` is the SBOM tool the Kubernetes project builds its own release SBOMs with, and its documentation is
[kubernetes-sigs.github.io/bom](https://kubernetes-sigs.github.io/bom/). It writes only SPDX: for CycloneDX, use
Trivy. Practise both in exercise `cks-22`.

| Command | What it does |
|---|---|
| `bom generate --image IMAGE --output sbom.spdx.json` | Pulls the image from its registry and writes an SPDX 2.3 JSON SBOM: the image, its layers, and the OS packages in them (Alpine, Debian and RPM-based). For an image built for several platforms, it lists the packages of every platform. Short flags: `-i`, `-o`. |
| `bom generate --format tag-value -i IMAGE -o sbom.spdx` | The SPDX text form instead, with `PackageName:` and `PackageVersion:` lines. |
| `bom generate --dirs DIR -o sbom.spdx.json` | An SBOM of a directory, with the Go modules it finds and their dependencies. `--file` adds single files, and `--image-archive` a `docker save` tarball. |
| `bom document outline sbom.spdx.json` | Draws the document as a tree: the image, its layers, and the packages in each. |
| `bom document query sbom.spdx.json 'name:^libcrypto3$' --fields name,version` | Prints each matching package's name and version, such as `libcrypto3 3.3.1-r3`: once per platform for a multi-platform image. `'purl:pkg:apk/*/libcrypto3'` matches by package URL, and `--purl` prints package URLs. |

## kube-bench: the CIS Kubernetes Benchmark

| Command | What it does |
|---|---|
| `kube-bench run` | Runs the checks that apply to this node and prints PASS, FAIL and WARN with remediation advice. |
| `kube-bench run --targets master` | Only control plane checks (`node`, `etcd`, `policies` are other targets). |
| `kube-bench run --check 1.2.1,1.2.2` | Only specific checks, by number. |
| `kube-bench run --targets node \| grep FAIL` | Just the failures. |

Each FAIL comes with a **Remediation** section naming the file and flag to change (usually in
`/etc/kubernetes/manifests/kube-apiserver.yaml` or `/var/lib/kubelet/config.yaml`). Fix, wait for the component
to restart, and run the check again: most checks read the running process's flags (`ps -ef`), not the file, so they
fail until the kubelet has restarted it.

Failures you can be asked to fix, with the CIS 2.0 numbers that kube-bench uses for Kubernetes 1.35 and later
(other benchmark versions number them differently):

| Check | Fix |
|---|---|
| `1.1.13` administrative kubeconfigs | `chmod 600 /etc/kubernetes/admin.conf /etc/kubernetes/super-admin.conf` |
| `1.2.6`, `1.2.7`, `1.2.8` API server authorisation | `--authorization-mode=Node,RBAC`, never `AlwaysAllow` |
| `1.2.15`, `1.3.2`, `1.4.1` profiling | `--profiling=false` on the API server, the controller manager and the scheduler |
| `1.3.7`, `1.4.2` bind address | `--bind-address=127.0.0.1` on the controller manager and the scheduler |
| `2.2` etcd client certificates | `--client-cert-auth=true` in `/etc/kubernetes/manifests/etcd.yaml` |
| `4.2.x` kubelet | `authentication.anonymous.enabled: false`, `authorization.mode: Webhook`, `readOnlyPort: 0` in the kubelet's config file, then restart it |

Some failures are expected on a kubeadm cluster and are left alone, such as `1.1.12` (kubeadm creates no `etcd`
user) and `1.2.5` (the kubelets' serving certificates are not signed by the cluster CA). Practise: exercise `cks-20`
(control plane) and `cks-11` (kubelet).

## Falco: runtime detection

Falco watches system calls and raises alerts when a rule matches, such as a shell started in a container or a
write below `/etc`.

| Command or file | What it does |
|---|---|
| `/etc/falco/falco_rules.yaml` | The default rules. Do not edit: it is overwritten on upgrade. |
| `/etc/falco/falco_rules.local.yaml` | Your rules and overrides. A rule with the same name as a default rule replaces it. |
| `/etc/falco/falco.yaml` | Main config: which rule files load, and outputs (`file_output`, `stdout_output`, `program_output`). |
| `systemctl restart falco` | Reloads the rules (also `kill -1` the process for a hot reload). |
| `journalctl -u falco -f` | Watches alerts when Falco runs as a service. `kubectl logs -n falco ds/falco` when it runs in the cluster. |
| `falco -L` | Lists loaded rules. `falco --list` lists the fields you can use. |
| `falco -M 30 -r /etc/falco/falco_rules.local.yaml` | Runs for 30 seconds with only the given rules (for testing). |

A rule's `output` decides what the alert says. Add fields such as `%container.id %k8s.pod.name %k8s.ns.name
%proc.name %user.name %evt.time` when a task asks for them in a specific format.

## AppArmor

| Command | What it does |
|---|---|
| `aa-status` | Loaded profiles and their mode (enforce or complain), and which processes are confined. |
| `apparmor_parser -q /etc/apparmor.d/my-profile` | Loads a profile into the kernel (`-r` replaces an already-loaded one). Must be done on **each node** where the Pod may run. |
| `aa-enforce` / `aa-complain PROFILE` | Switches a profile's mode (from `apparmor-utils`). |
| `journalctl -k \| grep apparmor` | Denials (`apparmor="DENIED"`). |

Use it in a Pod with `securityContext.appArmorProfile: {type: Localhost, localhostProfile: my-profile}`. The
name is the one inside the profile file (`profile my-profile ...`), which may differ from the file name.

## seccomp

| Item | What it does |
|---|---|
| `/var/lib/kubelet/seccomp/` | Where the kubelet looks for Localhost profiles. `localhostProfile: profiles/x.json` means `/var/lib/kubelet/seccomp/profiles/x.json`. |
| `seccompProfile: {type: RuntimeDefault}` | The container runtime's default filter. Required by the `restricted` Pod Security level. |
| `grep Seccomp /proc/PID/status` | `2` means a filter is active for that process. |
| `strace -f -c COMMAND` | Counts the system calls a program makes: the starting point for a custom profile. |

Lab exercise: `cks-10`.

## Linux capabilities

Root's powers are split into about 40 capabilities, such as `NET_ADMIN` (change network settings) and `SYS_ADMIN`
(mount file systems, and much more). A container starts with a reduced set, and `securityContext.capabilities`
changes it for each container.

| Command | What it does |
|---|---|
| `grep Cap /proc/1/status` | The capability sets of the container's main process, as hex masks. `CapEff` is what it can use now; `CapBnd` is the most it can ever get. Works in any image: `kubectl exec POD -- grep Cap /proc/1/status`. |
| `capsh --decode=00000000a80425fb` | Turns a mask into names. It comes with libcap and is on the lab's nodes (`./lab node`); most images do not have it. |
| `getpcaps PID` | A running process's capabilities, by name (also from libcap, when installed). |
| `getcap FILE`, `setcap cap_net_raw+ep FILE` | File capabilities: a program that gains a capability when it starts, instead of being setuid root. `getcap -r / 2>/dev/null` finds them all. |

What a container gets on this lab's nodes (containerd 2), measured with `grep CapEff /proc/1/status`:

| `securityContext` | `CapEff` | Result |
|---|---|---|
| Nothing set | `00000000a80425fb` | 14 capabilities: `CHOWN`, `DAC_OVERRIDE`, `FOWNER`, `FSETID`, `KILL`, `SETGID`, `SETUID`, `SETPCAP`, `NET_BIND_SERVICE`, `NET_RAW`, `SYS_CHROOT`, `MKNOD`, `AUDIT_WRITE`, `SETFCAP`. |
| `capabilities: {drop: [ALL]}` | `0000000000000000` | None. The process can still be UID 0, but `chown` fails with "Operation not permitted", and busybox `ping` with "permission denied (are you root?)". |
| `capabilities: {drop: [ALL], add: [NET_ADMIN]}` | `0000000000001000` | `NET_ADMIN` only: `ip link set eth0 mtu 1400` works. With the default set it fails with "Operation not permitted". |
| The same, plus `runAsUser: 1000` | `0000000000000000` | Nothing. `CapBnd` lists `NET_ADMIN`, but a non-root process does not get added capabilities, so the same command fails. |
| `privileged: true` | `000001ffffffffff` | Every capability, every host device, and no seccomp or AppArmor confinement: as good as root on the node. |

Points the exams test:

- Names in a Pod spec have no `CAP_` prefix: `NET_ADMIN`, not `CAP_NET_ADMIN`.
- The pattern is `drop: [ALL]`, then `add` only what is needed. The `restricted` Pod Security level requires
  `drop: [ALL]` and allows adding back only `NET_BIND_SERVICE`. `baseline` refuses any `add` outside the usual
  defaults, `NET_RAW` included: `non-default capabilities (container "c" must not include "NET_ADMIN" in
  securityContext.capabilities.add)`.
- `allowPrivilegeEscalation: false` sets the kernel's `no_new_privs` flag, so setuid programs and file capabilities
  can no longer raise a process's privileges. The API refuses it together with `privileged: true`.
- Low ports no longer need a capability on containerd 2. It sets `net.ipv4.ip_unprivileged_port_start=0` in every
  Pod, so a process running as UID 1000 can listen on port 80 without `NET_BIND_SERVICE` (checked in this lab). It
  also sets `ping_group_range`, so a `ping` that uses ICMP sockets works without `NET_RAW`; busybox's does not.

Lab exercise: `cks-09` (find privileged containers and host mounts).

## Sandboxed runtimes: gVisor and Kata

Ordinary containers share the node's kernel, so a kernel bug can be a way out. A sandboxed runtime adds a second
boundary: gVisor (`runsc`) answers system calls with its own kernel written in Go, and Kata Containers runs each Pod
in a small virtual machine. Kubernetes picks the runtime for each Pod through a RuntimeClass.

| Command or field | What it does |
|---|---|
| `kubectl get runtimeclass` | RuntimeClasses and their `HANDLER`: the name of a runtime configured in containerd on the nodes. |
| `spec.runtimeClassName: gvisor` | Runs the Pod with that RuntimeClass. If the RuntimeClass does not exist, the Pod is refused: `pod rejected: RuntimeClass "gvisor" not found`. |
| `kubectl describe pod POD` | If the node has no runtime by that handler name, the Pod stays `ContainerCreating` with `FailedCreatePodSandBox ... no runtime for "runsc" is configured`. |
| `runsc --version` | On a node: checks gVisor is installed. `kata-runtime --version` for Kata. |
| `/etc/containerd/config.toml` | Where handlers are defined (below). Restart containerd after a change: `systemctl restart containerd`. |
| `containerd config dump \| grep runtimes` | The configuration containerd actually uses, after its defaults and any format upgrade. |
| `kubectl exec POD -- dmesg` | Under gVisor, prints gVisor's own short boot log ("Starting gVisor..."). In an ordinary container it fails: `dmesg: klogctl: Operation not permitted`. |
| `kubectl exec POD -- uname -r` | Under gVisor or Kata the kernel version differs from the node's. |

containerd names each runtime in a section of its config file. The last part of the section name is the handler:

```toml
# Version 2 files (kind's nodes, and many older clusters)
[plugins."io.containerd.grpc.v1.cri".containerd.runtimes.runsc]
  runtime_type = "io.containerd.runsc.v1"

# Version 3 and later (containerd 2)
[plugins.'io.containerd.cri.v1.runtime'.containerd.runtimes.runsc]
  runtime_type = "io.containerd.runsc.v1"
```

Kata uses `runtime_type = "io.containerd.kata.v2"`. A RuntimeClass for the gVisor handler above:

```yaml
apiVersion: node.k8s.io/v1
kind: RuntimeClass
metadata:
  name: gvisor                    # what Pods put in runtimeClassName
handler: runsc                    # the runtime's name in containerd's config
scheduling:
  nodeSelector: {sandbox: "true"} # added to every Pod that uses it, so they land on prepared nodes
overhead:
  podFixed: {cpu: 100m, memory: 64Mi}  # the sandbox's own cost, counted when scheduling
```

Lab exercise: `cks-12`.

## Supply chain and static analysis

| Command | What it does |
|---|---|
| `cosign verify --key cosign.pub IMAGE` | Checks the image has a valid signature from that key. |
| `cosign sign --key cosign.key IMAGE` | Signs an image (by digest). |
| `syft IMAGE -o spdx-json` | Generates an SBOM. `grype IMAGE` (or `grype sbom:file.json`) scans for vulnerabilities. |
| `kubesec scan pod.yaml` | Scores a manifest's security settings and suggests improvements. |
| `kube-linter lint FILE_OR_DIR` | Checks manifests and Helm charts against about 60 rules: privileged containers, the `latest` tag, no read-only root file system, no `runAsNonRoot`, missing requests and limits. Exits 1 when it finds something, so it can fail a CI job. `kube-linter checks list` shows the rules. |
| `hadolint Dockerfile` | Lints a Dockerfile: unpinned base images and packages, `ADD` instead of `COPY`, running as root, `CMD` not in JSON form. |
| `kubectl-who-can create pods`, `rbac-tool` | Find who has a permission (if installed). |
| `sha512sum kubelet` | Compare a binary with the checksum published for its release, to detect tampering. |

## Policy engines: Kyverno and Gatekeeper

Both run as admission webhooks, and both also scan existing resources in the background. Kubernetes' own
ValidatingAdmissionPolicy does the validating part with CEL and no add-on: see CKS walkthrough 8 (`./lab walk cks 8`).

To test any of them without changing anything, `kubectl apply --dry-run=server -f pod.yaml` sends the object through
admission, webhooks included, and does not save it. A refusal looks the same as for a real request.

### Kyverno

`./lab addon kyverno` installs Kyverno 1.20. Its policies are `ValidatingPolicy`, `MutatingPolicy`,
`GeneratingPolicy` and `ImageValidatingPolicy` (API group `policies.kyverno.io`), with rules written in CEL.
Kyverno 1.20 refuses to create or change the older `ClusterPolicy` and `Policy` (`kyverno.io/v1`) and no longer
applies them, although it still lists and deletes them. Most courses and older posts use the old format, with
`validationFailureAction: Enforce`.

This policy was tested in the lab:

```yaml
apiVersion: policies.kyverno.io/v1
kind: ValidatingPolicy
metadata:
  name: require-team-label
spec:
  validationActions: [Deny]       # [Audit] lets requests through and only reports them
  matchConstraints:
    resourceRules:
    - apiGroups: [""]
      apiVersions: [v1]
      operations: [CREATE, UPDATE]
      resources: [pods]
    namespaceSelector:
      matchLabels: {kubernetes.io/metadata.name: shop}
  validations:
  - expression: "has(object.metadata.labels) && 'team' in object.metadata.labels"
    message: Pods need a team label.
```

A Pod without the label is refused with `admission webhook "vpol.validate.kyverno.svc-fail" denied the request:
Policy require-team-label failed: Pods need a team label.`

| Command | What it does |
|---|---|
| `kubectl get validatingpolicies` | Kyverno's policies and whether each is `READY`. Also `mutatingpolicies`, `generatingpolicies` and `imagevalidatingpolicies`. |
| `kubectl get clusterpolicies,policies -A` | Policies in the old format. Kyverno 1.20 no longer applies them. |
| `kubectl get policyreport -A` | Results of the background scan: `PASS` and `FAIL` counts for each resource. |
| `kubectl -n NS get policyreport -o jsonpath='{range .items[*].results[*]}{.policy}{" "}{.result}{" "}{.message}{"\n"}{end}'` | Which policy failed, and why. |

`helm uninstall kyverno -n kyverno` leaves the webhook configuration `kyverno-cleanup-validating-webhook-cfg` and some
CRDs behind. The webhook has `failurePolicy: Fail` and nothing left to answer it, so delete it too.

### OPA Gatekeeper

Gatekeeper is not a lab add-on, but its commands are worth knowing. A **ConstraintTemplate** holds the logic, written
in Rego, and creates a new kind of resource. A **Constraint** of that kind puts it to use, with parameters and a
`match` section.

| Command or field | What it does |
|---|---|
| `kubectl get constrainttemplates` | The policy kinds installed. Each one adds a CRD named after its kind. |
| `kubectl get constraints` | Every Constraint, whatever its kind. |
| `kubectl get k8srequiredlabels NAME -o yaml` | One Constraint: `spec.match` (kinds, namespaces, label selectors), `spec.parameters`, and the audit's findings in `status`. |
| `kubectl get k8srequiredlabels NAME -o jsonpath='{.status.totalViolations}'` | How many existing resources break it. `.status.violations` lists them (up to 20 by default). |
| `spec.enforcementAction` | `deny` (the default) refuses the request, `warn` allows it with a warning, and `dryrun` only records it in the audit. |

```yaml
apiVersion: constraints.gatekeeper.sh/v1beta1
kind: K8sRequiredLabels           # the kind its ConstraintTemplate created
metadata:
  name: pods-need-team
spec:
  enforcementAction: dryrun       # find out what it would block before it blocks anything
  match:
    kinds:
    - apiGroups: [""]
      kinds: [Pod]
    namespaces: [shop]
  parameters: {}                  # whatever the template's schema defines
```

## Quick reference: where things are configured

| Control | Where |
|---|---|
| Audit logging | API server flags `--audit-policy-file`, `--audit-log-path` (+ volume mounts). Lab: `cks-03` |
| Encryption at rest | API server flag `--encryption-provider-config`. Lab: `cks-04` |
| Admission plugins | API server flag `--enable-admission-plugins`. Lab: `cks-18` |
| ImagePolicyWebhook | `--admission-control-config-file` pointing at an AdmissionConfiguration |
| Pod Security | Namespace labels `pod-security.kubernetes.io/enforce=...`. Lab: `cks-01` |
| Kubelet authentication | `/var/lib/kubelet/config.yaml`. Lab: `cks-11` |
| Capabilities, privileged mode | `securityContext` of each container. Lab: `cks-09` |
| Sandboxed runtime | A RuntimeClass, plus a handler in `/etc/containerd/config.toml` on the nodes. Lab: `cks-12` |
| Policy engine | Kyverno `ValidatingPolicy`, or a Gatekeeper ConstraintTemplate and Constraint |
