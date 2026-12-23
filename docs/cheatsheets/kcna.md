# KCNA cheat sheet

Multiple choice. Domains: fundamentals 44%, orchestration 28%, delivery 16%, architecture 12%.
Practise: `./lab quiz kcna`, walkthroughs `./lab walk kcna`

## Cluster components

| Component | Runs on | Job |
|---|---|---|
| kube-apiserver | Control plane | The front door. Everything talks to it; only it talks to etcd |
| etcd | Control plane | Key-value store holding all cluster state |
| kube-scheduler | Control plane | Chooses a node for each new Pod |
| kube-controller-manager | Control plane | Loops that move actual state towards desired state |
| cloud-controller-manager | Control plane | Load balancers, routes and nodes from the cloud provider |
| kubelet | Every node | Starts Pods and reports their health |
| kube-proxy | Every node | Programs Service routing (some CNIs replace it) |
| Container runtime | Every node | Runs containers, for example containerd or CRI-O |

**What happens on `kubectl apply`:** API server authenticates, authorizes and admits the request → stores it in
etcd → controllers create ReplicaSets and Pods → scheduler assigns nodes → kubelets start containers.

## Which object?

| Need | Use |
|---|---|
| Stateless app, rolling updates | Deployment |
| Stable names and a disk per replica | StatefulSet |
| One Pod per node | DaemonSet |
| Run to completion / on a schedule | Job / CronJob |
| Stable address for a set of Pods | Service |
| HTTP routing from outside | Ingress, or Gateway + HTTPRoute |
| Plain configuration / sensitive values | ConfigMap / Secret |
| Request storage | PersistentVolumeClaim (bound to a PersistentVolume) |
| Divide a cluster | Namespace, with ResourceQuota and RBAC |

## Service types

| Type | Reachable from |
|---|---|
| ClusterIP (default) | Inside the cluster |
| NodePort | Any node's IP, port 30000-32767 |
| LoadBalancer | An external load balancer |
| ExternalName | A DNS alias to an outside name |

DNS name: `<service>.<namespace>.svc.cluster.local`

## Pairs that are easy to confuse

| | |
|---|---|
| Requests / limits | Used for scheduling / enforced at run time |
| Over the CPU limit / memory limit | Throttled / killed (OOMKilled) |
| Liveness / readiness probe | Failure restarts the container / removes it from Service endpoints |
| Taint / affinity | Repels Pods / attracts Pods |
| HPA / VPA / Cluster Autoscaler | More Pods / bigger Pods / more nodes |
| Role / ClusterRole | One namespace / whole cluster |
| Image / container | Read-only template / running instance |
| Authentication / authorization | Who are you? / May you do this? |
| CRI / CNI / CSI | Runtime / network / storage interface |
| Helm / Kustomize | Templated packages / patches on plain YAML |
| Linux namespaces / cgroups | What a process can see / how much it can use |
| Imperative / declarative | Commands that act now (`kubectl scale`) / a file of desired state (`kubectl apply -f`) |
| Push / pull delivery | A pipeline runs `kubectl` with cluster credentials / an agent in the cluster pulls from Git |
| Counter / gauge | A metric that only goes up (requests served) / one that goes up and down (memory in use) |

## Containers under the hood

- A container is an ordinary Linux **process**. **Namespaces** (pid, net, mnt, uts, ipc, user, cgroup) give it its own
  view of the system; **cgroups** enforce its CPU and memory limits. All containers share the node's kernel.
- An **image** is a stack of read-only layers plus a config (command, environment), stored by digest
  (`sha256:...`). A tag can move to a new image; a digest cannot.
- **containerd** and **CRI-O** run containers for the kubelet through the CRI, using a low-level runtime such as
  **runc**. Sandboxed runtimes (gVisor, Kata Containers) add a stronger boundary than namespaces.

## Cloud native delivery

- **CI** builds and tests each change. **Continuous delivery** keeps it releasable; **continuous deployment**
  releases it automatically.
- **GitOps**: desired state is declarative, versioned in Git, pulled automatically and continuously
  reconciled. Tools: Argo CD, Flux. A hand-made change is **drift** and the next sync undoes it; roll back with
  `git revert`. `kubectl diff -f` shows drift (exit code 1 means there is some).
- **Strategies**: rolling (gradual replacement), blue/green (switch between two environments), canary (small
  share first), recreate (stop, then start; causes downtime).

## Architecture and observability

- **Cloud native**: containers, microservices, declarative APIs, immutable infrastructure, automation.
- **Serverless**: scales to zero, driven by events. Example: Knative.
- **Service mesh**: mTLS, retries and traffic metrics without changing the app. Examples: Istio, Linkerd.
- **Signals**: metrics (Prometheus), logs (Fluentd, Fluent Bit), traces (Jaeger). OpenTelemetry standardizes
  collection.
- **Logs**: apps write to stdout and stderr; the kubelet keeps the files in `/var/log/pods` and deletes them with the
  Pod, so a log agent DaemonSet ships them to a central store. `kubectl logs --previous` shows the crashed container.
- **Metrics**: metrics-server feeds `kubectl top` and the HPA. Prometheus **pulls** (scrapes) `/metrics` endpoints;
  short jobs push to a Pushgateway. Grafana draws dashboards, Alertmanager sends alerts.
- **Events** are Kubernetes' own log about objects (`kubectl events`), kept for about an hour.
- **SLI / SLO / SLA**: what is measured / the target / the contract with consequences.
- **CNCF maturity**: sandbox → incubating → graduated. What each graduated and incubating project does:
  [CNCF projects](../cncf-projects.md).
- **OCI** defines the standard formats for images, runtimes and distribution.
