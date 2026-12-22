# 2. Init containers and sidecars

Exam domain: Application Design and Build (multi-container Pod design patterns, ephemeral volumes).

The containers of one Pod share its network (they reach each other on `localhost`) and can share volumes. Two
patterns use that:

- an **init container** runs to completion before the app starts, to prepare something;
- a **sidecar** runs beside the app for the Pod's whole life, to help it. Since Kubernetes 1.33, a "native" sidecar
  is an init container with `restartPolicy: Always`: it starts before the app and keeps running.

Build a web server whose page is written by an init container, and whose access log is shipped by a sidecar:

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: web }
spec:
  initContainers:
  - name: build-page
    image: busybox:1.37
    command: [sh, -c, 'echo "<h1>built at $(date)</h1>" > /html/index.html; sleep 5']
    volumeMounts: [{ name: html, mountPath: /html }]
  - name: log-shipper
    image: busybox:1.37
    restartPolicy: Always
    command: [sh, -c, 'touch /logs/access.log; tail -F /logs/access.log']
    volumeMounts: [{ name: logs, mountPath: /logs }]
  containers:
  - name: nginx
    image: nginx:1.27
    volumeMounts:
    - { name: html, mountPath: /usr/share/nginx/html }
    - { name: logs, mountPath: /var/log/nginx }
  volumes:
  - { name: html, emptyDir: {} }
  - { name: logs, emptyDir: {} }
YAML
kubectl -n walk get pod web            # Init:0/2 for a few seconds
kubectl -n walk wait --for=condition=Ready pod/web --timeout=2m
kubectl -n walk get pod web            # READY 2/2: nginx and the sidecar
```

The init containers ran in order: `build-page` had to finish before `log-shipper` started, and nginx started last.
Use the shared network and the shared volumes:

```bash
kubectl -n walk exec web -c log-shipper -- wget -qO- http://localhost/      # the page build-page wrote
sleep 2
kubectl -n walk logs web -c log-shipper                                     # nginx's access log, shipped
kubectl -n walk get pod web -o jsonpath='{range .status.initContainerStatuses[*]}{.name}: {.state}{"\n"}{end}'
```

`emptyDir` volumes live exactly as long as the Pod, which is what you want for files that containers pass to each
other. Use `-c` to choose a container for `logs` and `exec`; without it, kubectl picks the default container.

A common use of an init container is to wait for something the app needs:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: app }
spec:
  initContainers:
  - name: wait-for-db
    image: busybox:1.37
    command: [sh, -c, 'until nslookup db.walk.svc.cluster.local; do echo waiting for db; sleep 2; done']
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
YAML
sleep 10
kubectl -n walk get pod app                         # Init:0/1, and it stays there
kubectl -n walk logs app -c wait-for-db --tail=2
kubectl -n walk create service clusterip db --tcp=5432:5432
kubectl -n walk wait --for=condition=Ready pod/app --timeout=1m
```

The full name matters: busybox's `nslookup` exits with an error for a short name such as `db` even when one of the
search domains finds it, so the loop would never end. If an init container fails, the kubelet restarts it (the
status shows `Init:Error` or `Init:CrashLoopBackOff`) and the app containers never start.

Why the native form matters: the kubelet stops a native sidecar after the app containers finish, so a Job whose Pod
has one still completes. A helper written the old way, as a second entry under `containers`, keeps running and the
Job never finishes.

Check yourself:

1. Two init containers are listed. When does the second one start?
2. What makes an init container a sidecar, and how does its life differ from an ordinary init container's?
3. How do two containers in one Pod pass files to each other?
4. A Pod shows `Init:0/1` for minutes. Which command shows you why?

Then practise: `./lab begin ckad-01` (native sidecar) and `ckad-11` (prepare content with an init container).

Clean up: `kubectl delete namespace walk`
