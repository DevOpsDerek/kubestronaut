# 4. Rolling updates and rollbacks

Exam domain: Application Deployment (rolling updates, rollbacks).

A Deployment never changes its Pods in place. Each change to the Pod template makes a new ReplicaSet, and the
Deployment moves Pods from the old ReplicaSet to the new one, a few at a time. The old ReplicaSet is kept, scaled to
zero, and that is what makes a rollback instant.

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27 --replicas=4
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk annotate deployment web kubernetes.io/change-cause="v1: nginx"
kubectl -n walk get deployment web -o jsonpath='{.spec.strategy}{"\n"}'
```

The default strategy is `RollingUpdate` with `maxSurge: 25%` (how many extra Pods may exist during the update) and
`maxUnavailable: 25%` (how many may be missing). With 4 replicas that is one of each. Release a new version:

```bash
kubectl -n walk set image deployment/web nginx=traefik/whoami:v1.11
kubectl -n walk annotate deployment web kubernetes.io/change-cause="v2: whoami" --overwrite
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk get replicasets               # the old one is still there, with 0 replicas
kubectl -n walk rollout history deployment/web
```

The `change-cause` annotation is what `rollout history` shows for each revision; without it the column says
`<none>`. (`--record` used to set it, and is gone.)

Now a bad release, with an image that does not exist:

<!-- test: allow "timed out waiting for the condition" -->
```bash
kubectl -n walk set image deployment/web nginx=nginx:does-not-exist
kubectl -n walk annotate deployment web kubernetes.io/change-cause="v3: broken" --overwrite
kubectl -n walk rollout status deployment/web --timeout=20s   # gives up: timed out waiting for the condition
kubectl -n walk get pods                      # three old Pods still serving, two new ones failing to pull
```

The rollout stops by itself: `maxUnavailable` lets it remove only one old Pod until new ones become ready, and they
never do. Users still reach the three old Pods. Go back:

```bash
kubectl -n walk rollout undo deployment/web
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk rollout history deployment/web   # revision 2 came back as revision 4
kubectl -n walk rollout undo deployment/web --to-revision=1
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

To make several changes in one rollout, pause the Deployment first, so that each change does not start a rollout
of its own:

```bash
kubectl -n walk rollout pause deployment/web
kubectl -n walk set image deployment/web nginx=traefik/whoami:v1.11
kubectl -n walk set resources deployment web --requests=cpu=20m,memory=16Mi
kubectl -n walk annotate deployment web kubernetes.io/change-cause="v4: whoami with requests" --overwrite
kubectl -n walk rollout resume deployment/web
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk rollout history deployment/web | tail -n 2   # one new revision for both changes
```

Tune the speed with the strategy. `maxUnavailable: 0` with `maxSurge: 1` never drops below full capacity.
`type: Recreate` stops every old Pod before starting new ones, which means downtime, but is needed when two versions
cannot run at the same time:

```bash
kubectl -n walk patch deployment web -p '{"spec":{"strategy":{"rollingUpdate":{"maxSurge":1,"maxUnavailable":0}}}}'
kubectl -n walk get deployment web -o jsonpath='{.spec.strategy}{"\n"}'
```

Check yourself:

1. Where does `rollout undo` get the previous version from?
2. With 10 replicas, `maxSurge: 2` and `maxUnavailable: 0`, how many Pods can exist during an update?
3. A rollout is stuck. Which command shows that, and which two get you out?
4. When would you choose `Recreate` over `RollingUpdate`?

Then practise: `./lab begin ckad-02` (probes and resources, which a rollout applies) and `cka-11` (roll back a failed
release).

Clean up: `kubectl delete namespace walk`
