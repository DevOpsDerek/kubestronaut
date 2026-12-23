# cilium, hubble and istioctl: CNI and service mesh tools

The CKNE goes beyond standard Kubernetes objects into the CNI and service mesh. This lab's local cluster runs
Cilium with Hubble, and `./lab addon istio` adds Istio. Lab exercises: `ckne-05`, `ckne-06`, `ckne-08`,
`ckne-09`, `ckne-10`, `ckne-22`.

## The two Cilium commands

- **`cilium`** is the CLI you install on your machine. It talks to the cluster through your kubeconfig, for
  installing, checking status and testing.
- **`cilium-dbg`** runs **inside a Cilium agent Pod** and shows that node's datapath: endpoints, identities,
  eBPF maps. Each agent only knows about its own node, so pick the agent on the node you care about:

```bash
kubectl -n kube-system get pods -l k8s-app=cilium -o wide        # which agent runs on which node
kubectl -n kube-system exec ds/cilium -- cilium-dbg status       # ds/cilium picks any one agent
```

## cilium (from your machine)

| Command | What it does |
|---|---|
| `cilium status --wait` | Health of the agents, operator, Hubble and cluster mesh, waiting until ready. |
| `cilium connectivity test` | Deploys test workloads and checks dozens of paths and policies. Slow (several minutes) but thorough. |
| `cilium config view` | The running configuration (from the `cilium-config` ConfigMap). |
| `cilium hubble enable --ui` | Turns on Hubble Relay and the UI (this lab enables them already). |
| `cilium hubble port-forward` | Forwards Hubble Relay to `localhost:4245`, so the `hubble` CLI can see every node. |
| `cilium hubble ui` | Opens the Hubble UI in a browser. |
| `cilium install` / `cilium upgrade --set key=value` | Installs or changes Cilium (Helm values underneath). |

## cilium-dbg (inside an agent)

| Command | What it does |
|---|---|
| `cilium-dbg status --verbose` | Detailed health: kube-proxy replacement, encryption, routing mode, IPAM. |
| `cilium-dbg endpoint list` | Every endpoint (Pod) on this node with its identity and whether ingress/egress policy is enforced. |
| `cilium-dbg identity list` | Numeric security identities and the labels they stand for. |
| `cilium-dbg service list` | Services as the eBPF load balancer sees them: frontend address and backends. Use it instead of iptables when Cilium replaces kube-proxy. |
| `cilium-dbg bpf lb list` | The raw load-balancer map. |
| `cilium-dbg policy get` | The policy rules loaded on this node. |
| `cilium-dbg policy trace --src-k8s-pod NS:POD --dst-k8s-pod NS:POD --dport 80` | Explains whether a flow would be allowed, and which rule decides. |
| `cilium-dbg monitor --type drop` | Streams dropped packets on this node, with the reason. |
| `cilium-dbg encrypt status` | Whether WireGuard or IPsec encryption is active. |

## hubble: network flows

| Command | What it does |
|---|---|
| `hubble status` | Is Hubble working, and how many flows it holds. |
| `hubble observe` | Recent flows. Add `-f` to follow. |
| `hubble observe -n shop` | Flows involving one namespace. |
| `hubble observe --pod shop/web` | Flows to or from one Pod. `--from-pod` and `--to-pod` pick a direction. |
| `hubble observe --verdict DROPPED` | Only dropped flows, with the reason (such as `Policy denied`). **The fastest way to find what a policy blocks.** |
| `hubble observe --protocol dns` | DNS queries and answers: see which names a Pod looks up, and NXDOMAINs. |
| `hubble observe --protocol http` | HTTP requests with method, path and status (needs an L7 policy on the Pod). |
| `hubble observe --to-port 5432` / `--label app=db` | More filters; they combine. |
| `hubble observe --last 50 -o json \| jq` | Machine-readable output. `-o compact` is one line per flow. |
| `hubble list nodes` | Which nodes Hubble Relay is connected to. |

Without Relay, run `hubble` inside an agent: `kubectl -n kube-system exec ds/cilium -- hubble observe ...`. It
then only shows that node's flows.

## Cilium policy objects

| Kind | What it adds over a NetworkPolicy |
|---|---|
| `CiliumNetworkPolicy` | L7 rules (HTTP methods and paths, DNS names), `toFQDNs`, `toEntities` (`world`, `cluster`, `host`), explicit deny rules (`ingressDeny`, `egressDeny`). Namespaced. |
| `CiliumClusterwideNetworkPolicy` | The same, cluster-wide; can also select nodes (host firewall). |

## BGP and LoadBalancer addresses

Cilium's BGP control plane announces Pod ranges and Service addresses to routers outside the cluster. It is off
unless Helm value `bgpControlPlane.enabled` is true (this lab's local cluster has it on). Walkthrough
`./lab walk ckne 9` and exercise `ckne-22` use it with a router from `./lab router up`.

| Command or object | What it does |
|---|---|
| `CiliumBGPClusterConfig` | Which nodes speak BGP (`nodeSelector`), from which AS (`localASN`), and their peers (`peerAddress`, `peerASN`, `peerConfigRef`). |
| `CiliumBGPPeerConfig` | How to talk to a peer: address `families`, timers, password, multihop, and which advertisements it gets, by label. |
| `CiliumBGPAdvertisement` | What to announce: `PodCIDR`, or `Service` with `addresses` (`LoadBalancerIP`, `ClusterIP`, `ExternalIP`) and a Service `selector`. |
| `CiliumLoadBalancerIPPool` | Addresses for LoadBalancer Services (`blocks` of `cidr`, or `start` and `stop`), limited by `serviceSelector`. |
| `kubectl get ciliumbgpnodeconfigs` | One per selected node, made by the operator. Its status has each peer's `peeringState`. |
| `kubectl get ciliumloadbalancerippool` | Each pool, whether it is `CONFLICTING`, and how many addresses are free. |
| `cilium-dbg shell -- bgp/peers` | This node's sessions: state, uptime, routes received and advertised. The older `cilium-dbg bgp peers` still works, with a deprecation warning. |
| `cilium-dbg shell -- bgp/routes` | The routes this node announces. |

On the router side, FRR's `vtysh -c 'show bgp summary'` lists the sessions and `vtysh -c 'show ip route bgp'` the
routes it learned. With `externalTrafficPolicy: Local`, only nodes with a ready endpoint announce a Service's
address.

## istioctl

| Command | What it does |
|---|---|
| `istioctl install --set profile=minimal -y` | Installs the control plane (this lab uses Helm via `./lab addon istio`). |
| `kubectl label namespace shop istio-injection=enabled` | Turns on sidecar injection for new Pods in the namespace (restart existing ones). |
| `istioctl analyze -n shop` | Checks configuration for mistakes, such as a route to a missing host. |
| `istioctl proxy-status` | Whether every proxy has the latest configuration from istiod. |
| `istioctl proxy-config routes POD -n shop` | The routes a proxy actually uses. Also `clusters`, `listeners`, `endpoints`, `secret` (certificates). |
| `istioctl x describe pod POD -n shop` | Summary of the Services, routes and policies that apply to a Pod. |
| `kubectl logs POD -c istio-proxy` | The sidecar's logs and access logs. |

Key objects: `PeerAuthentication` (mTLS mode: `STRICT`, `PERMISSIVE`), `AuthorizationPolicy` (who may call
what, by ServiceAccount principal `cluster.local/ns/NS/sa/SA`, method and path), `VirtualService` and
`DestinationRule` (routing, retries, splits), and Gateway API routes, which Istio also supports.
