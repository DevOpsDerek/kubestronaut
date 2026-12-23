# CKNE cheat sheet

Hands-on. Domains: Services and DNS 25%, network security 25%, traffic management 20%, CNI 15%, observability
15%. Practise: `./lab list ckne`, walkthroughs `./lab walk ckne`.

The curriculum names few products, but public accounts of the exam centre on Cilium, Istio and the Gateway API.

## How a packet gets there

| Path | Steps |
|---|---|
| Pod to Pod, same node | veth pair → bridge, routing or eBPF → veth pair |
| Pod to Pod, other node | Overlay (VXLAN, Geneve) or native routing |
| Pod to Service | DNS → ClusterIP → translated to a Pod IP by kube-proxy or eBPF |
| Outside to Pod | Load balancer → node → Service → Pod |

An overlay works on any network but costs some MTU. Native routing is faster, but the network must know the Pod
CIDRs, for example through BGP.

## Packet-level tools

```bash
ip addr; ip route; ip neigh; ip link show type veth
ss -tulpn
iptables-save | grep <service>                      # kube-proxy in iptables mode
nft list ruleset                                    # kube-proxy in nftables mode
tcpdump -ni any host 10.244.1.5 and port 8080
conntrack -L | grep 10.244.1.5
ping -M do -s 1422 <pod-ip>                          # find MTU problems (Linux ping)
kubectl debug -it <pod> --image=nicolaka/netshoot --target=<container>
kubectl debug node/<n> -it --image=nicolaka/netshoot --profile=sysadmin
```

| Symptom | Likely cause |
|---|---|
| Works by IP, not by name | DNS, or an egress policy that blocks port 53 |
| Works on one node, not across nodes | Overlay port blocked, routes, encryption |
| Small requests work, large ones hang | MTU |
| Timeout | Dropped: policy or routing |
| Connection refused | Reached the Pod, but nothing listens there |

## Services

| Setting | Effect |
|---|---|
| `clusterIP: None` | Headless: DNS returns the Pod IPs |
| `publishNotReadyAddresses: true` | Includes Pods that are not ready |
| `externalTrafficPolicy: Local` | Keeps the client IP; only nodes with a Pod answer |
| `internalTrafficPolicy: Local` | Only Pods on the same node |
| `sessionAffinity: ClientIP` | Same client, same Pod |
| `trafficDistribution` | Prefer endpoints that are close |

## CoreDNS

```bash
kubectl -n kube-system edit cm coredns
kubectl -n kube-system rollout restart deploy/coredns
kubectl run d --rm -it --restart=Never --image=busybox -- nslookup kubernetes.default
```

```text
.:53 {
    rewrite name db.corp.internal db.prod.svc.cluster.local   # alias
    hosts { 10.0.0.5 legacy.example.com
            fallthrough }                                     # static entries
    kubernetes cluster.local in-addr.arpa ip6.arpa
    forward . /etc/resolv.conf
    cache 30
}
corp.example.com:53 { forward . 10.0.0.53 }                   # one domain, other server
```

`ndots:5` makes Pods try the search domains first for names with fewer than five dots. End a name with a dot to
skip that.

## Gateway API

GatewayClass (who implements it) → Gateway (listeners, TLS) → HTTPRoute (rules) → Service.

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: edge }
spec:
  gatewayClassName: traefik
  listeners:
    - name: https
      protocol: HTTPS
      port: 8443
      hostname: app.example.com
      tls: { mode: Terminate, certificateRefs: [{ name: app-tls }] }
      allowedRoutes: { namespaces: { from: Same } }
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: app }
spec:
  parentRefs: [{ name: edge }]
  hostnames: [app.example.com]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /api } }]
      filters: [{ type: URLRewrite, urlRewrite: { path: { type: ReplacePrefixMatch, replacePrefixMatch: / } } }]
      backendRefs:
        - { name: api-v1, port: 80, weight: 90 }
        - { name: api-v2, port: 80, weight: 10 }
```

Not working? `kubectl describe httproute app` and check the conditions `Accepted` and `ResolvedRefs`. A backend or
certificate in another namespace needs a ReferenceGrant there.

## Network policy

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: default-deny }
spec: { podSelector: {}, policyTypes: [Ingress, Egress] }
```

- Once a policy selects a Pod, only what some policy allows gets through. Policies add up; none can deny.
- **One list item with both `namespaceSelector` and `podSelector` means AND. Two items mean OR.**
- `ports` refers to the Pod's port, not the Service's.
- With egress denied, allow DNS: UDP and TCP 53 to `k8s-app: kube-dns` in `kube-system`.

Cilium adds HTTP rules (`toPorts.rules.http`), DNS names (`toFQDNs`), deny rules and entities such as `world`:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: { name: api }
spec:
  endpointSelector: { matchLabels: { app: api } }
  ingress:
    - fromEndpoints: [{ matchLabels: { app: client } }]
      toPorts:
        - ports: [{ port: "8080", protocol: TCP }]
          rules: { http: [{ method: GET, path: "/public/.*" }] }
```

A refused HTTP rule returns 403; a refused connection times out.

## Cilium and Hubble

Run these with `kubectl -n kube-system exec ds/cilium -- <command>`:

| Command | Shows |
|---|---|
| `cilium-dbg status --verbose` | Health, IPAM, kube-proxy replacement |
| `cilium-dbg endpoint list` | Pods on this node and whether policy applies |
| `cilium-dbg service list` | Services as eBPF sees them |
| `cilium-dbg encrypt status` | WireGuard or IPsec |
| `cilium-dbg bpf egress list` | Egress gateway rules |
| `cilium-dbg monitor --type drop` | Live drops |
| `hubble observe --verdict DROPPED --namespace x` | Dropped flows, with the reason |
| `hubble observe --pod ns/pod --protocol http` | HTTP requests (needs an HTTP policy) |

`ds/cilium` picks one agent. For a specific node, choose the agent Pod that runs there.

Useful Helm values: `encryption.enabled=true` with `encryption.type=wireguard`, `kubeProxyReplacement=true`,
`egressGateway.enabled=true` (also needs `bpf.masquerade=true`), `hubble.relay.enabled=true`,
`clustermesh.useAPIServer=true`. Add `--reuse-values` so that an upgrade keeps the rest.

## Istio

Label a namespace `istio-injection=enabled`, then restart its Pods to add the sidecar.

```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication          # who may connect: only peers with a mesh certificate
metadata: { name: default }
spec: { mtls: { mode: STRICT } }
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy         # what they may do
metadata: { name: api }
spec:
  selector: { matchLabels: { app: api } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: [cluster.local/ns/shop/sa/client] } }]
      to: [{ operation: { methods: [GET], paths: ["/public/*"] } }]
```

- `PERMISSIVE` (the default) accepts plain text too. Named `default` in `istio-system`, a policy covers the mesh.
- Order: `CUSTOM`, then `DENY`, then `ALLOW`. Once any `ALLOW` policy selects a workload, everything else is refused.
- `spec: {}` in an AuthorizationPolicy denies everything.
- Refused by authorization: HTTP 403, `RBAC: access denied`. Refused by strict mTLS: the connection is reset.
- Diagnose with `istioctl analyze -n ns`, `istioctl proxy-status` and `kubectl logs <pod> -c istio-proxy`.

## A Service without a selector

Write the EndpointSlice yourself, with the label `kubernetes.io/service-name: <service>`, an `addressType`, `ports`
and `endpoints`. Used for databases and other systems outside the cluster.

## Also in the curriculum

| Topic | In one line |
|---|---|
| Multus | Extra interfaces: a NetworkAttachmentDefinition plus the annotation `k8s.v1.cni.cncf.io/networks` |
| Egress gateway | Traffic to chosen destinations leaves from one known node IP |
| BGP | Announces Pod or Service addresses to routers. Cilium: CiliumBGPClusterConfig (nodes, AS, peers), CiliumBGPPeerConfig (families, which advertisements), CiliumBGPAdvertisement (`PodCIDR`, `Service`); addresses from a CiliumLoadBalancerIPPool. `walk ckne 9` |
| Cluster Mesh | Joins clusters; needs unique cluster IDs and Pod CIDRs that do not overlap. Share a Service with `service.cilium.io/global: "true"` |
| Multi-Cluster Services API | The vendor-neutral way: ServiceExport and ServiceImport, `<svc>.<ns>.svc.clusterset.local` |
| LLM traffic | The Inference Extension adds InferencePool, which routes by model server load rather than round robin |
| Tracing | Spans show which hop is slow; the app must pass on the trace headers |
