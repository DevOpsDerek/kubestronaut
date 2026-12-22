# 12. Debug a running app

Exam domain: Application Observability and Maintenance (logs, debugging, monitoring).

An app is up but misbehaving. These are the tools, roughly in the order you reach for them:

```bash
kubectl create namespace walk
kubectl -n walk create deployment api --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --replicas=2 -- /agnhost netexec --http-port=8080
kubectl -n walk run minimal --image=registry.k8s.io/pause:3.10
kubectl -n walk run crasher --image=busybox:1.37 -- sh -c 'echo "config missing"; exit 1'
kubectl -n walk rollout status deployment/api --timeout=2m
kubectl -n walk wait --for=condition=Ready pod/minimal --timeout=2m
```

**Logs.** For a Deployment, pick one Pod by name, or read them all at once with a label selector:

```bash
kubectl -n walk logs deployment/api --tail=2                 # one of the Deployment's Pods
kubectl -n walk logs -l app=api --prefix --tail=2            # every Pod, each line marked with its source
kubectl -n walk logs -l app=api --since=10m --timestamps | tail -n 2
kubectl -n walk logs crasher                                  # what it printed before it exited
```

Add `-f` to follow, `-c NAME` to choose a container, `--all-containers` for every container and `--previous` for the
last run of a container that has restarted.

**Events and status.** `describe` shows the recent events of one object; the namespace's events tell the whole story
in time order:

```bash
kubectl -n walk describe pod crasher | grep -A3 'State:'
kubectl -n walk get events --sort-by=.lastTimestamp | tail -n 5
```

**Inside the container.** `exec` runs a command in a container that is running. Minimal images have no shell, though:

```bash
kubectl -n walk exec deployment/api -- ls /
kubectl -n walk exec minimal -- sh || echo "no shell in this image"
```

An **ephemeral container** gets around that. `kubectl debug` adds a container with the tools you choose to the running
Pod, and `--target` puts it in the same process namespace as the app, so you can see the app's processes:

```bash
kubectl -n walk debug minimal --image=busybox:1.37 --target=minimal --container=dbg -- ps
sleep 8
kubectl -n walk logs minimal -c dbg
```

In the exam you would add `-it ... -- sh` and look around interactively. Ephemeral containers cannot be removed;
they stop when their command ends, and go away with the Pod.

For a container that crashes on start, there is nothing running to attach to. Make a **copy** of the Pod with a
different command, and look inside the copy:

```bash
kubectl -n walk debug crasher --copy-to=crasher-debug --container=crasher -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/crasher-debug --timeout=2m
kubectl -n walk exec crasher-debug -- ls /etc | head -n 5
```

**From your machine.** `port-forward` connects a local port to a Pod, through the API server, without a Service or
an Ingress:

```bash
kubectl -n walk port-forward deployment/api 18080:8080 >/dev/null &
sleep 3
curl -s localhost:18080/hostname; echo
kill $!
```

**Usage.** metrics-server reports CPU and memory, per Pod and per container:

```bash
kubectl -n walk top pods --containers 2>/dev/null || echo "metrics show up about a minute after a Pod starts"
kubectl top nodes
```

Check yourself:

1. How do you read the logs of every Pod of a Deployment at once?
2. `kubectl exec ... -- sh` fails with "executable file not found". What do you use instead?
3. A container crashes the moment it starts. How do you get a shell in it to look around?
4. How do you reach a Pod's port 8080 from your laptop without creating a Service?

Then practise: `./lab begin cka-03` (a broken application), `cka-18` (find why Pods will not start) and `ckad-18`
(find the busiest and the failing Pod).

Clean up: `kubectl delete namespace walk`
