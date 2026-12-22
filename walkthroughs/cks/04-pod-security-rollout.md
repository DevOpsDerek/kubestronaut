# 4. Roll out Pod Security Admission without breaking apps

Exam domain: Minimize Microservice Vulnerabilities (Pod Security Standards, security contexts).

KCSA walkthrough 1 shows the three levels and modes. This one is the job you do on a real cluster: find what would
break, fix the workloads, then enforce.

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: node-agent }
spec:
  selector: { matchLabels: { app: node-agent } }
  template:
    metadata: { labels: { app: node-agent } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: agent
        image: busybox:1.37
        command: [sleep, "3600"]
        securityContext: { privileged: true }
        volumeMounts: [{ name: host, mountPath: /host, readOnly: true }]
      volumes: [{ name: host, hostPath: { path: / } }]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: api }
spec:
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
      - name: api
        image: registry.k8s.io/e2e-test-images/agnhost:2.53
        args: [netexec, --http-port=8080]
YAML
kubectl -n walk wait --for=condition=Available deployment --all --timeout=2m
```

## Ask before you enforce

A **server-side dry run** of the namespace label makes the API server check every running Pod against the new level
and print the ones that would be rejected. Nothing changes.

```bash
kubectl label --dry-run=server --overwrite namespace walk pod-security.kubernetes.io/enforce=baseline
kubectl label --dry-run=server --overwrite namespace walk pod-security.kubernetes.io/enforce=restricted
```

`node-agent` breaks Baseline (privileged, a `hostPath` volume); `api` passes Baseline but breaks Restricted. The same
dry run over every namespace shows where a cluster-wide default would hurt:

```bash
kubectl label --dry-run=server --overwrite namespace --all pod-security.kubernetes.io/enforce=baseline 2>&1 |
  grep 'violate the new'
```

`kube-system` and the CNI's namespaces run privileged Pods on purpose. They stay `privileged`.

## Warn and audit first

Enforce the level that passes today, and warn and audit at the level you want:

```bash
kubectl label namespace walk --overwrite \
  pod-security.kubernetes.io/enforce=baseline pod-security.kubernetes.io/enforce-version=v1.37 \
  pod-security.kubernetes.io/warn=restricted pod-security.kubernetes.io/audit=restricted
kubectl get namespace walk --show-labels
```

The running `node-agent` Pod is not touched: admission checks Pods when they are created. The next rollout is a
different story:

```bash
kubectl -n walk rollout restart deployment node-agent
sleep 5
kubectl -n walk get replicasets -l app=node-agent       # the new ReplicaSet has no Pods
kubectl -n walk events --types=Warning | grep -m 1 forbidden
kubectl -n walk get deployment node-agent -o jsonpath='{.status.conditions[?(@.type=="ReplicaFailure")].message}{"\n"}'
```

The new ReplicaSet cannot create its Pod, and the old Pod keeps running. `kubectl apply` on a Deployment always
succeeds: the rejection is in the ReplicaSet's events and in the Deployment's `ReplicaFailure` condition. (With two
ReplicaSets, `kubectl describe replicaset -l app=node-agent` leaves the events out, so read them with
`kubectl events`.) A node agent that really needs the host belongs in a namespace
labelled `enforce=privileged` that only admins deploy to (as a DaemonSet). Here, remove it:

```bash
kubectl -n walk delete deployment node-agent
kubectl -n walk wait --for=delete pod -l app=node-agent --timeout=1m
```

## Make the app meet Restricted

Restricted asks for five things in a plain container: run as non-root, `RuntimeDefault` (or `Localhost`) seccomp, no
privilege escalation, drop `ALL` capabilities, and no host namespaces, ports or volumes. `kubectl patch` takes YAML:

```bash
kubectl -n walk patch deployment api -p '
spec:
  template:
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 10001
        seccompProfile: { type: RuntimeDefault }
      containers:
      - name: api
        securityContext:
          allowPrivilegeEscalation: false
          capabilities: { drop: [ALL] }
'
kubectl -n walk rollout status deployment api --timeout=2m
```

No warning this time. Pods that are still shutting down count in the next check, so wait for them, then check
again and enforce:

```bash
while kubectl -n walk get pods | grep -q Terminating; do sleep 2; done
kubectl label --dry-run=server --overwrite namespace walk pod-security.kubernetes.io/enforce=restricted
kubectl label --overwrite namespace walk pod-security.kubernetes.io/enforce=restricted
kubectl -n walk run test --image=busybox:1.37 -- sleep 60 || echo "rejected, as it should be"
```

## Cluster-wide defaults and exemptions

Namespace labels win, but the API server can set defaults for unlabelled namespaces and exempt users, namespaces or
RuntimeClasses, in the file named by `--admission-control-config-file`:

```text
apiVersion: apiserver.config.k8s.io/v1
kind: AdmissionConfiguration
plugins:
- name: PodSecurity
  configuration:
    apiVersion: pod-security.admission.config.k8s.io/v1
    kind: PodSecurityConfiguration
    defaults: { enforce: baseline, enforce-version: latest, warn: restricted, warn-version: latest,
                audit: restricted, audit-version: latest }
    exemptions: { usernames: [], runtimeClasses: [], namespaces: [kube-system] }
```

`audit` writes `pod-security.kubernetes.io/audit-violations` annotations into the audit log, so it only helps when
audit logging is on (walkthrough 9).

Check yourself:

1. How do you list the running Pods that would break before enforcing a level, without changing anything?
2. You enforce `baseline` in a namespace that runs a privileged Pod. What happens to that Pod now, and at its next
   rollout? Where do you see the error?
3. Name the settings a simple container needs to pass Restricted.
4. Why pin `enforce-version` instead of using `latest`?

Then practise: `./lab begin cks-01` (Pod Security Standards) and `./lab begin cks-09` (find risky workloads).

Clean up: `kubectl delete namespace walk`
