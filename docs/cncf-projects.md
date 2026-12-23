# CNCF projects at a glance

KCNA asks what the main cloud native projects are for, and KCSA asks about the security ones. A typical question
describes a need ("scale on the length of a queue", "verify each step of the build") and offers four project names.
This page lists every **graduated** and **incubating** CNCF project, grouped by what it is for, with one line on
each. The flashcards (`./lab cards kcna`, `./lab cards kcsa`) drill the same facts.

Maturity levels change as projects move up. These were checked against the
[CNCF landscape](https://landscape.cncf.io) data on 23 December 2026: 41 graduated and 38 incubating projects. The
160 or so **sandbox** projects are early-stage experiments and are left out.

## How a project matures

| Level | What it means |
|---|---|
| Sandbox | The entry point: an early-stage project the CNCF hosts so that it can grow. No production-readiness claim. |
| Incubating | Used successfully in production by several independent end users, with a healthy group of contributors. |
| Graduated | Mature and widely adopted. Before graduating, a project must have committers from more than one organisation, a documented governance process, an independent security audit, and the OpenSSF Best Practices badge. |
| Archived | No longer active. The CNCF keeps it visible but does not promote it. |

The **Technical Oversight Committee (TOC)** votes projects in and up. The CNCF itself is part of the Linux
Foundation, and its projects are vendor-neutral: no single company owns them.

## Running containers

| Project | Level | What it does |
|---|---|---|
| containerd | Graduated | Container runtime: pulls images and runs containers through runc. The usual CRI runtime under Kubernetes. |
| CRI-O | Graduated | A container runtime built only to serve Kubernetes' Container Runtime Interface (CRI). |
| Container Network Interface (CNI) | Incubating | The specification, and reference plugins, that runtimes call to give each Pod its network. |
| Lima | Incubating | Linux virtual machines on macOS, with containerd and `nerdctl`, for running containers locally. |
| Confidential Containers | Incubating | Runs containers inside hardware trusted execution environments (TEEs), so the host cannot read their memory. |

## Orchestration and scheduling

| Project | Level | What it does |
|---|---|---|
| Kubernetes | Graduated | Container orchestration. The CNCF's first project. |
| KEDA | Graduated | Event-driven autoscaling: scales workloads on queue length and other event sources, down to zero. |
| Knative | Graduated | Serverless on Kubernetes: request-driven scaling to zero (Serving) and event delivery (Eventing). |
| Crossplane | Graduated | Manages cloud infrastructure (databases, buckets, networks) as Kubernetes resources, to build platforms. |
| Karmada | Graduated | Runs applications across many Kubernetes clusters, with multi-cluster scheduling and failover. |
| Kubeflow | Graduated | Machine learning on Kubernetes: notebooks, pipelines, training and model serving. |
| KubeEdge | Graduated | Extends Kubernetes to edge devices, which keep working when the connection drops. |
| OpenYurt | Incubating | Edge computing: manages nodes at remote sites from a central Kubernetes cluster. |
| Volcano | Incubating | Batch scheduling for AI, machine learning and big data jobs: gang scheduling and queues. |
| KServe | Incubating | Serves machine learning models for inference on Kubernetes. |
| HAMi | Incubating | Shares and virtualises GPUs and other accelerators between Pods. |
| Fluid | Incubating | Caches and speeds up access to datasets for data-heavy (AI and big data) applications. |
| Open Cluster Management | Incubating | Manages fleets of clusters: where workloads go, and which policies apply. |
| wasmCloud | Incubating | Runs WebAssembly components across clouds and edge locations. |

## Networking, service mesh and proxies

| Project | Level | What it does |
|---|---|---|
| Cilium | Graduated | eBPF-based CNI: networking, network policy from L3 to L7, load balancing, and flow visibility with Hubble. |
| CoreDNS | Graduated | A DNS server built from plugins; the cluster DNS of Kubernetes. |
| Envoy | Graduated | A layer 7 proxy; the data plane under Istio and many API gateways. |
| Istio | Graduated | Service mesh: mTLS between services, traffic management, policy and telemetry. |
| Linkerd | Graduated | A lightweight service mesh, with its own small proxy written in Rust. |
| Contour | Incubating | An Ingress and Gateway API controller that configures Envoy. |
| Emissary-Ingress | Incubating | An API gateway and Ingress controller built on Envoy. |
| gRPC | Incubating | A fast remote procedure call framework over HTTP/2, with Protocol Buffers. |
| k8gb | Incubating | Global load balancing across clusters, using DNS. |
| Meshery | Incubating | Designs, manages and visualises cloud native infrastructure, service meshes included. |

## Storage and databases

| Project | Level | What it does |
|---|---|---|
| etcd | Graduated | A consistent key-value store (Raft); where Kubernetes keeps all its objects. |
| Rook | Graduated | Runs storage systems, mainly Ceph, on Kubernetes with operators. |
| CubeFS | Graduated | Distributed file and object storage. |
| Vitess | Graduated | Scales MySQL horizontally by sharding it. |
| TiKV | Graduated | A distributed, transactional key-value database. |
| Longhorn | Incubating | Distributed block storage for Kubernetes, with snapshots and backups. |
| CloudNativePG | Incubating | An operator that runs PostgreSQL on Kubernetes. |

## Building and delivering applications

| Project | Level | What it does |
|---|---|---|
| Helm | Graduated | The package manager for Kubernetes: charts, releases, upgrades and rollbacks. |
| Argo | Graduated | GitOps delivery (Argo CD), workflows, progressive delivery (Argo Rollouts: canary, blue/green) and events. |
| Flux | Graduated | GitOps: keeps clusters in sync with Git repositories, OCI artifacts and Helm charts. |
| Buildpacks | Graduated | Builds container images from source code, without a Dockerfile. |
| Harbor | Graduated | A container registry with vulnerability scanning, signing, replication and access control. |
| Dragonfly | Graduated | Distributes images and files peer to peer, to speed up large pulls across many nodes. |
| Dapr | Graduated | Building-block APIs for microservices (service calls, state, pub/sub, secrets), provided by a sidecar. |
| KubeVirt | Graduated | Runs virtual machines next to containers, managed as Kubernetes resources. |
| Tekton | Incubating | CI/CD pipelines as Kubernetes resources, each step in a container. |
| OpenKruise | Incubating | Extra workload controllers: advanced StatefulSets, in-place updates, sidecar management. |
| KubeVela | Incubating | An application delivery platform based on the Open Application Model (OAM). |
| Operator Framework | Incubating | Tools to build, test and run operators: the Operator SDK and the Operator Lifecycle Manager (OLM). |
| Backstage | Incubating | A developer portal: a catalogue of services, templates for new ones, and documentation in one place. |
| Artifact Hub | Incubating | A website to find and publish Helm charts, operators, policies and other packages. |
| Microcks | Incubating | Mocks and tests APIs (REST, gRPC, events) from their specifications. |

## Messaging and events

| Project | Level | What it does |
|---|---|---|
| NATS | Graduated | A messaging system: publish/subscribe, request/reply, and persistent streams (JetStream). |
| CloudEvents | Graduated | A specification for describing events in a common format, whatever produced them. |
| Strimzi | Incubating | An operator that runs Apache Kafka on Kubernetes. |

## Observability and reliability

| Project | Level | What it does |
|---|---|---|
| Prometheus | Graduated | Metrics: scrapes `/metrics` endpoints, stores time series, queries them with PromQL, and alerts. |
| OpenTelemetry | Graduated | Standard APIs, SDKs and a Collector for traces, metrics and logs, independent of any vendor. |
| Jaeger | Graduated | Distributed tracing: follows one request through every service it touches. |
| Fluentd | Graduated | Collects, filters and routes logs. Fluent Bit, its lightweight sub-project, is the usual node agent. |
| Thanos | Incubating | Long-term storage and one query view over many Prometheus servers. |
| Cortex | Incubating | Horizontally scalable, multi-tenant long-term storage for Prometheus metrics. |
| OpenCost | Incubating | Measures what Kubernetes workloads cost, and allocates it to teams. |
| OpenFeature | Incubating | A vendor-neutral API for feature flags. |
| Chaos Mesh | Incubating | Chaos engineering: injects faults such as killed Pods and network delay into Kubernetes. |
| Litmus | Incubating | A chaos engineering framework, with a hub of ready-made experiments. |

## Security, identity and policy

The KCSA's projects. The Linux Foundation hosts other security projects outside the CNCF, such as Sigstore
(`cosign`), which is part of the OpenSSF.

| Project | Level | What it does |
|---|---|---|
| Falco | Graduated | Runtime threat detection: watches system calls and raises alerts that match its rules. |
| Open Policy Agent (OPA) | Graduated | A general-purpose policy engine with the Rego language. Gatekeeper runs it as Kubernetes admission control. |
| Kyverno | Graduated | A Kubernetes policy engine with policies written as YAML: validates, mutates and generates resources, and verifies image signatures. |
| cert-manager | Graduated | Issues and renews TLS certificates as Kubernetes resources, from ACME (Let's Encrypt), Vault or your own CA. |
| SPIFFE | Graduated | A standard for workload identity: SPIFFE IDs, and the documents that prove them (SVIDs). |
| SPIRE | Graduated | The reference implementation of SPIFFE: attests each workload and issues its identity. |
| The Update Framework (TUF) | Graduated | A framework for secure software updates that limits the damage when a signing key is stolen. |
| in-toto | Graduated | Signed records (attestations) of each step in a software supply chain, so the result can be verified. |
| Notary Project | Incubating | Signs and verifies container images and other OCI artifacts, with the `notation` tool. |
| Keycloak | Incubating | Identity and access management: single sign-on with OpenID Connect and SAML. |
| Kubescape | Incubating | Scans clusters, manifests and images for misconfigurations and vulnerabilities, against frameworks such as NSA-CISA and MITRE ATT&CK. |
| OpenFGA | Incubating | Fine-grained, relationship-based authorisation for applications. |
| Cloud Custodian | Incubating | A rules engine for cloud governance: finds and fixes resources that break security or cost policies. |

## Infrastructure

| Project | Level | What it does |
|---|---|---|
| metal3-io | Incubating | Provisions bare-metal servers for Kubernetes through the Cluster API. |
| Flatcar Container Linux | Incubating | A minimal, immutable operating system for running containers. |

## Pairs that are easy to confuse

| These | The difference |
|---|---|
| Argo CD and Flux | Both are graduated GitOps tools. Argo CD has a web interface for applications; Flux is a set of controllers driven by resources. |
| Istio and Linkerd | Both are graduated service meshes. Istio uses Envoy and has more features; Linkerd has its own smaller proxy and aims to be simple. |
| OPA (Gatekeeper) and Kyverno | Both enforce admission policy. Gatekeeper policies are written in Rego; Kyverno policies are YAML. |
| SPIFFE and SPIRE | SPIFFE is the standard; SPIRE implements it. |
| TUF, in-toto and the Notary Project | TUF secures how updates are distributed, in-toto proves how an artifact was built, and the Notary Project signs and verifies the artifact itself. |
| Falco and Kubescape | Falco watches what runs (runtime detection); Kubescape checks how things are configured (posture). |
| Prometheus, Thanos and Cortex | Prometheus scrapes and stores metrics on one server; Thanos and Cortex add long-term storage and a view across many servers. |
| Prometheus and OpenTelemetry | Prometheus is a metrics system; OpenTelemetry is a standard way to produce and ship traces, metrics and logs, to any backend. |
| KEDA and Knative | KEDA scales any workload on events; Knative is a serverless platform that scales on requests. |
| Fluentd and Fluent Bit | Fluent Bit is the lighter sub-project, usually the agent on each node; Fluentd often aggregates. |
| containerd and CRI-O | Both are graduated CRI runtimes. containerd is general-purpose; CRI-O exists only for Kubernetes. |
| Envoy, Contour and Emissary-Ingress | Envoy is the proxy; Contour and Emissary-Ingress are controllers that configure it from Kubernetes resources. |
| Chaos Mesh and Litmus | Both are incubating chaos engineering tools. |

## Not CNCF projects

Common in questions and answers, but not hosted by the CNCF: Docker and Docker Engine, Grafana, Terraform,
Ansible, Calico, Flannel, Trivy, Jenkins and Spinnaker (both in the CD Foundation), Sigstore (in the OpenSSF), and
Kata Containers (in the OpenInfra Foundation). gVisor, often named next to Kata, is a CNCF sandbox project.
