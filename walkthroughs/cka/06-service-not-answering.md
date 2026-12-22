# 6. A Service that does not answer

Exam domain: Troubleshooting (Services and networking), Services and Networking.

A Service is a name, a virtual IP and a selector, and it fails in a few typical ways. The error the client sees
tells you where to look. Make one working Service and two broken ones:

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --replicas=2 -- /agnhost netexec --http-port=8080
kubectl -n walk expose deployment web --port=80 --target-port=8080
kubectl -n walk create service clusterip web-typo --tcp=80:8080
kubectl -n walk expose deployment web --name=web-wrong-port --port=80 --target-port=9090
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
for s in web web-typo web-wrong-port; do
  echo "== $s: $(kubectl -n walk exec client -- wget -qO- -T 3 http://$s/hostname 2>&1)"
done
```

Both broken Services answer `Connection refused`, for different reasons. The EndpointSlices show the difference:

```bash
kubectl -n walk get endpointslices          # web-typo has no endpoints; web-wrong-port has both Pods, on port 9090
kubectl -n walk get svc -o wide             # the SELECTOR column
kubectl -n walk get pods --show-labels      # the labels a selector has to match
```

`kubectl create service` sets the selector to `app=<name of the Service>`, which matches no Pod here. No endpoints
means the selector is wrong, or the Pods it matches are not ready. Endpoints that refuse connections mean the
`targetPort` is not a port the container listens on. Fix both:

```bash
kubectl -n walk set selector service web-typo app=web
kubectl -n walk patch service web-wrong-port -p '{"spec":{"ports":[{"port":80,"targetPort":8080}]}}'
kubectl -n walk get endpointslices
for s in web web-typo web-wrong-port; do
  echo "== $s: $(kubectl -n walk exec client -- wget -qO- -T 3 http://$s/hostname 2>&1)"
done
```

A different symptom: block the traffic with a NetworkPolicy.

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: deny-ingress }
spec: { podSelector: {}, policyTypes: [Ingress] }
YAML
kubectl -n walk exec client -- wget -qO- -T 3 http://web/hostname
kubectl -n walk get networkpolicy
```

This time the client waits and then reports `download timed out`. Nothing refused the connection: the packets were
dropped. A timeout points to a network policy (or a routing problem), not to the Service. Allow the client in. The
port in a policy is the **Pod's** port, 8080, because the policy is checked after the Service has picked a Pod:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: web-from-client }
spec:
  podSelector: { matchLabels: { app: web } }
  ingress:
  - from: [{ podSelector: { matchLabels: { run: client } } }]
    ports: [{ port: 8080 }]
YAML
kubectl -n walk exec client -- wget -qO- -T 3 http://web/hostname; echo
```

Last, names. The short name only works inside the same namespace, because of the search list in each Pod's
`/etc/resolv.conf`:

```bash
kubectl -n walk exec client -- cat /etc/resolv.conf
kubectl -n walk exec client -- wget -qO- -T 3 http://web.walk/hostname; echo                    # works from any namespace
kubectl -n walk exec client -- wget -qO- -T 3 http://web.walk.svc.cluster.local/hostname; echo  # the full name
kubectl -n walk exec client -- wget -qO- -T 3 http://web.default/hostname                       # bad address: no such Service
```

| The client sees | Usually means | Check |
|---|---|---|
| `bad address` or `NXDOMAIN` | Wrong name or namespace, or DNS is down | The name; `kubectl -n kube-system get pods -l k8s-app=kube-dns` |
| `Connection refused` | No endpoints, or the wrong `targetPort` | `kubectl get endpointslices`, labels, `targetPort` |
| Timeout | Dropped by a network policy, or a routing problem | `kubectl get networkpolicy -A` |

Check yourself:

1. A client gets `Connection refused` from a Service. Which two things do you check?
2. A client times out instead. What do you suspect first?
3. A policy protects `web`, which listens on 8080 behind a Service on port 80. Which port goes in the policy?
4. Which DNS name reaches the Service `web` in namespace `walk` from any other namespace?

Then practise: `./lab begin cka-15` (fix a Service that sends traffic nowhere) and `ckne-01` (a Service with no
endpoints).

Clean up: `kubectl delete namespace walk`
