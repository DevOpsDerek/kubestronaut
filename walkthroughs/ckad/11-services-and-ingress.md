# 11. Services and Ingress

Exam domain: Services and Networking (Services, Ingress).

A Service gives a set of Pods one stable name and address. Three numbers matter: `port` (what clients use), the
`targetPort` (what the container listens on) and, for NodePort, the `nodePort` opened on every node. Two apps to
route to:

```bash
kubectl create namespace walk
kubectl -n walk create deployment shop --image=traefik/whoami:v1.11 --replicas=2
kubectl -n walk create deployment orders --image=traefik/whoami:v1.11
kubectl -n walk expose deployment shop --port=80
kubectl -n walk expose deployment orders --port=8080 --target-port=80
kubectl -n walk expose deployment shop --name=shop-nodeport --type=NodePort --port=80
kubectl -n walk get services
kubectl -n walk rollout status deployment/shop --timeout=2m
kubectl -n walk rollout status deployment/orders --timeout=2m
```

| Type | Reachable from | Notes |
|---|---|---|
| `ClusterIP` | Inside the cluster | The default |
| `NodePort` | Every node's IP, on a port from 30000 to 32767 | Also gets a ClusterIP |
| `LoadBalancer` | An external address from the cloud provider | Also gets a NodePort and a ClusterIP |
| `ExternalName` | Inside the cluster | Only a DNS alias (CNAME) for an outside name; no proxying |

**Ingress.** An Ingress routes HTTP by host name and path to Services, through an ingress controller, which here is
Traefik. One rule per path:

```bash
kubectl -n walk create ingress shop --class=traefik \
  --rule='shop.walk.lab/*=shop:80' \
  --rule='shop.walk.lab/orders*=orders:8080' \
  --rule='shop.walk.lab/version=orders:8080'
kubectl -n walk get ingress shop -o jsonpath='{range .spec.rules[0].http.paths[*]}{.pathType} {.path} -> {.backend.service.name}{"\n"}{end}'
```

A trailing `*` makes a `Prefix` path; without it the path is `Exact`. Test from inside the cluster, through Traefik's
Service, with the `Host` header the rules expect. whoami answers with the name of the Pod that served the request:

```bash
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
sleep 3
for path in / /orders/42 /ordersxyz /version /version/x; do
  printf '%-12s ' "$path"
  kubectl -n walk exec client -- wget -qO- -T 3 --header 'Host: shop.walk.lab' "http://traefik.traefik.svc$path" | grep Hostname
done
kubectl -n walk exec client -- wget -qO- -T 3 --header 'Host: other.lab' http://traefik.traefik.svc/ || true
```

Read the results:

- `/orders/42` matches the `Prefix` path `/orders`.
- `/ordersxyz` went to orders too, but by the Ingress specification it should not: a `Prefix` matches whole path
  segments, so `/orders` matches `/orders` and `/orders/42`, never `/ordersxyz`, which should fall through to `/`.
  Traefik compares the prefix as plain text instead. Controllers differ in details like this; exam questions expect
  the specification's answer.
- `/version` matches the `Exact` path and goes to orders; `/version/x` does not, and goes to shop.
- A host with no rules gets a 404 from the controller.

From your own machine, the local cluster publishes Traefik on port 9080:
`curl -H 'Host: shop.walk.lab' http://localhost:9080/orders/1`. On AKS, use the address of Traefik's load balancer.

Two more things exam tasks ask for. TLS: `--rule='shop.walk.lab/*=shop:80,tls=shop-tls'` adds a `tls` section that
uses the Secret `shop-tls` (made with `kubectl create secret tls`). And a default backend, for requests that no rule
matches: `--default-backend=shop:80`.

Check yourself:

1. A Service has `port: 8080` and `targetPort: 80`. Which port does a client use, and which does the container
   listen on?
2. Which path type would send `/api/v1/users` to the Service for `/api`?
3. By the specification, does the `Prefix` path `/api` match `/apiv2`? And `/api/`?
4. Which Service type only creates a DNS alias?

Then practise: `./lab begin ckad-12` (route two paths with an Ingress) and `cka-04` (route with the Gateway API).

Clean up: `kubectl delete namespace walk`
