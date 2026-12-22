# Security tools for the CKS

The CKS expects you to use a handful of security tools from the command line: scanners, benchmarks, runtime
detection and kernel confinement. This guide covers what each command does. The exam environment has the tools
installed; in this lab, `./lab addon falco` and `./lab addon trivy` install some of them (see `./lab addon`).

## Trivy: scan images and configuration

| Command | What it does |
|---|---|
| `trivy image nginx:1.27` | Lists known vulnerabilities (CVEs) in the image's OS packages and libraries. |
| `trivy image --severity HIGH,CRITICAL nginx:1.27` | Only the serious ones. A common task: "find which images have CRITICAL vulnerabilities". |
| `trivy image --ignore-unfixed IMAGE` | Hides vulnerabilities with no fix available yet. |
| `trivy image --exit-code 1 --severity CRITICAL IMAGE` | Fails (exit code 1) if any are found: how pipelines block bad images. |
| `trivy image -q -f json IMAGE \| jq` | JSON output, for scripting. `--format table` is the default. |
| `trivy image --format cyclonedx -o sbom.json IMAGE` | Produces an SBOM (software bill of materials). `spdx-json` also works. |
| `trivy config ./manifests/` | Scans Kubernetes YAML, Dockerfiles and Terraform for misconfigurations. |
| `trivy fs .` | Scans a folder (dependencies and secrets). |

To scan every image running in a namespace:

```bash
for i in $(kubectl get pods -n NS -o jsonpath='{.items[*].spec.containers[*].image}' | tr ' ' '\n' | sort -u); do
  echo "== $i"; trivy image -q --severity CRITICAL "$i" | grep -c CVE- ; done
```

## kube-bench: the CIS Kubernetes Benchmark

| Command | What it does |
|---|---|
| `kube-bench run` | Runs the checks that apply to this node and prints PASS, FAIL and WARN with remediation advice. |
| `kube-bench run --targets master` | Only control plane checks (`node`, `etcd`, `policies` are other targets). |
| `kube-bench run --check 1.2.1,1.2.2` | Only specific checks, by number. |
| `kube-bench run --targets node \| grep FAIL` | Just the failures. |

Each FAIL comes with a **Remediation** section naming the file and flag to change (usually in
`/etc/kubernetes/manifests/kube-apiserver.yaml` or `/var/lib/kubelet/config.yaml`). Fix, wait for the component
to restart, and run the check again.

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

## Quick reference: where things are configured

| Control | Where |
|---|---|
| Audit logging | API server flags `--audit-policy-file`, `--audit-log-path` (+ volume mounts). Lab: `cks-03` |
| Encryption at rest | API server flag `--encryption-provider-config`. Lab: `cks-04` |
| Admission plugins | API server flag `--enable-admission-plugins`. Lab: `cks-18` |
| ImagePolicyWebhook | `--admission-control-config-file` pointing at an AdmissionConfiguration |
| Pod Security | Namespace labels `pod-security.kubernetes.io/enforce=...`. Lab: `cks-01` |
| Kubelet authentication | `/var/lib/kubelet/config.yaml`. Lab: `cks-11` |
