# Walkthroughs

Short, guided looks at a real cluster: for KCNA and KCSA, where they make the theory concrete, and for CKNE,
where watching the network work is the fastest way to understand it. They are not graded: you run the commands, read
the output and answer the questions at the end of each one in your head. Each takes about 10 minutes and uses only
`kubectl`, so it works on the local cluster and on AKS.

```bash
./lab up local          # or: ./lab up aks
./lab walk kcna         # prints the next walkthrough you have not read, and marks it read
./lab walk kcna list    # all of them, with the ones you have read ticked
./lab walk kcna 3       # a particular one
./lab shell             # run the commands in here
```

Everything a walkthrough creates goes in the namespace `walk`, and each ends with the command that deletes it.

| Exam | Walkthroughs |
|---|---|
| KCNA | Control plane, Pod lifecycle, Deployments, Services and DNS, scheduling, configuration and storage, autoscaling, RBAC |
| KCSA | Pod Security, network policy, risky RBAC, ServiceAccount tokens, security context, Secrets at rest, finding risky workloads, metadata and egress |
| CKNE | From Service name to Pod, DNS, watching policy drops in Hubble, Gateway API routing and canaries |

The CKNE walkthroughs also run Cilium's own tools (`cilium-dbg`, `hubble`) through `kubectl exec` into the
Cilium agent, so they need a cluster that runs Cilium, which both lab targets do.
