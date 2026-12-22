# 4. Why is my Pod Pending?

Exam domain: Troubleshooting, Workloads and Scheduling.

A Pod stays `Pending` while the scheduler cannot find a node for it. The scheduler always says why, in an event on
the Pod. Make four Pods that cannot be placed, each for a different reason:

```bash
kubectl create namespace walk
kubectl -n walk run too-big --image=registry.k8s.io/pause:3.10 \
  --overrides='{"spec":{"containers":[{"name":"too-big","image":"registry.k8s.io/pause:3.10","resources":{"requests":{"cpu":"64"}}}]}}'
kubectl -n walk run picky --image=registry.k8s.io/pause:3.10 --overrides='{"spec":{"nodeSelector":{"disktype":"ssd"}}}'
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: control-plane-only }
spec:
  nodeSelector: { node-role.kubernetes.io/control-plane: "" }
  containers: [{ name: c, image: registry.k8s.io/pause:3.10 }]
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data }
spec:
  storageClassName: fast
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
---
apiVersion: v1
kind: Pod
metadata: { name: needs-volume }
spec:
  containers: [{ name: c, image: registry.k8s.io/pause:3.10, volumeMounts: [{ name: d, mountPath: /data }] }]
  volumes: [{ name: d, persistentVolumeClaim: { claimName: data } }]
YAML
sleep 5
kubectl -n walk get pods -o wide
kubectl -n walk get events --field-selector reason=FailedScheduling -o custom-columns=POD:.involvedObject.name,WHY:.message
```

Read each message as a count over the nodes. `0/3 nodes are available: 1 node(s) had untolerated taint(s), 2
Insufficient cpu` means one node was ruled out by a taint and the other two by CPU. The `preemption:` part says
whether evicting lower-priority Pods would help.

| Message | Cause | Look at |
|---|---|---|
| `Insufficient cpu` or `Insufficient memory` | Requests bigger than any node has free | `kubectl describe node`, under "Allocated resources" |
| `didn't match Pod's node affinity/selector` | A `nodeSelector` or required affinity that no node's labels satisfy | `kubectl get nodes --show-labels` |
| `had untolerated taint(s)` | A taint the Pod has no toleration for | `kubectl describe node \| grep Taints` |
| `unbound immediate PersistentVolumeClaims` | The claim is not bound | `kubectl describe pvc` |

Look at what the nodes offer:

```bash
kubectl describe node kubestronaut-worker | grep -A8 'Allocated resources'
kubectl get nodes -L disktype
kubectl describe node kubestronaut-control-plane | grep Taints
kubectl -n walk describe pvc data | tail -n 3
```

Now fix each one. Most of a Pod's spec cannot be changed after it is created, so for the CPU request you replace the
Pod. A toleration is one of the few things you can add in place, and a node label fixes the selector:

```bash
kubectl -n walk get pod too-big -o yaml | sed 's/cpu: "64"/cpu: 100m/' | kubectl replace --force -f -
kubectl label node kubestronaut-worker disktype=ssd
kubectl -n walk patch pod control-plane-only --type=json \
  -p '[{"op":"add","path":"/spec/tolerations/-","value":{"key":"node-role.kubernetes.io/control-plane","operator":"Exists","effect":"NoSchedule"}}]'
```

A claim's StorageClass cannot be changed either. Delete the Pod and the claim, and create the claim again without a
class, so that it gets the default one:

```bash
kubectl -n walk delete pod needs-volume --now
kubectl -n walk delete pvc data
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data }
spec:
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
---
apiVersion: v1
kind: Pod
metadata: { name: needs-volume }
spec:
  containers: [{ name: c, image: registry.k8s.io/pause:3.10, volumeMounts: [{ name: d, mountPath: /data }] }]
  volumes: [{ name: d, persistentVolumeClaim: { claimName: data } }]
YAML
kubectl -n walk wait --for=condition=Ready pod --all --timeout=2m
kubectl -n walk get pods -o wide
```

Two more cases that look the same but have no `FailedScheduling` event at all:

```bash
kubectl -n walk run manual --image=registry.k8s.io/pause:3.10 --overrides='{"spec":{"nodeName":"kubestronaut-control-plane"}}'
kubectl -n walk run wrong-scheduler --image=registry.k8s.io/pause:3.10 --overrides='{"spec":{"schedulerName":"my-scheduler"}}'
sleep 5
kubectl -n walk get pods manual wrong-scheduler -o wide
kubectl -n walk get events --field-selector involvedObject.name=wrong-scheduler
```

`manual` runs on the control plane despite its taint: setting `nodeName` skips the scheduler completely, so neither
taints nor resources were checked. `wrong-scheduler` waits for a scheduler that does not exist, and nobody writes an
event. A Pending Pod with no events at all means that no scheduler is looking at it: check `schedulerName`, and check
that the scheduler is running with `kubectl -n kube-system get pods -l component=kube-scheduler`.

Check yourself:

1. What would you change for `0/3 nodes are available: 3 node(s) didn't match pod anti-affinity rules`?
2. How do you change a field of a Pod that cannot be edited in place?
3. A Pending Pod has no events. Which two things do you check?
4. Why is a Pod with `nodeName` set not affected by a `NoSchedule` taint?

Then practise: `./lab begin cka-09` (control where Pods run), `cka-18` (find why Pods will not start) and `cka-07`
(a broken scheduler).

Clean up:

```bash
kubectl label node kubestronaut-worker disktype-
kubectl delete namespace walk
```
