# 5. Blue/green and canary releases with plain Deployments

Exam domain: Application Deployment (deployment strategies such as blue/green and canary).

A Service sends traffic to every ready Pod whose labels match its selector. That is all you need for both strategies:

- **blue/green**: run the new version beside the old one, then switch the Service's selector to it in one step;
- **canary**: run a few Pods of the new version under the same selector, so they get a share of the traffic.

Two versions that are easy to tell apart: nginx answers with a "Welcome to nginx" page, whoami with "Hostname: ...".

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web-blue }
spec:
  replicas: 2
  selector: { matchLabels: { app: web, version: blue } }
  template:
    metadata: { labels: { app: web, version: blue } }
    spec: { containers: [{ name: web, image: nginx:1.27 }] }
---
apiVersion: v1
kind: Service
metadata: { name: web }
spec:
  selector: { app: web, version: blue }
  ports: [{ port: 80 }]
YAML
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk rollout status deployment/web-blue --timeout=2m
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
kubectl -n walk exec client -- wget -qO- -T 3 http://web | grep -m 1 -o 'Welcome to nginx'
```

**Blue/green.** Start green, wait until it is ready, then switch:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web-green }
spec:
  replicas: 2
  selector: { matchLabels: { app: web, version: green } }
  template:
    metadata: { labels: { app: web, version: green } }
    spec: { containers: [{ name: web, image: traefik/whoami:v1.11 }] }
YAML
kubectl -n walk rollout status deployment/web-green --timeout=2m
kubectl -n walk patch service web -p '{"spec":{"selector":{"version":"green"}}}'
sleep 3                                       # let the change reach every node
kubectl -n walk get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{.items[*].endpoints[*].addresses}{"\n"}'
kubectl -n walk exec client -- wget -qO- -T 3 http://web | grep Hostname
```

Every request now goes to green, and blue keeps running untouched: switching back is the same `patch` with
`"version":"blue"`. When you are sure, delete blue. `kubectl create deployment` labels everything `app: <name>`, so
for these two Deployments the labels must be written by hand, as above.

**Canary.** Send about a fifth of the traffic to the new version. Point the Service at the label both versions share,
and choose the replica counts: 4 stable Pods and 1 canary Pod give the canary roughly 1 request in 5.

```bash
kubectl -n walk scale deployment web-blue --replicas=4
kubectl -n walk scale deployment web-green --replicas=1
kubectl -n walk rollout status deployment/web-blue --timeout=2m
kubectl -n walk patch service web --type=json -p '[{"op":"replace","path":"/spec/selector","value":{"app":"web"}}]'
sleep 3
kubectl -n walk exec client -- sh -c \
  'for i in $(seq 1 40); do wget -qO- -T 3 http://web | grep -q Hostname && echo canary || echo stable; done | sort | uniq -c'
```

You should see roughly 32 stable and 8 canary. The share is only as fine as the replica counts: for 1% you would need
99 stable Pods. Finer control needs a Gateway API `HTTPRoute` with weights, or a service mesh.

Note the `--type=json` patch: a normal patch merges maps, so it could add keys to the selector but not remove
`version`. The two Deployments must never share a selector either. If both selected `app: web`, each would treat
the other's Pods as its own and scale them away.

Check yourself:

1. How do you switch all traffic from blue to green in one step, and back again?
2. What decides the share of traffic a canary gets?
3. Why must each Deployment's selector include its version label?
4. Why does a strategic merge patch not remove a key from a Service's selector?

Then practise: `./lab begin ckad-08` (blue/green switch) and `ckad-03` (canary with plain Deployments).

Clean up: `kubectl delete namespace walk`
