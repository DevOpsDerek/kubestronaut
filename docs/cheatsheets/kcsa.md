# KCSA cheat sheet

Multiple choice. Domains: overview 14%, component security 22%, fundamentals 22%, threat model 16%, platform
16%, compliance 10%. Practise: `./lab quiz kcsa`, walkthroughs `./lab walk kcsa`

## The 4Cs, outside in

**Cloud → Cluster → Container → Code.** Each layer relies on the one outside it.
In managed Kubernetes the provider secures the control plane; you own RBAC, workloads, network policy and data.

## Securing each component

| Component | Main risk | Control |
|---|---|---|
| API server | Anonymous or excessive access | TLS, RBAC, admission control, audit logs, restricted network access |
| etcd | Holds every Secret; bypasses RBAC | mTLS, reachable only by the API server, encryption at rest, protected backups |
| kubelet | Its API can run commands in containers | `anonymous-auth=false`, `authorization-mode=Webhook`, NodeRestriction |
| Scheduler, controller manager | Exposed endpoints | Listen on localhost, least-privilege credentials |
| Container runtime | Socket access is root on the node | Never mount the socket; keep it patched |
| Network | Pods can all talk by default | Default-deny NetworkPolicy, encryption between nodes |

## The path of a request

**Authentication → authorization → mutating admission → schema validation → validating admission → etcd**

- RBAC only adds permissions; there are no deny rules.
- Dangerous permissions: `create pods`, `pods/exec`, reading Secrets, and the verbs `escalate`, `bind`,
  `impersonate`, plus any wildcard.

## Pod Security Standards

| Level | Meaning |
|---|---|
| Privileged | No restrictions |
| Baseline | Blocks known escalations: privileged, host namespaces, hostPath |
| Restricted | Also non-root, no privilege escalation, drop ALL capabilities, seccomp profile |

Set per namespace by label. Modes: **enforce** (reject), **audit** (log), **warn** (tell the user).
PodSecurityPolicy no longer exists (removed in 1.25).

## Audit levels

`None` < `Metadata` (who, what, when) < `Request` (plus request body) < `RequestResponse` (plus response).
Use `Metadata` for Secrets, or their contents end up in the log.

## Threats and answers

| Threat | Answer |
|---|---|
| Privilege escalation, container escape | Restricted Pod security, patched kernels, sandboxed runtimes (gVisor, Kata) |
| Persistence (CronJobs, static Pods, webhooks, bindings) | Least-privilege RBAC, audit logs, reviews |
| Denial of service | ResourceQuota, LimitRange, API priority and fairness |
| Attacker on the network | NetworkPolicy, mTLS, WireGuard or IPsec |
| Theft of cloud credentials | Block `169.254.169.254`; use workload identity |
| Malicious image | Scanning, signing, permitted registries, admission policy |

## Supply chain

| Term | Meaning | Tools |
|---|---|---|
| SBOM | List of what is in the software (SPDX, CycloneDX) | Syft, Trivy |
| Scanning | Finds known vulnerabilities (CVEs) | Trivy, Grype |
| Signing | Proves publisher and integrity, not safety | Cosign (Sigstore) |
| Provenance | How and where it was built | SLSA, in-toto |
| Admission policy | Refuses what does not comply | Kyverno, OPA Gatekeeper, ValidatingAdmissionPolicy |
| Runtime detection | Notices suspicious behaviour | Falco, Tetragon |

## Frameworks

| Name | What it is |
|---|---|
| CIS Benchmark | Secure configuration checklist (`kube-bench` tests it) |
| NIST CSF | Govern, identify, protect, detect, respond, recover |
| NIST SP 800-190 | Container security guide |
| STRIDE | Spoofing, tampering, repudiation, information disclosure, denial of service, elevation of privilege |
| MITRE ATT&CK | Catalogue of attacker tactics and techniques, with a matrix for containers |
| SLSA | Levels of build integrity |
| PCI DSS, HIPAA, GDPR, SOC 2 | Card data, US health data, EU personal data, service organization controls |
