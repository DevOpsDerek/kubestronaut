# 6. Where Secret values leak

Exam domain: Minimize Microservice Vulnerabilities (manage Kubernetes Secrets), Cluster Hardening (RBAC).

A Secret is only base64 text in the API. Who can read it depends on more than `get secrets`. Follow one password
through the places it ends up.

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Secret
metadata: { name: db }
stringData: { password: hunter2 }
---
apiVersion: v1
kind: Pod
metadata: { name: app }
spec:
  nodeSelector: { kubernetes.io/hostname: kubestronaut-worker }
  terminationGracePeriodSeconds: 1
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
    env:
    - name: DB_PASSWORD
      valueFrom: { secretKeyRef: { name: db, key: password } }
    volumeMounts: [{ name: db, mountPath: /etc/db, readOnly: true }]
  volumes:
  - name: db
    secret: { secretName: db, defaultMode: 0400 }
YAML
kubectl -n walk wait --for=condition=Ready pod/app --timeout=2m
```

## 1. The `kubectl apply` annotation

Client-side `kubectl apply` stores the whole manifest you sent in an annotation, so that the next apply can work out
what you removed. You sent `stringData`, in plain text:

```bash
kubectl -n walk get secret db -o jsonpath='{.metadata.annotations.kubectl\.kubernetes\.io/last-applied-configuration}'; echo
```

Anyone who can read the Secret's metadata now reads the password without decoding anything. Remove the annotation,
and create Secrets with `kubectl create secret` or with server-side apply, which keeps no such copy:

```bash
kubectl -n walk annotate secret db kubectl.kubernetes.io/last-applied-configuration-
kubectl -n walk create secret generic api --from-literal=token=abc123 --dry-run=client -o yaml |
  kubectl -n walk apply --server-side -f -
kubectl -n walk get secret api -o jsonpath='{.metadata.annotations}'; echo "(no annotations)"
```

## 2. Environment variables

`kubectl describe` hides the value, but anyone who can `exec` sees it, and so does every child process, crash report
and debug dump that prints the environment:

```bash
kubectl -n walk describe pod app | grep DB_PASSWORD
kubectl -n walk exec app -- env | grep DB_PASSWORD
```

On the node it is worse: the value is in the container's runtime config and in `/proc`, readable by root without any
Kubernetes permission.

```bash
# on the node: ./lab node kubestronaut-worker
POD=$(crictl pods --name app --namespace walk -q)
CID=$(crictl ps --pod "$POD" -q)
crictl inspect "$CID" | jq -c '.info.config.envs[] | select(.key == "DB_PASSWORD")'
PID=$(crictl inspect "$CID" | jq -r .info.pid)
tr '\0' '\n' < "/proc/$PID/environ" | grep DB_PASSWORD
```

## 3. Files are better

A Secret volume is a `tmpfs` (in memory, never written to the node's disk), with the file mode you choose, and it is
updated when the Secret changes. It does not stop someone who can `exec`, but it does not spread to child processes or
the runtime config:

```bash
kubectl -n walk exec app -- sh -c 'mount | grep /etc/db; ls -l /etc/db/..data/'
kubectl -n walk exec app -- cat /etc/db/password; echo
```

## 4. Permissions that read Secrets without `get`

`list` (and `watch`) return the full objects, values included:

```bash
kubectl -n walk create role secret-lister --verb=list --resource=secrets
kubectl -n walk create rolebinding auditor --role=secret-lister --user=auditor
sleep 2
kubectl -n walk get secret db --as=auditor || echo "get is forbidden"
kubectl -n walk get secrets --as=auditor -o jsonpath='{.items[?(@.metadata.name=="db")].data.password}' | base64 -d; echo
```

And anyone who can **create Pods** in a namespace can mount any Secret in it and print it:

```bash
kubectl -n walk create role pod-maker --verb=create,get --resource=pods,pods/log
kubectl -n walk create rolebinding dev --role=pod-maker --user=dev
sleep 2
kubectl -n walk auth can-i get secrets --as=dev
kubectl -n walk run steal --as=dev --image=busybox:1.37 --restart=Never --overrides='
{"spec":{"volumes":[{"name":"s","secret":{"secretName":"db"}}],
 "containers":[{"name":"steal","image":"busybox:1.37","command":["cat","/s/password"],
 "volumeMounts":[{"name":"s","mountPath":"/s"}]}]}}'
kubectl -n walk wait --for=jsonpath='{.status.phase}'=Succeeded pod/steal --timeout=1m
kubectl -n walk logs steal --as=dev; echo
```

So `create pods` (and `create deployments`, `jobs`, and so on) is as good as `get secrets` in that namespace. Keep
Secrets that only one app needs in a namespace where only that app's deployers can create Pods.

## 5. etcd

Without encryption at rest the value is plain in etcd, and in every etcd backup: KCSA walkthrough 6 shows it, and lab
`cks-04` turns encryption on.

| Where it leaks | Who sees it | What to do |
| --- | --- | --- |
| `last-applied-configuration` | anyone who can read the Secret | `kubectl create secret`, or `apply --server-side` |
| environment variables | `exec`, child processes, root on the node | mount as files, `defaultMode: 0400` |
| `list` / `watch` on secrets | the role's users | grant `get` on named Secrets (`resourceNames`) |
| `create pods` in the namespace | the role's users | separate namespaces for sensitive apps |
| etcd and its backups | anyone with the data files | encryption at rest; protect backups |

Check yourself:

1. Why is `kubectl apply` of a Secret with `stringData` worse than `kubectl create secret`?
2. A user has `list` but not `get` on secrets. Can they read the values?
3. Why does `create pods` in a namespace give access to every Secret there?
4. On a node, which two places show a container's environment variables?

Then practise: `./lab begin cks-14` (Secrets as files) and `./lab begin cks-04` (encryption at rest, local only).

Clean up: `kubectl delete namespace walk`
