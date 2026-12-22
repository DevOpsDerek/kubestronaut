# 10. From a suspicious process to its Pod, and what to do next

Exam domain: Monitoring, Logging and Runtime Security (threat detection, investigation, immutable containers).

**Local cluster:** `./lab node <name>` opens a shell on a node. **AKS:** `kubectl debug node/<name> -it
--image=busybox:1.37`, then `chroot /host`.

Alerts and `top` on a node show **processes**, not Pods. You have to work back from a process ID to the container, the
Pod and the workload that owns it. Set the scene: three apps, one of them running a miner (in the exam it is already
there).

```bash
kubectl create namespace walk
kubectl -n walk create deployment api --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- /agnhost netexec
kubectl -n walk create deployment web --image=nginx:1.27
kubectl -n walk apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: reports, labels: { app: reports } }
spec:
  selector: { matchLabels: { app: reports } }
  template:
    metadata: { labels: { app: reports } }
    spec:
      nodeName: kubestronaut-worker      # only to make this walkthrough predictable
      terminationGracePeriodSeconds: 1
      containers:
      - name: busybox
        image: busybox:1.37
        command: [sh, -c, 'printf "#!/bin/sh\nwhile :; do sleep 5; done\n" > /tmp/minerd && chmod +x /tmp/minerd && exec /tmp/minerd']
YAML
kubectl -n walk wait --for=condition=Available deployment --all --timeout=2m
```

## On the node: process, container, Pod

```bash
# on the node: ./lab node kubestronaut-worker
ps -eo pid,user,comm,args | grep -v grep | grep -E 'COMMAND|minerd'
P=$(pgrep -x minerd | head -n 1)       # -x: exact name; check each PID if there are several
cat "/proc/$P/cgroup"
```

The cgroup path holds the Pod's UID (`pod<uid>.slice`) and the container ID (`cri-containerd-<id>.scope`). Give the
container ID to `crictl`, which prints the Pod and namespace:

```bash
# on the node: ./lab node kubestronaut-worker
P=$(pgrep -x minerd | head -n 1)
CID=$(grep -o 'cri-containerd-[0-9a-f]*' "/proc/$P/cgroup" | cut -d- -f3)
crictl ps --id "$CID"
crictl inspect "$CID" | jq '.status.labels'
```

`/proc/<PID>` tells you more about the process itself, without entering the container:

```bash
# on the node: ./lab node kubestronaut-worker
P=$(pgrep -x minerd | head -n 1)
tr '\0' ' ' < "/proc/$P/cmdline"; echo     # the full command line
ls -l "/proc/$P/exe" "/proc/$P/cwd"        # the program, and its working directory
ls -l "/proc/$P/root/tmp/"                 # the container's own files, seen from the node
cat "/proc/$P/root/tmp/minerd"
```

Other ways in, when you start from something else:

| You know | Command on the node |
| --- | --- |
| a port | `ss -tlnp \| grep :<port>` gives the PID |
| a file it wrote | `find /proc/*/root/<path> 2>/dev/null` or `lsof <file>` |
| the Pod name | `crictl pods --name <pod>`, then `crictl ps --pod <pod-id>` |
| the container ID | `crictl inspect <id> \| jq .info.pid` gives the PID |

## Back in the cluster: who owns it

```bash
POD=$(kubectl -n walk get pods -l app=reports -o jsonpath='{.items[0].metadata.name}')
RS=$(kubectl -n walk get pod "$POD" -o jsonpath='{.metadata.ownerReferences[0].name}')
echo "Pod $POD is owned by ReplicaSet $RS"
kubectl -n walk get replicaset "$RS" -o jsonpath='{.metadata.ownerReferences[0].kind}/{.metadata.ownerReferences[0].name}{"\n"}'
```

## Respond: contain, keep evidence, stop it

Cut the Pod off the network first, so it can do no more harm while you look:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: quarantine-reports }
spec:
  podSelector: { matchLabels: { app: reports } }
  policyTypes: [Ingress, Egress]
YAML
```

Save what you will want later: the Pod's spec, its logs, and the file it dropped. Then stop the workload. Scaling to
zero keeps the Deployment for the investigation; deleting the Pod alone would only start a new one.

```bash
kubectl -n walk get pod "$POD" -o yaml > evidence-pod.yaml
kubectl -n walk logs "$POD" > evidence-logs.txt
kubectl -n walk cp "$POD:/tmp/minerd" evidence-minerd
ls -l evidence-*
kubectl -n walk scale deployment reports --replicas=0
kubectl -n walk wait --for=delete pod -l app=reports --timeout=1m
```

## Make containers immutable

The miner could only start because the container could write a new program to its own file system. With
`readOnlyRootFilesystem: true` it cannot:

```bash
kubectl -n walk patch deployment reports -p '
spec:
  replicas: 1
  template:
    spec:
      containers:
      - name: busybox
        securityContext: { readOnlyRootFilesystem: true }
'
sleep 10
kubectl -n walk logs deployment/reports
```

An app that needs to write somewhere gets an `emptyDir` volume at that one path, such as `/tmp` or `/var/cache`.
Images with no shell and no package manager (distroless) go further: an attacker who gets in has no tools.

## Detect it as it happens

In the exam, Falco may be installed on the nodes. It watches system calls and writes an alert when a rule matches.
Rules you add go in `/etc/falco/falco_rules.local.yaml` (it is read after the default rules, so it can override them):

```text
- rule: Miner started in a container
  desc: a known miner process name started in a container
  condition: spawned_process and container and proc.name in (minerd, xmrig)
  output: "miner started (time=%evt.time user=%user.name pod=%k8s.pod.name ns=%k8s.ns.name container=%container.id cmd=%proc.cmdline)"
  priority: CRITICAL

systemctl restart falco          # after a rule change
journalctl -u falco -f           # the alerts (or /var/log/syslog, depending on the install)
```

Exam tasks often ask you to change a rule's `output` to a given format, or to find which container triggered an alert.
`%container.id` in an alert is the same ID that `crictl ps --id` takes.

Check yourself:

1. Which file under `/proc/<PID>` tells you the container ID and the Pod UID?
2. You have a container ID. Which command prints the Pod's name and namespace?
3. Why scale the Deployment to zero instead of deleting the Pod?
4. Which securityContext setting stops a container writing a new program to its own file system?

Then practise: `./lab begin cks-15` (find a miner), `./lab begin cks-16` (investigate an audit log) and
`./lab begin cks-12` (sandbox untrusted workloads).

Clean up: `kubectl delete namespace walk`, and delete the `evidence-*` files.
