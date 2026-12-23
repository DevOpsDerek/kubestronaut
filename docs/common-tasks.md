# What to expect in each exam

The kinds of task each exam is built from, in the order I would practise them.

**Where this comes from:** the official [curricula](https://github.com/cncf/curriculum) and their weights, the
[resources allowed](https://docs.linuxfoundation.org/tc-docs/certification/certification-resources-allowed) in each
exam, and public study guides. It is a judgement about priorities, not a list of real questions. Candidates agree not
to share those, and using leaked ones can cost you your certifications.

**How to use it:** work from the top. When you can do a row within its time, without notes, go to the next.

## CKA

66% to pass. Troubleshooting is worth the most (30%), so practise it the most.

| Priority | Kind of task | Practise | Target |
|---|---|---|---|
| 1 | A Service or application does not work; find out why | `cka-03`, `ckne-01` | 8 min |
| 1 | A node is NotReady | `cka-06` | 7 min |
| 1 | A control plane component is broken | `cka-07` | 8 min |
| 1 | Create a Role or ClusterRole and bind it to a ServiceAccount | `cka-01` | 4 min |
| 1 | Expose an application with an HTTPRoute, or move an Ingress to the Gateway API | `cka-04`, `ckne-03` | 8 min |
| 2 | Write or choose the right NetworkPolicy | `cks-02` | 8 min |
| 2 | Create storage: class, volume, claim, and a Pod that uses it | `cka-02`, `cka-10` | 6 min |
| 2 | Configure an autoscaler | `cka-08` | 5 min |
| 2 | Install something with Helm, or a CNI from a manifest | `ckne-08`, walkthrough `cka 11`, `LOCAL_CNI=none` | 6 min |
| 2 | Taints, tolerations, affinity; drain a node | `cka-09`; `kubectl drain` on the local cluster | 5 min |
| 3 | Upgrade or join a node with kubeadm | `cka-21`, `cka-20`, `cka-22` (a control plane node); walkthroughs `cka 12`, `cka 11` and `cka 13` | 12 min |
| 3 | Back up etcd | `cka-05` | 6 min |
| 3 | Inspect CRDs; add a sidecar; set a PriorityClass | `ckad-01` | 5 min |

## CKAD

66% to pass. Every task is short, so speed decides it.

| Priority | Kind of task | Practise | Target |
|---|---|---|---|
| 1 | ConfigMaps and Secrets as variables and files; SecurityContext | `ckad-05` | 7 min |
| 1 | Probes, requests, limits and quotas | `ckad-02`, `ckad-07` | 5 min |
| 1 | Update, roll back and scale a Deployment; canary or blue/green | `cka-11`, `ckad-03`, `ckad-08` | 7 min |
| 1 | Fix a Service or an Ingress | `cka-03`, `cks-06` | 6 min |
| 2 | Job or CronJob with limits on retries, time and overlap | `ckad-04` | 5 min |
| 2 | Sidecar or init container that shares a volume | `ckad-01` | 6 min |
| 2 | ServiceAccount and RBAC for an application | `cka-01`, `cks-05` | 5 min |
| 2 | Label Pods so that existing NetworkPolicies allow them | `cks-02` | 5 min |
| 3 | Helm: install, upgrade, roll back; Kustomize overlay | `ckad-06` | 6 min |
| 3 | Fix a manifest that uses a removed API version | `ckad-09` | 4 min |
| 3 | Build an image and export it as an archive | `docker build`, `docker save` | 4 min |

## CKNE

Newest exam; no passing score published at the time of writing. A
[candidate's write-up of the beta](https://jkroepke.de/2026/09/preparing-for-ckne-what-i-learned-from-the-beta-exam/)
says it rewards breadth over memorization, links the relevant documentation in tasks, and relied more on the
Prometheus and Jaeger interfaces than on `tcpdump`. The released exam may differ.

| Priority | Kind of task | Practise | Target |
|---|---|---|---|
| 1 | Install or reconfigure Cilium with its CLI or Helm | `ckne-08`, `LOCAL_CNI=none` | 8 min |
| 1 | L3/L4 and L7 CiliumNetworkPolicy | `ckne-05`, `cks-02` | 8 min |
| 1 | Istio mTLS (PeerAuthentication) and AuthorizationPolicy | `ckne-10` | 8 min |
| 1 | Gateway, HTTPRoute, traffic splitting, rewrites, TLS | `cka-04`, `ckne-03`, `ckne-04`, `ckne-12`, `ckne-14` | 8 min |
| 1 | Services: wrong ports, missing endpoints, no selector | `ckne-01`, `ckne-11` | 6 min |
| 2 | CiliumEgressGatewayPolicy | `ckne-06` | 8 min |
| 2 | Find the bad workload from metrics, flows or access logs | `ckne-09`, `./lab addon monitoring` | 6 min |
| 2 | Change CoreDNS | `ckne-02` | 6 min |
| 2 | Find the slow hop in a trace | Istio's [Jaeger guide](https://istio.io/latest/docs/tasks/observability/distributed-tracing/jaeger/) after `./lab addon istio` | 6 min |
| 3 | Route LLM traffic with an InferencePool | [Inference Extension guide](https://gateway-api-inference-extension.sigs.k8s.io/) | 8 min |
| 3 | Second interface with Multus | `ckne-07` | 8 min |
| 3 | Connect two clusters | [Cluster Mesh](https://docs.cilium.io/en/stable/network/clustermesh/clustermesh/) | 10 min |

## CKS

67% to pass. The allowed sites include the Falco, Cilium, Istio, etcd and `bom` documentation, which suggests those
tools are worth knowing.

| Priority | Kind of task | Practise | Target |
|---|---|---|---|
| 1 | Change API server flags without breaking it: audit logs | `cks-03` | 12 min |
| 1 | Encrypt Secrets in etcd | `cks-04` | 12 min |
| 1 | Make a workload meet a Pod Security Standard | `cks-01` | 7 min |
| 1 | Default-deny policies; block the metadata endpoint | `cks-02`, `cks-08`, `ckne-05` | 8 min |
| 1 | Reduce RBAC and stop mounting tokens | `cks-05` | 6 min |
| 2 | Falco: find the offending Pod, change a rule's output | `cks-15` (find the Pod from its process); `./lab addon falco` for the rules | 8 min |
| 2 | Scan images; produce an SBOM; remove the worst image | `cks-22`; walkthrough `cks 7` | 8 min |
| 2 | Fix findings from the CIS benchmark | `cks-20`, `cks-11` (kubelet); walkthrough `cks 2` | 10 min |
| 2 | Ingress with TLS; pod-to-pod encryption or mTLS | `cks-06`, `ckne-08`, `ckne-10` | 7 min |
| 2 | Restrict registries with an admission policy | `cks-07` | 10 min |
| 3 | seccomp or AppArmor profile; gVisor RuntimeClass | `cks-10` (seccomp profile), `cks-12` (RuntimeClass) | 7 min |
| 3 | Fix an insecure Dockerfile or manifest | `cks-17` | 5 min |
| 3 | Upgrade a node; verify a binary's checksum | `cka-21` (upgrade), `cks-21` (checksums) | 8 min |

## KCNA

Multiple choice, 90 minutes, nothing may be opened. Kubernetes fundamentals are 44%. Topics worth being sure of:

- What each control plane and node component does
- Which workload object fits a situation
- Service types; Ingress and Gateway
- Requests against limits, and what happens when each is exceeded
- CRI, CNI, CSI and OCI
- GitOps, CI/CD and deployment strategies
- Metrics, logs and traces, and which project does what
- The three kinds of autoscaling
- CNCF project stages and community roles

Practise: `./lab quiz kcna exam`, the walkthroughs (`./lab walk kcna`) and the [cheat sheet](cheatsheets/kcna.md).

## KCSA

Multiple choice, 90 minutes, nothing may be opened. Topics worth being sure of:

- The 4Cs and shared responsibility
- How to secure etcd, the kubelet and the API server
- Order of authentication, authorization and admission; which admission plugins are on, and the risks of webhooks
- The cluster PKI: why etcd has its own CA, and what the Node authorizer and NodeRestriction stop
- The three Pod Security Standards and three modes
- Audit levels
- Default behaviour of NetworkPolicy
- STRIDE, MITRE ATT&CK, and trust boundaries
- SBOM, signing and SLSA: what each does and does not prove
- What the CIS benchmark and the NIST guides are for

Practise: `./lab quiz kcsa exam`, the walkthroughs (`./lab walk kcsa`) and the [cheat sheet](cheatsheets/kcsa.md).
