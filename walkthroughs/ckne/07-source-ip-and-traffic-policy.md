# 7. Client source IPs, traffic policies and session affinity

Exam domain: Service networking (NodePort and LoadBalancer Services, traffic policies, session affinity).

**Local cluster** for the first part, which needs a client outside the cluster: a throwaway container on the `kind`
Docker network plays that role. On AKS, use a `LoadBalancer` Service and `curl` its external IP from your machine;
the behaviour is the same.

One Pod, on `kubestronaut-worker` only, that answers with the address the request came from:

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: echo }
spec:
  replicas: 1
  selector: { matchLabels: { app: echo } }
  template:
    metadata: { labels: { app: echo } }
    spec:
      nodeName: kubestronaut-worker
      containers:
      - name: agnhost
        image: registry.k8s.io/e2e-test-images/agnhost:2.53
        args: [netexec, --http-port=8080]          # /clientip returns the caller's address
---
apiVersion: v1
kind: Service
metadata: { name: echo }
spec:
  type: NodePort
  selector: { app: echo }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n walk rollout status deployment echo --timeout=2m
NP=$(kubectl -n walk get service echo -o jsonpath='{.spec.ports[0].nodePort}')
W1=$(kubectl get node kubestronaut-worker -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
W2=$(kubectl get node kubestronaut-worker2 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
echo "NodePort $NP on $W1 (has the Pod) and $W2 (no Pod)"
```

## `externalTrafficPolicy: Cluster` (the default)

A NodePort is open on **every** node. Call it on both workers from outside the cluster:

```bash
outside() {
  docker run --rm --network kind curlimages/curl:8.17.0 sh -c "
    echo 'client address:            ' \$(hostname -i)
    echo 'via worker  (has the Pod): ' \$(curl -s -m 3 http://$W1:$NP/clientip || echo failed)
    echo 'via worker2 (no Pod):      ' \$(curl -s -m 3 http://$W2:$NP/clientip || echo failed)"
}
outside
```

Through `kubestronaut-worker` the Pod sees the real client address. Through `kubestronaut-worker2`, the node had to
forward the request to the other node, and replaced the source address with its own (source NAT) so that the reply
comes back the same way. The Pod sees a node address, not the client's.

## `externalTrafficPolicy: Local`

```bash
kubectl -n walk patch service echo -p '{"spec":{"externalTrafficPolicy":"Local"}}'
sleep 3
outside
```

Now a node only sends external traffic to Pods **on that node**: the client address is kept, there is no extra hop,
and a node without a Pod refuses the connection. That is why `Local` needs a load balancer that checks each node.
For `type: LoadBalancer` with `Local`, Kubernetes opens a `healthCheckNodePort` on every node, which answers only on
nodes that have a ready Pod; cloud load balancers probe it and skip the others. Load is shared per node, not per Pod,
so it can be uneven.

| | `Cluster` | `Local` |
| --- | --- | --- |
| client source IP | lost when the request crosses nodes | kept |
| nodes without a Pod | forward to another node | refuse |
| load spread | even across Pods | per node |

## `internalTrafficPolicy: Local`

The same idea for traffic from inside the cluster, to the ClusterIP: only Pods on the caller's own node are used.

```bash
kubectl -n walk run on-worker --image=busybox:1.37 --overrides='{"spec":{"nodeName":"kubestronaut-worker"}}' -- sleep 3600
kubectl -n walk run on-worker2 --image=busybox:1.37 --overrides='{"spec":{"nodeName":"kubestronaut-worker2"}}' -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/on-worker pod/on-worker2 --timeout=2m
kubectl -n walk patch service echo -p '{"spec":{"internalTrafficPolicy":"Local"}}'
sleep 3
kubectl -n walk exec on-worker -- wget -qO- -T 3 http://echo/hostname; echo
kubectl -n walk exec on-worker2 -- wget -qO- -T 3 http://echo/hostname || echo "(no echo Pod on this node)"
kubectl -n walk patch service echo -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'
```

It suits node-local agents (a log collector, a DNS cache on every node), where the nearest copy is the right one and a
DaemonSet guarantees there is one.

## Session affinity

Run three Pods anywhere, then compare which Pod answers repeated calls, without and with `sessionAffinity: ClientIP`:

```bash
kubectl -n walk patch deployment echo --type=json \
  -p '[{"op":"remove","path":"/spec/template/spec/nodeName"},{"op":"replace","path":"/spec/replicas","value":3}]'
kubectl -n walk rollout status deployment echo --timeout=2m
sleep 3
for i in 1 2 3 4 5 6; do kubectl -n walk exec on-worker -- wget -qO- -T 3 http://echo/hostname; echo; done
kubectl -n walk patch service echo -p '{"spec":{"sessionAffinity":"ClientIP"}}'
sleep 3
for i in 1 2 3 4 5 6; do kubectl -n walk exec on-worker -- wget -qO- -T 3 http://echo/hostname; echo; done
kubectl -n walk get service echo -o jsonpath='{.spec.sessionAffinityConfig}{"\n"}'
```

With affinity, every call from one client address goes to the same Pod, for `timeoutSeconds` (3 hours unless you set
it) after its last request. It is keyed on the source IP, so clients behind one NAT address all share a Pod, and it
only works where the client address is kept.

Check yourself:

1. A Pod behind a NodePort Service logs a node's address instead of the client's. Which setting changes that, and
   what do you give up?
2. With `externalTrafficPolicy: Local`, how does a cloud load balancer avoid nodes that have no Pod?
3. What does `internalTrafficPolicy: Local` do when the caller's node has no matching Pod?
4. Why can `sessionAffinity: ClientIP` send many different users to the same Pod?

Then practise: `./lab begin ckne-16` (affinity and source IP), `./lab begin ckne-01` (a Service with no endpoints)
and `./lab begin ckne-11` (a Service without a selector).

Clean up: `kubectl delete namespace walk`
