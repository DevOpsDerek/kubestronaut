# Walkthroughs

Short, guided tours of a real cluster, one idea at a time. You run the commands, read the output and answer the
questions at the end of each one in your head. They are not graded; the [exercises](../exercises/README.md) are.

- For **KCNA and KCSA** they make the theory concrete, and give you a head start on the hands-on exams.
- For the **hands-on exams** they show each skill working step by step, with the commands the exam expects. A good
  rhythm is to read the walkthrough for a topic, then do the exercises it lists at the end.

```bash
./lab up local          # or: ./lab up aks
./lab walk cka          # prints the next walkthrough you have not read, and marks it read
./lab walk cka list     # all of them, with the ones you have read ticked
./lab walk cka 3        # a particular one
./lab shell             # run the commands in here
```

Everything a walkthrough creates goes in the namespace `walk`, and each ends with the commands that remove it. Most
take 10 to 15 minutes.

**Commands on a node.** A block whose first line is `# on the node: ./lab node <name>` runs on that node, not on your
machine. On the local cluster, open a shell there with that command, run the block and type `exit`. On AKS, use
`kubectl debug node/<name> -it --image=busybox:1.37` and then `chroot /host`. Walkthroughs that change files on a node
or touch the control plane say so at the top, and work only on the local cluster, where you can see the control plane.

| Exam | Walkthroughs |
|---|---|
| KCNA | Control plane, Pod lifecycle, Deployments, Services and DNS, scheduling, configuration and storage, autoscaling, RBAC, containers as Linux processes, logs, metrics and events, desired state in Git and GitOps |
| KCSA | Pod Security, network policy, risky RBAC, ServiceAccount tokens, security context, Secrets at rest, finding risky workloads, metadata and egress, how the cluster components protect each other, admission control, CIS benchmark, frameworks and STRIDE |
| CKA | Inside a node, etcd backup and restore, node maintenance and upgrades, why a Pod is Pending, why a Pod is not running, a Service that does not answer, storage, users and RBAC, Kustomize and Helm, extension points (CRI, CNI, CSI, CRDs), building a cluster with kubeadm, upgrading it, a highly available control plane |
| CKAD | Write YAML fast, init containers and sidecars, Jobs and CronJobs, rolling updates and rollbacks, blue/green and canary, probes, ConfigMaps, Secrets and the downward API, requests, limits and quotas, an app that calls the API, network policies, Services and Ingress, debugging a running app |
| CKS | The API server and kubelet seen from a Pod, CIS benchmark with kube-bench, node footprint and binary checksums, rolling out Pod Security, seccomp and AppArmor, where Secrets leak, digests, scans and SBOMs, ValidatingAdmissionPolicy, audit logging, from a process to its Pod, TLS for Ingress and between Pods |
| CKNE | From Service name to Pod, DNS, watching policy drops in Hubble, Gateway API routing and canaries, identities and HTTP-aware policy, how a packet crosses nodes and leaves the cluster, client source IPs and traffic policies, egress by DNS name, announcing Pod and Service addresses to a router with BGP |

Some topics belong to more than one exam. CKAD candidates should also read `./lab walk cka 9` (Kustomize and Helm)
and `./lab walk kcsa 5` (security context). CKS candidates should read the KCSA walkthroughs first: the CKS ones build
on them, and on `./lab walk cka 8` (users and RBAC).

CKA walkthroughs 11 and 12 run on the kubeadm practice nodes (`./lab kubeadm`): containers on your machine, beside
the lab cluster, so they need Docker and internet access whichever target you use.

CKS walkthroughs 2 and 9 work only on the local cluster: they change the control plane, and 9 restarts the API server
twice. KCSA walkthrough 9 changes nothing, but it reads the control plane, so it also needs the local cluster. The
others name the local nodes (`kubestronaut-worker`); on AKS, use one of your own node names and reach the node with
`kubectl debug node`.

The CKNE walkthroughs also run Cilium's own tools (`cilium-dbg`, `hubble`) through `kubectl exec` into the
Cilium agent, so they need a cluster that runs Cilium, which both lab targets do.
