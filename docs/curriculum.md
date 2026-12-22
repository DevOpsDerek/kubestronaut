# Curriculum map

Every competency in the [official CNCF curricula](https://github.com/cncf/curriculum) for the six exams, as
published in December 2026 (CKA, CKAD and CKS at v1.37), and where to practise it.

- **Exercise IDs** such as `cka-01` run with `./lab begin cka-01`.
- **Try it** suggests something to do in the lab that is not graded.
- **Not covered** means this repo cannot teach it well; use your course or the suggested resource.

An exercise that covers several exams is worth doing for each of them.

## CKA

| Domain | Competency | Practise |
|---|---|---|
| **Cluster architecture, installation and configuration (25%)** | RBAC and users | `cka-01`, `cks-05`, `cka-14` (client certificates and kubeconfig) |
| | Prepare infrastructure; create clusters with kubeadm | **Not covered.** Needs virtual machines: [kubeadm guide](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/) or a hosted playground |
| | Manage the cluster lifecycle | `cka-05`, `cka-16` (drain a node). Upgrades: **not covered**, as above |
| | Highly available control plane | **Not covered**, as above |
| | Helm and Kustomize | `cka-12`, `ckad-15`, `ckad-06` |
| | CNI, CSI and CRI | Try it: `LOCAL_CNI=none ./lab up local`, then install a CNI |
| | CRDs and operators | `cka-13`. Also try `./lab addon cert-manager`, then create an Issuer and a Certificate |
| **Workloads and scheduling (15%)** | Rolling updates and rollbacks | `cka-11`, `ckad-03` |
| | ConfigMaps and Secrets | `ckad-05` |
| | Autoscaling | `cka-08` |
| | Self-healing deployments | `ckad-02` |
| | Pod admission and scheduling | `cka-09` |
| **Services and networking (20%)** | Pod connectivity | `ckne-05`, `ckne-09` |
| | Network policies | `cks-02`, `ckad-14` |
| | Service types and endpoints | `cka-03`, `ckne-01` |
| | Gateway API | `cka-04`, `ckne-03`, `ckne-04` |
| | Ingress | `ckad-12`, `cks-06` |
| | CoreDNS | `ckne-02` |
| **Storage (10%)** | Storage classes and dynamic provisioning | `cka-02`, `cka-19` |
| | Volume types, access modes, reclaim policies | `cka-10`, `cka-19` |
| | Persistent volumes and claims | `cka-02` |
| **Troubleshooting (30%)** | Clusters and nodes | `cka-06` |
| | Cluster components | `cka-07`, `cka-17` |
| | Resource usage | `cka-08`. Try it: `kubectl top pods -A --sort-by=memory` |
| | Container output streams, failing Pods | `ckad-01`, `cka-18` |
| | Services and networking | `cka-03`, `cka-15`, `ckne-01` |

## CKAD

| Domain | Competency | Practise |
|---|---|---|
| **Application design and build (20%)** | Build and modify container images | `ckad-17` (local only; the exam may use Podman instead of Docker) |
| | Choose the right workload resource | `ckad-04`, `ckad-10` |
| | Multi-container Pods | `ckad-01`, `ckad-11` |
| | Persistent and ephemeral volumes | `cka-02`, `ckad-01` |
| **Application deployment (20%)** | Blue/green and canary | `ckad-03`, `ckad-08`, `ckne-04` |
| | Rolling updates | `cka-11` |
| | Helm | `ckad-15`, `cka-12` |
| | Kustomize | `ckad-06` |
| **Observability and maintenance (15%)** | API deprecations | `ckad-09`. Also read the [deprecation guide](https://kubernetes.io/docs/reference/using-api/deprecation-guide/) |
| | Probes and health checks | `ckad-02`, `ckne-01` |
| | CLI monitoring, logs, debugging | `ckad-01`, `cka-03` |
| **Environment, configuration and security (25%)** | CRDs and operators | `cka-13` |
| | Authentication, authorization, admission | `cka-01`, `cks-07` |
| | Requests, limits and quotas | `ckad-02`, `ckad-07` |
| | ConfigMaps and Secrets | `ckad-05` |
| | ServiceAccounts | `cks-05`, `ckad-16` |
| | Application security | `ckad-13`, `ckad-05`, `cks-01` |
| **Services and networking (20%)** | NetworkPolicies | `ckad-14`, `cks-02` |
| | Services | `cka-03`, `ckne-01` |
| | Ingress | `ckad-12`, `cks-06` |

## CKS

| Domain | Competency | Practise |
|---|---|---|
| **Cluster setup (15%)** | Network policies | `cks-02` |
| | Admission plugins (NodeRestriction) | `cks-18` |
| | CIS benchmark | Try it: run [kube-bench](https://github.com/aquasecurity/kube-bench) as a Job on the local cluster |
| | Ingress with TLS | `cks-06` |
| | Protect node metadata | `cks-08` |
| | Verify platform binaries | Try it: compare a downloaded `kubectl` with its published SHA-256 |
| **Cluster hardening (15%)** | RBAC and ServiceAccounts | `cka-01`, `cks-05`, `cks-13` (anonymous access), `cka-14` (users) |
| | Restrict access to the API | Try it on AKS: `TF_VAR_api_authorized_ip_ranges` |
| | Upgrade Kubernetes | **Not covered** (needs kubeadm on virtual machines) |
| **System hardening (10%)** | Minimize the host; least privilege; limit network access | `cks-11` (kubelet settings on a node). Try it: `./lab node`, then `ss -tlnp` and `systemctl list-units --type=service` to see what a node runs |
| | AppArmor and seccomp | `cks-10` (a custom seccomp profile), `cks-01` (RuntimeDefault). AppArmor: **not covered locally**, because Docker Desktop's kernel has no AppArmor; on AKS nodes, `cat /sys/module/apparmor/parameters/enabled` prints Y |
| **Minimize microservice vulnerabilities (20%)** | Pod Security Standards | `cks-01` |
| | Manage Secrets | `cks-04`, `cks-14` (Secrets as files, not environment variables) |
| | Isolation and sandboxed containers | `cks-12` (RuntimeClass with scheduling). gVisor itself is not installed, so the lab uses the `runc` handler |
| | Pod-to-pod encryption | `ckne-08`, `ckne-10` |
| **Supply chain security (20%)** | Small base images | Try it: rebuild an image from a distroless base and compare scans |
| | SBOMs and the supply chain | Try it: `trivy image --format cyclonedx <image>` with the [Trivy CLI](https://trivy.dev) |
| | Pin images by digest | `cks-19` |
| | Permitted registries, signing | `cks-07` for registries. Signing: try [cosign](https://docs.sigstore.dev) with `./lab addon kyverno` |
| | Static analysis | `cks-17` (fix Dockerfile and manifest findings). Also try KubeLinter or Kubesec |
| **Monitoring, logging and runtime security (20%)** | Detect malicious behaviour; investigate attacks | `cks-09`, `cks-15` (find a miner process), `cks-16` (audit log investigation). Try it: `./lab addon falco`, open a shell in a Pod, and read the alert |
| | Immutable containers | `ckad-05` |
| | Audit logs | `cks-03` |

## CKNE

| Domain | Competency | Practise |
|---|---|---|
| **Core infrastructure and CNI (15%)** | Install and configure CNI plugins | Try it: `LOCAL_CNI=none ./lab up local`, then install Cilium by hand |
| | IPAM and Pod CIDRs | `ckne-20` (Cilium's Pod CIDR, MTU and tunnel device) |
| | Linux tools for packets | Try it: `kubectl debug` with the `nicolaka/netshoot` image, then `tcpdump`, `ip route` |
| | Pod connectivity | `ckne-05`, `ckne-09` |
| | Multi-interface Pods | `ckne-07` |
| **Service networking and DNS (25%)** | L4 Services and endpoint availability | `ckne-01`, `ckne-11`, `ckne-16` (session affinity, traffic policy) |
| | kube-proxy and alternatives | Try it: compare `LOCAL_CNI=kindnet` (`iptables-save` on a node) with Cilium (`cilium-dbg service list`) |
| | CoreDNS and Pod DNS names | `ckne-02`, `ckne-15` (headless Services and StatefulSets) |
| | Troubleshoot Service traffic | `cka-03`, `ckne-01` |
| | Gateway API | `cka-04`, `ckne-03`, `ckne-04`, `ckne-14`, `ckne-21` |
| **Advanced traffic management (20%)** | Optimize LLM traffic | **Not covered**: read the [Gateway API Inference Extension](https://gateway-api-inference-extension.sigs.k8s.io/) |
| | Routing to expose networks | **Not covered**: read about [Cilium BGP](https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane/) |
| | Egress gateways | `ckne-06` |
| | Cross-cluster discovery and load balancing | **Not covered**, needs two clusters: see [Cluster Mesh](https://docs.cilium.io/en/stable/network/clustermesh/clustermesh/) |
| **Network security and policy (25%)** | Network policies | `cks-02`, `ckne-05`, `ckne-13`, `ckne-17` (default deny with egress), `ckne-18` (cluster-wide) |
| | Node and Pod encryption | `ckne-08` |
| | TLS certificates for Gateways | `ckne-03`, `ckne-12` |
| | Pod-level authentication and authorization | `ckne-10`, `ckne-05` |
| **Observability (15%)** | Metrics | Try it: `./lab addon monitoring` |
| | Tracing for network performance | Not graded: `./lab addon istio`, then Istio's [Jaeger guide](https://istio.io/latest/docs/tasks/observability/distributed-tracing/jaeger/) |
| | Audit traffic with logs | `ckne-09`, `ckne-19` (DNS flows). Try it: `./lab addon hubble-ui` |

## KCNA

Multiple choice. `./lab quiz kcna` covers all four domains; the exercises make the ideas concrete.

| Domain | Helpful exercises |
|---|---|
| **Kubernetes fundamentals (44%)**: core concepts, administration, scheduling, containerization | `cka-01`, `ckad-01`, `ckad-04` |
| **Container orchestration (28%)**: networking, security, troubleshooting, storage | `cka-02`, `cka-03`, `cks-02` |
| **Cloud native application delivery (16%)**: delivery, debugging | `ckad-03`, `ckad-06` |
| **Cloud native architecture (12%)**: observability, ecosystem, community | `cka-08`, `./lab addon monitoring` |

## KCSA

Multiple choice. `./lab quiz kcsa` covers all six domains.

| Domain | Helpful exercises |
|---|---|
| **Overview of cloud native security (14%)** | |
| **Cluster component security (22%)** | `cka-05`, `cks-04` |
| **Security fundamentals (22%)** | `cks-01`, `cks-02`, `cks-03`, `cks-05` |
| **Threat model (16%)** | `cks-05`, `./lab addon falco` |
| **Platform security (16%)** | `cks-07`, `ckne-08`, `./lab addon trivy` |
| **Compliance and frameworks (10%)** | |
