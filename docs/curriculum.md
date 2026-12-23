# Curriculum map

Every competency in the [official CNCF curricula](https://github.com/cncf/curriculum) for the six exams, as
published in December 2026 (CKA, CKAD and CKS at v1.37), and where to practise it.

- **Walkthroughs** such as `walk cka 9` run with `./lab walk cka 9`. They show a skill working, step by step, and are
  not graded. See [walkthroughs/README.md](../walkthroughs/README.md).
- **Exercise IDs** such as `cka-01` run with `./lab begin cka-01`, and are graded.
- **Try it** suggests something to do in the lab that has no walkthrough or exercise yet.
- **Not covered** means this repo cannot teach it well; use your course or the suggested resource.

A good rhythm for each competency: the walkthrough first, then the exercises. A walkthrough or exercise listed under
several exams is worth doing for each of them.

## CKA

| Domain | Competency | Practise |
|---|---|---|
| **Cluster architecture, installation and configuration (25%)** | RBAC and users | `walk cka 8`, `cka-01`, `cks-05`, `cka-14` (client certificates and kubeconfig) |
| | Prepare infrastructure; create clusters with kubeadm | `walk cka 11` (on the kubeadm practice nodes: `./lab kubeadm nodes`), `cka-20` (join a node), `walk cka 1` (what kubeadm sets up on a node) |
| | Manage the cluster lifecycle | `walk cka 12` (a real upgrade, 1.36 to 1.37, with apt and kubeadm), `cka-21` (upgrade the control plane), `walk cka 3` (drain, PodDisruptionBudgets), `walk cka 2` (etcd backup and restore), `cka-05`, `cka-16` (drain a node) |
| | Highly available control plane | `walk cka 13` (three control plane nodes behind a load balancer, on `./lab kubeadm ha`: the control plane endpoint, `--upload-certs`, joining control plane nodes, etcd quorum and leader Leases, losing one node and then two), `cka-22` (join control plane nodes after the uploaded certificates expired), `walk cka 11` (stacked and external etcd) |
| | Helm and Kustomize | `walk cka 9`, `cka-12`, `ckad-15`, `ckad-06`, [Kustomize guide](commands/kustomize.md) |
| | CNI, CSI and CRI | `walk cka 10`, `walk cka 11` (install a CNI on a new cluster). Try it: `LOCAL_CNI=none ./lab up local`, then install a CNI |
| | CRDs and operators | `walk cka 10`, `cka-13`. Also try `./lab addon cert-manager`, then create an Issuer and a Certificate |
| **Workloads and scheduling (15%)** | Rolling updates and rollbacks | `walk ckad 4`, `cka-11`, `ckad-03` |
| | ConfigMaps and Secrets | `walk ckad 7`, `ckad-05` |
| | Autoscaling | `walk kcna 7`, `cka-08` |
| | Self-healing deployments | `walk kcna 3`, `ckad-02` |
| | Pod admission and scheduling | `walk cka 4`, `walk kcna 5`, `cka-09` |
| **Services and networking (20%)** | Pod connectivity | `walk ckne 6`, `ckne-05`, `ckne-09` |
| | Network policies | `walk ckad 10`, `cks-02`, `ckad-14` |
| | Service types and endpoints | `walk ckad 11`, `walk ckne 7`, `cka-03`, `ckne-01` |
| | Gateway API | `walk ckne 4`, `cka-04`, `ckne-03`, `ckne-04`, [guide](commands/ingress-and-gateway-api.md) |
| | Ingress | `walk ckad 11`, `ckad-12`, `cks-06`, [guide](commands/ingress-and-gateway-api.md) |
| | CoreDNS | `walk ckne 2`, `ckne-02` |
| **Storage (10%)** | Storage classes and dynamic provisioning | `walk cka 7`, `cka-02`, `cka-19` |
| | Volume types, access modes, reclaim policies | `walk cka 7`, `cka-10`, `cka-19` |
| | Persistent volumes and claims | `walk cka 7`, `cka-02` |
| **Troubleshooting (30%)** | Clusters and nodes | `walk cka 1`, `cka-06` |
| | Cluster components | `walk cka 1`, `walk kcna 1`, `cka-07`, `cka-17` |
| | Resource usage | `walk kcna 10`, `cka-08`, `ckad-18` |
| | Container output streams, failing Pods | `walk cka 5`, `walk cka 4`, `ckad-01`, `cka-18` |
| | Services and networking | `walk cka 6`, `cka-03`, `cka-15`, `ckne-01` |

## CKAD

| Domain | Competency | Practise |
|---|---|---|
| **Application design and build (20%)** | Build and modify container images | `ckad-17` (local only; the exam may use Podman instead of Docker). `walk kcna 9` shows image layers on a node |
| | Choose the right workload resource | `walk ckad 3`, `ckad-04`, `ckad-10`, `ckad-19` (a DaemonSet) |
| | Multi-container Pods | `walk ckad 2`, `ckad-01`, `ckad-11` |
| | Persistent and ephemeral volumes | `walk cka 7`, `walk ckad 2`, `cka-02`, `ckad-01` |
| **Application deployment (20%)** | Blue/green and canary | `walk ckad 5`, `ckad-03`, `ckad-08`, `ckne-04` |
| | Rolling updates | `walk ckad 4`, `cka-11` |
| | Helm | `walk cka 9`, `ckad-15`, `cka-12` |
| | Kustomize | `walk cka 9`, `ckad-06`, [Kustomize guide](commands/kustomize.md) |
| **Observability and maintenance (15%)** | API deprecations | `ckad-09`, [API versions and removals](commands/api-access.md#api-versions-and-removals). Also read the [deprecation guide](https://kubernetes.io/docs/reference/using-api/deprecation-guide/) |
| | Probes and health checks | `walk ckad 6`, `ckad-02`, `ckne-01` |
| | CLI monitoring, logs, debugging | `walk ckad 12`, `walk kcna 10`, `ckad-18` (top, sort and crash logs), `ckad-01`, `cka-03` |
| **Environment, configuration and security (25%)** | CRDs and operators | `walk cka 10`, `cka-13` |
| | Authentication, authorization, admission | `walk ckad 9`, `walk kcsa 10`, `cka-01`, `cks-07` |
| | Requests, limits and quotas | `walk ckad 8`, `ckad-02`, `ckad-07` |
| | ConfigMaps and Secrets | `walk ckad 7`, `ckad-05` |
| | ServiceAccounts | `walk ckad 9`, `cks-05`, `ckad-16` |
| | Application security | `walk kcsa 5`, `ckad-13`, `ckad-05`, `cks-01` |
| **Services and networking (20%)** | NetworkPolicies | `walk ckad 10`, `ckad-14`, `cks-02` |
| | Services | `walk ckad 11`, `cka-03`, `ckne-01` |
| | Ingress | `walk ckad 11`, `ckad-12`, `cks-06`, [guide](commands/ingress-and-gateway-api.md) |

## CKS

| Domain | Competency | Practise |
|---|---|---|
| **Cluster setup (15%)** | Network policies | `walk ckad 10`, `walk kcsa 2`, `cks-02` |
| | Admission plugins (NodeRestriction) | `walk kcsa 9`, `walk kcsa 10`, `cks-18` |
| | CIS benchmark | `walk cks 2` (control plane, with a fix), `cks-20` (fix eight failures with kube-bench on the node: AlwaysAllow, profiling, etcd client certificates, kubeconfig permissions), `walk kcsa 11` (worker node) |
| | Ingress with TLS | `walk cks 11`, `cks-06` |
| | Protect node metadata | `walk kcsa 8`, `cks-08` |
| | Verify platform binaries | `walk cks 3`, `cks-21` (delete the binaries that do not match the published checksums) |
| **Cluster hardening (15%)** | RBAC and ServiceAccounts | `walk kcsa 3`, `walk cka 8`, `cka-01`, `cks-05`, `cks-13` (anonymous access), `cka-14` (users) |
| | Restrict access to the API | `walk cks 1`. Try it on AKS: `TF_VAR_api_authorized_ip_ranges` |
| | Upgrade Kubernetes | `walk cka 12` (a real upgrade with kubeadm), `cka-21`, `walk cka 3` (drain and the order of the steps) |
| **System hardening (10%)** | Minimize the host; least privilege; limit network access | `walk cks 3`, `cks-11` (kubelet settings on a node), [host hardening guide](commands/host-hardening.md) |
| | AppArmor and seccomp | `walk cks 5`, `cks-10` (a custom seccomp profile), `cks-01` (RuntimeDefault). AppArmor: **not covered locally**, because Docker Desktop's kernel has no AppArmor; on AKS nodes, `cat /sys/module/apparmor/parameters/enabled` prints Y |
| **Minimize microservice vulnerabilities (20%)** | Pod Security Standards | `walk cks 4`, `walk kcsa 1`, `cks-01` |
| | Manage Secrets | `walk cks 6`, `walk kcsa 6`, `cks-04`, `cks-14` (Secrets as files, not environment variables) |
| | Isolation and sandboxed containers | `cks-12` (RuntimeClass with scheduling). gVisor itself is not installed, so the lab uses the `runc` handler |
| | Pod-to-pod encryption | `walk cks 11`, `ckne-08`, `ckne-10` |
| **Supply chain security (20%)** | Small base images | `walk cks 7` (compares scans of a Debian and an Alpine image) |
| | SBOMs and the supply chain | `walk cks 7`, `cks-22` (find the image with a banned package version, with SPDX and CycloneDX SBOMs from Trivy and bom on the node) |
| | Pin images by digest | `walk cks 7`, `cks-19` |
| | Permitted registries, signing | `walk cks 8`, `cks-07` for registries. Signing: try [cosign](https://docs.sigstore.dev) with `./lab addon kyverno` |
| | Static analysis | `walk cks 7`, `cks-17` (fix Dockerfile and manifest findings). KubeLinter, Kubesec and hadolint: [security tools guide](commands/security-tools.md#supply-chain-and-static-analysis) |
| **Monitoring, logging and runtime security (20%)** | Detect malicious behaviour; investigate attacks | `walk cks 10`, `cks-09`, `cks-15` (find a miner process), `cks-16` (audit log investigation). Try it: `./lab addon falco`, open a shell in a Pod, and read the alert |
| | Immutable containers | `walk cks 10`, `ckad-05` |
| | Audit logs | `walk cks 9`, `cks-03` |

## CKNE

| Domain | Competency | Practise |
|---|---|---|
| **Core infrastructure and CNI (15%)** | Install and configure CNI plugins | `walk cka 10`. Try it: `LOCAL_CNI=none ./lab up local`, then install Cilium by hand |
| | IPAM and Pod CIDRs | `walk ckne 6`, `ckne-20` (Cilium's Pod CIDR, MTU and tunnel device) |
| | Linux tools for packets | `walk ckne 6`. Try it: `kubectl debug` with the `nicolaka/netshoot` image, then `tcpdump`, `ip route` |
| | Pod connectivity | `walk ckne 6`, `ckne-05`, `ckne-09` |
| | Multi-interface Pods | `ckne-07` |
| **Service networking and DNS (25%)** | L4 Services and endpoint availability | `walk ckne 1`, `walk ckne 7`, `ckne-01`, `ckne-11`, `ckne-16` (session affinity, traffic policy) |
| | kube-proxy and alternatives | `walk ckne 1`. Try it: compare `LOCAL_CNI=kindnet` (`iptables-save` on a node) with Cilium (`cilium-dbg service list`) |
| | CoreDNS and Pod DNS names | `walk ckne 2`, `ckne-02`, `ckne-15` (headless Services and StatefulSets) |
| | Troubleshoot Service traffic | `walk cka 6`, `cka-03`, `ckne-01` |
| | Gateway API | `walk ckne 4`, `cka-04`, `ckne-03`, `ckne-04`, `ckne-14`, `ckne-21`, [guide](commands/ingress-and-gateway-api.md) |
| **Advanced traffic management (20%)** | Optimize LLM traffic | **Not covered**: read the [Gateway API Inference Extension](https://gateway-api-inference-extension.sigs.k8s.io/) |
| | Routing to expose networks | `walk ckne 9`, `ckne-22`: Cilium's BGP announces Pod ranges and LoadBalancer addresses to an FRR router beside the local cluster (`./lab router`) |
| | Egress gateways | `ckne-06` |
| | Cross-cluster discovery and load balancing | **Not covered**, needs two clusters: see [Cluster Mesh](https://docs.cilium.io/en/stable/network/clustermesh/clustermesh/) |
| **Network security and policy (25%)** | Network policies | `walk ckne 3`, `walk ckne 5`, `walk ckne 8`, `cks-02`, `ckne-05`, `ckne-13`, `ckne-17` (default deny with egress), `ckne-18` (cluster-wide) |
| | Node and Pod encryption | `walk cks 11`, `ckne-08` |
| | TLS certificates for Gateways | `ckne-03`, `ckne-12` |
| | Pod-level authentication and authorization | `walk ckne 5`, `ckne-10`, `ckne-05` |
| **Observability (15%)** | Metrics | `walk kcna 10`. Try it: `./lab addon monitoring` |
| | Tracing for network performance | Not graded: `./lab addon istio`, then Istio's [Jaeger guide](https://istio.io/latest/docs/tasks/observability/distributed-tracing/jaeger/) |
| | Audit traffic with logs | `walk ckne 3`, `walk ckne 8`, `ckne-09`, `ckne-19` (DNS flows). Try it: `./lab addon hubble-ui` |

## KCNA

Multiple choice. `./lab quiz kcna` covers all four domains; the walkthroughs and exercises make the ideas concrete.

| Domain | Walkthroughs | Helpful exercises |
|---|---|---|
| **Kubernetes fundamentals (44%)**: core concepts, administration, scheduling, containerization | `walk kcna 1`, `2`, `3`, `5`, `6`, `8`, `9` | `cka-01`, `ckad-01`, `ckad-04` |
| **Container orchestration (28%)**: networking, security, troubleshooting, storage | `walk kcna 4`, `6`, `8`, `9`, `10` | `cka-02`, `cka-03`, `cks-02` |
| **Cloud native application delivery (16%)**: delivery, debugging | `walk kcna 3`, `11` | `ckad-03`, `ckad-06` |
| **Cloud native architecture (12%)**: observability, ecosystem, community | `walk kcna 7`, `10`, `11`; [CNCF projects](cncf-projects.md) for the ecosystem | `cka-08`, `./lab addon monitoring` |

## KCSA

Multiple choice. `./lab quiz kcsa` covers all six domains.

| Domain | Walkthroughs | Helpful exercises |
|---|---|---|
| **Overview of cloud native security (14%)** | `walk kcsa 8` (the cloud layer), `walk kcsa 11` (frameworks), `walk cks 7` (images) | `cks-19` |
| **Cluster component security (22%)** | `walk kcsa 9`, `5`, `6` | `cka-05`, `cks-04`, `cks-18` |
| **Security fundamentals (22%)** | `walk kcsa 1`, `2`, `3`, `4`, `10` | `cks-01`, `cks-02`, `cks-03`, `cks-05` |
| **Threat model (16%)** | `walk kcsa 3`, `7`, `8`, `11` (STRIDE) | `cks-05`, `./lab addon falco` |
| **Platform security (16%)** | `walk kcsa 7`, `9` (PKI), `10` (admission), `walk cks 7` (supply chain); [security projects](cncf-projects.md#security-identity-and-policy) | `cks-07`, `cks-22`, `ckne-08`, `./lab addon trivy` |
| **Compliance and frameworks (10%)** | `walk kcsa 11`, `walk cks 2` | |
