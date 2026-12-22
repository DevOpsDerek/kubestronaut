# 4. Route by host and path with the Gateway API

Exam domain: Advanced traffic management.

The lab has a shared Gateway, `traefik-gateway` in namespace `traefik`. Its listener accepts routes from any
namespace. You will attach an HTTPRoute, split traffic between two versions, and read the route's status.

```bash
kubectl -n traefik get gateway traefik-gateway
kubectl create namespace walk
for v in v1 v2; do
  kubectl -n walk create deployment "app-$v" --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- /agnhost netexec --http-port=8080
  kubectl -n walk expose deployment "app-$v" --port=80 --target-port=8080
done
kubectl -n walk rollout status deployment/app-v1 --timeout=2m
kubectl -n walk rollout status deployment/app-v2 --timeout=2m
```

Send `/` to v1 only, for the host `shop.walk.test`:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: shop }
spec:
  parentRefs: [{ name: traefik-gateway, namespace: traefik }]
  hostnames: [shop.walk.test]
  rules:
  - backendRefs: [{ name: app-v1, port: 80 }]
YAML
sleep 5
kubectl -n walk get httproute shop -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

`Accepted=True` means the Gateway took the route; `ResolvedRefs=True` means the backends exist. Now call it from
inside the cluster through the gateway's Service, giving the host name in the `Host` header:

```bash
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
for i in 1 2 3 4; do kubectl -n walk exec client -- wget -qO- -T 3 --header 'Host: shop.walk.test' http://traefik.traefik/hostname; echo; done
```

Every answer comes from `app-v1`. Now a canary: send roughly a quarter of requests to v2.

```bash
kubectl -n walk patch httproute shop --type=merge -p '{"spec":{"rules":[{"backendRefs":[{"name":"app-v1","port":80,"weight":75},{"name":"app-v2","port":80,"weight":25}]}]}}'
sleep 5
for i in $(seq 1 20); do kubectl -n walk exec client -- wget -qO- -T 3 --header 'Host: shop.walk.test' http://traefik.traefik/hostname; echo; done | sort | uniq -c
```

Finally, see what an error looks like. Point the route at a Service that does not exist:

```bash
kubectl -n walk patch httproute shop --type=merge -p '{"spec":{"rules":[{"backendRefs":[{"name":"nothing","port":80}]}]}}'
sleep 5
kubectl -n walk get httproute shop -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'
```

Check yourself:

1. Who would normally own the Gateway, and who the HTTPRoute?
2. With weights 75 and 25, why might 20 requests not split exactly 15 and 5?
3. The route is in `walk` but the Gateway is in `traefik`. What on the Gateway allows that? And what would you
   need if the route pointed to a Service in a third namespace?

Then practise: `./lab begin ckne-04` (weighted and header-based routing), `./lab begin ckne-21` (route by header and
path), `./lab begin ckne-14` (redirects, rewrites and headers) and `./lab begin ckne-03` (TLS on a Gateway).

Clean up: `kubectl delete namespace walk`
