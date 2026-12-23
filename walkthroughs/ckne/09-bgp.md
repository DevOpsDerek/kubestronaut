# 9. Announce Pod and Service addresses with BGP

Exam domain: Advanced traffic management (routing to expose networks).

In a cloud, the provider's network knows which node has which Pods, and its load balancers give Services an address.
In your own data centre nothing tells the routers. BGP is the protocol routers use to tell each other which addresses
they can reach, and Cilium can speak it from every node. Each node announces its own Pod range, and the addresses of
LoadBalancer Services, to the routers it peers with. Machines outside the cluster can then reach Pods and Services
directly, with no NodePort and no address translation.

This walkthrough needs the local cluster. The lab plays the data centre's router with one container running FRR, the
routing software inside many real routers, on the same Docker network as the nodes:

```bash
./lab router up
docker exec kubestronaut-router cat /etc/frr/frr.conf
docker exec kubestronaut-router vtysh -c 'show bgp summary'
```

The router is in AS 65000. An AS (autonomous system) is a network under one administration, and BGP between two
different ones, as here, is external BGP (eBGP). `bgp listen range` lets any address on the nodes' network open a
session, as long as it comes from AS 65001, so the router needs no list of nodes. `vtysh` is FRR's command line. There
are no sessions yet.

**BGP is a Cilium setting**, and this lab's Cilium has it on:

```bash
kubectl -n kube-system get configmap cilium-config -o jsonpath='{.data.enable-bgp-control-plane}{"\n"}'
kubectl api-resources --api-group=cilium.io | grep -i bgp
```

On a cluster without it, change the setting and restart the operator, which registers those resource types, and the
agents, which wait for them:

```text
helm upgrade cilium cilium/cilium -n kube-system --reuse-values --set bgpControlPlane.enabled=true
kubectl -n kube-system rollout restart deployment/cilium-operator daemonset/cilium
```

**Peer with the router.** Three cluster-wide objects:

- **CiliumBGPClusterConfig**: which nodes speak BGP, from which AS, and to which peers.
- **CiliumBGPPeerConfig**: how to talk to a peer (address families, timers, a password) and which advertisements it
  gets, chosen by label.
- **CiliumBGPAdvertisement**: what to announce.

```bash
router=$(docker inspect -f '{{with index .NetworkSettings.Networks "kind"}}{{.IPAddress}}{{end}}' kubestronaut-router)
echo "router: $router"
kubectl apply -f - <<YAML
apiVersion: cilium.io/v2
kind: CiliumBGPClusterConfig
metadata:
  name: walk
spec:
  bgpInstances:                 # no nodeSelector, so every node
  - name: walk
    localASN: 65001
    peers:
    - name: router
      peerASN: 65000
      peerAddress: $router
      peerConfigRef:
        name: walk-router
---
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata:
  name: walk-router
spec:
  families:
  - afi: ipv4
    safi: unicast
    advertisements:             # the advertisements with this label
      matchLabels:
        advertise: walk
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata:
  name: walk-pod-cidrs
  labels:
    advertise: walk
spec:
  advertisements:
  - advertisementType: PodCIDR
YAML
for i in $(seq 30); do docker exec kubestronaut-router vtysh -c 'show bgp summary' | grep -q 'neighbors 3' && break; sleep 2; done
docker exec kubestronaut-router vtysh -c 'show bgp summary'
```

Three sessions, one per node. The `*` marks a neighbor that connected through the listen range, and `State/PfxRcd`
is the number of routes received from it: one each. What are they?

```bash
docker exec kubestronaut-router vtysh -c 'show ip route bgp'
kubectl get ciliumnodes -o custom-columns='NODE:.metadata.name,PODCIDR:.spec.ipam.podCIDRs,IP:.spec.addresses[?(@.type=="InternalIP")].ip'
```

Each node's Pod range, with that node as the next hop. The router has put them in its routing table. From the
cluster's side, the operator made one CiliumBGPNodeConfig per node, whose status shows its sessions, and each agent
can show its own view:

```bash
sleep 5                         # the status lags the session by a few seconds
kubectl get ciliumbgpnodeconfigs
kubectl get ciliumbgpnodeconfig kubestronaut-worker -o jsonpath='{range .status.bgpInstances[*].peers[*]}{.name}: {.peeringState}{"\n"}{end}'
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg shell -- bgp/peers
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg shell -- bgp/routes
```

**Reach a Pod from outside the cluster:**

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --replicas=2 -- /agnhost netexec --http-port=8080
kubectl -n walk rollout status deployment web --timeout=2m
pod_ip=$(kubectl -n walk get pods -o jsonpath='{.items[0].status.podIP}')
docker exec kubestronaut-router wget -qO- -T 5 "http://$pod_ip:8080/hostname"; echo
docker exec kubestronaut-router wget -qO- -T 5 "http://$pod_ip:8080/clientip"; echo
```

The Pod answers, and it sees the router's own address as the client: the packet was routed, not translated. Through a
NodePort, the node can replace the client's address with its own (walkthrough 7).

**Give a Service an address, and announce it.** A LoadBalancer Service needs something to hand out addresses. In a
cloud, that is the cloud's controller. Here Cilium's LB IPAM takes them from a CiliumLoadBalancerIPPool, and a second
advertisement announces them:

```bash
kubectl apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: walk-pool
spec:
  blocks:
  - start: 10.99.0.10
    stop: 10.99.0.20
  serviceSelector:              # only Services with this label get an address from this pool
    matchLabels:
      announce: bgp
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata:
  name: walk-services
  labels:
    advertise: walk
spec:
  advertisements:
  - advertisementType: Service
    service:
      addresses: [LoadBalancerIP]
    selector:                   # and only those are announced
      matchLabels:
        announce: bgp
YAML
kubectl -n walk expose deployment web --type=LoadBalancer --port=80 --target-port=8080 --labels=announce=bgp
for i in $(seq 30); do kubectl -n walk get service web -o jsonpath='{.status.loadBalancer.ingress[0].ip}' | grep -q . && break; sleep 2; done
kubectl -n walk get service web
kubectl get ciliumloadbalancerippool walk-pool
```

```bash
lb=$(kubectl -n walk get service web -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
sleep 5
docker exec kubestronaut-router vtysh -c "show bgp ipv4 unicast $lb/32"
for i in $(seq 10); do docker exec kubestronaut-router wget -qO- -T 5 "http://$lb/hostname"; echo; done | sort | uniq -c
```

`10.99.0.10` is on no network the router is attached to. It reaches it only because the nodes announced a route to it,
and with `externalTrafficPolicy: Cluster` all three do: any node can take the traffic and pass it to a Pod.

**Announce only where the Pods are:**

```bash
kubectl -n walk patch service web -p '{"spec":{"externalTrafficPolicy":"Local"}}'
sleep 5
docker exec kubestronaut-router vtysh -c "show bgp ipv4 unicast $lb/32" | grep -E 'Paths|from'
kubectl -n walk get pods -o wide
```

Now only the nodes that run a `web` Pod announce the address, so traffic never lands on a node that would have to
pass it on, and the Pods see the client's own address. A cloud load balancer gets the same effect from health checks
(walkthrough 7); with BGP, the route itself goes away.

When it does not work:

| Symptom | Where to look |
|---|---|
| The router has fewer sessions than there are nodes | `kubectl get ciliumbgpnodeconfigs`: a node without one is not selected by the cluster config's `nodeSelector`. Then the peer address and both AS numbers. |
| Sessions are up, but the router learns nothing | The peer config's `advertisements` selector must match the advertisement's labels, and its `families` must include IPv4 unicast. |
| A LoadBalancer Service stays `<pending>` | No pool serves it. Compare the pool's `serviceSelector` with the Service's labels; `kubectl get ciliumloadbalancerippool` shows conflicts and free addresses. |
| The Service has an address the router does not know | The Service advertisement's `selector` does not match the Service's labels, or `addresses` lacks `LoadBalancerIP`. |

Check yourself:

1. Which object decides what a node announces, and what connects it to a peer?
2. The router has a session with every node but no routes. What do you check?
3. Why does a Pod reached over a BGP route see the client's real address?
4. With `externalTrafficPolicy: Local`, what happens to the Service's route on a node with no Pod for it?
5. BGP sessions are up, but a new LoadBalancer Service stays `<pending>`. What is missing?

Then practise: `./lab begin ckne-22` (announce a Service to the router; local only).

Clean up:

```bash
kubectl delete namespace walk
kubectl delete ciliumbgpclusterconfig walk
kubectl delete ciliumbgppeerconfig walk-router
kubectl delete ciliumbgpadvertisement walk-pod-cidrs walk-services
kubectl delete ciliumloadbalancerippool walk-pool
./lab router down
```
