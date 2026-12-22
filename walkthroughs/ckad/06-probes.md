# 6. Liveness, readiness and startup probes

Exam domain: Application Observability and Maintenance (probes and health checks).

The kubelet runs probes against each container. Each kind of probe has a different consequence when it fails:

| Probe | When it fails | Use it for |
|---|---|---|
| liveness | The container is **restarted** | A process that hangs but does not exit |
| readiness | The Pod is **taken out of its Services**, and nothing restarts | Temporary unavailability: warming up, overloaded |
| startup | Liveness and readiness wait until it succeeds; if it never does, the container is restarted | Slow starters that a liveness probe would otherwise kill |

**Liveness.** agnhost's `liveness` mode answers `/healthz` with 200 for ten seconds, then with 500 forever:

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: hangs }
spec:
  containers:
  - name: app
    image: registry.k8s.io/e2e-test-images/agnhost:2.53
    args: [liveness]
    livenessProbe:
      httpGet: { path: /healthz, port: 8080 }
      initialDelaySeconds: 3
      periodSeconds: 3
      failureThreshold: 2
YAML
sleep 40
kubectl -n walk get pod hangs                         # RESTARTS climbs
kubectl -n walk get events --field-selector involvedObject.name=hangs | grep -E 'Unhealthy|Killing' | tail -n 3
```

**Readiness.** This Pod is ready only while `/tmp/ready` exists. A Service shows the difference:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: shy, labels: { app: shy } }
spec:
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
    readinessProbe:
      exec: { command: [cat, /tmp/ready] }
      periodSeconds: 2
YAML
kubectl -n walk create service clusterip shy --tcp=80:80
sleep 10
kubectl -n walk get pod shy                           # Running, but 0/1 ready
kubectl -n walk get endpointslices -l kubernetes.io/service-name=shy -o jsonpath='{.items[*].endpoints[*].conditions.ready}{"\n"}'
kubectl -n walk exec shy -- touch /tmp/ready
sleep 4
kubectl -n walk get pod shy                           # 1/1
kubectl -n walk exec shy -- rm /tmp/ready
sleep 8                                               # three failed checks, two seconds apart
kubectl -n walk get pod shy                           # 0/1 again, and RESTARTS is still 0
```

**Startup.** This app needs 20 seconds before it is healthy. Its liveness probe alone would kill it every time;
the startup probe gives it up to 60 seconds (30 failures, 2 seconds apart) and holds the liveness probe back until
then:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: slow-start }
spec:
  containers:
  - name: app
    image: busybox:1.37
    command: [sh, -c, 'sleep 20; touch /tmp/healthy; sleep 3600']
    startupProbe:
      exec: { command: [cat, /tmp/healthy] }
      periodSeconds: 2
      failureThreshold: 30
    livenessProbe:
      exec: { command: [cat, /tmp/healthy] }
      periodSeconds: 2
      failureThreshold: 1
YAML
sleep 10
kubectl -n walk get pod slow-start                    # 0/1, not restarted
sleep 20
kubectl -n walk get pod slow-start                    # 1/1, still no restarts
```

The four ways to probe are `httpGet` (any status from 200 to 399 is a success), `tcpSocket` (the port accepts a
connection), `exec` (the command exits 0) and `grpc`. The timing fields are the same for all: `initialDelaySeconds`,
`periodSeconds`, `timeoutSeconds`, `failureThreshold` and `successThreshold`.

Check yourself:

1. A Pod is `Running` but `0/1` ready, with no restarts. Which probe is failing, and what does it cost the users?
2. Which probe would you add for an app that sometimes deadlocks without exiting?
3. An app needs two minutes to start, and keeps being restarted. What do you add?
4. Why can a badly written liveness probe make an outage worse?

Then practise: `./lab begin ckad-02` (probes and resources).

Clean up: `kubectl delete namespace walk`
