# 2. How Pods find each other by name

Exam domain: Service networking and DNS.

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27 --replicas=2
kubectl -n walk expose deployment web --port=80
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
kubectl -n walk exec client -- cat /etc/resolv.conf
```

The `nameserver` is the ClusterIP of the `kube-dns` Service. The `search` list and `ndots:5` decide how short names
are expanded:

```bash
kubectl -n kube-system get svc kube-dns
kubectl -n walk exec client -- nslookup web                           # short name: works inside the namespace
kubectl -n walk exec client -- nslookup web.walk                      # works from any namespace
kubectl -n walk exec client -- nslookup web.walk.svc.cluster.local.   # fully qualified: no search list at all
```

busybox's `nslookup` prints a `can't find ... NXDOMAIN` line for each search domain that did not match, and a
`Name:` line for the one that did. Those failed tries are exactly the extra queries that `ndots:5` causes; the
fully qualified name, ending in a dot, has none.

A headless Service returns the Pod IPs themselves instead of one virtual IP:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata: { name: web-direct }
spec:
  clusterIP: None
  selector: { app: web }
  ports: [{ port: 80 }]
YAML
sleep 5
kubectl -n walk exec client -- nslookup web-direct                    # two addresses, one per Pod
kubectl -n walk get pods -l app=web -o wide
```

CoreDNS is configured by its Corefile. Read it, and find the `kubernetes` plugin (cluster names) and `forward`
(everything else):

```bash
kubectl -n kube-system get configmap coredns -o jsonpath='{.data.Corefile}'
kubectl -n kube-system get pods -l k8s-app=kube-dns -o wide
```

Check yourself:

1. With `ndots:5`, how many lookups might `api.example.com` cause before the real one? How do you avoid them?
2. What is the difference between NXDOMAIN and a timeout, and what does each suggest?
3. You added a default-deny egress policy and every name lookup now fails. Which rule is missing?

Then practise: `./lab begin ckne-02` (customize CoreDNS), `./lab begin ckne-15` (stable DNS names for StatefulSet
Pods) and `./lab begin ckne-19` (a failing DNS lookup in Hubble).

Clean up: `kubectl delete namespace walk`
