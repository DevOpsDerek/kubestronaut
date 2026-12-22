# Linux networking commands

For troubleshooting Services, DNS, policies and nodes in the CKA, CKS and especially CKNE. Many of these are not
in minimal container images: run them on a node, or from a debug Pod with a tools image such as
`nicolaka/netshoot` (`kubectl run tmp --rm -it --image=nicolaka/netshoot -- bash`) or `busybox:1.37`
(which has `wget`, `nslookup`, `nc`, `ip` and `ping`).

**Contents**: [Interfaces and routes](#interfaces-and-routes) · [Ports and connections](#ports-and-connections) ·
[DNS](#dns) · [HTTP](#http) · [Reachability](#reachability) · [Packet capture](#packet-capture) ·
[iptables and conntrack](#iptables-and-conntrack) · [Namespaces](#namespaces) · [A troubleshooting order](#a-troubleshooting-order)

## Interfaces and routes

| Command | What it does |
|---|---|
| `ip addr` (`ip a`) | Interfaces and their IP addresses. In a Pod you normally see `lo` and `eth0`. |
| `ip link` | Interfaces with their state (UP/DOWN) and **MTU**. A smaller MTU on overlay devices (such as `cilium_vxlan`) is normal. |
| `ip route` (`ip r`) | The routing table. On a node, routes to other nodes' Pod ranges show how Pod traffic leaves. |
| `ip route get 10.244.2.15` | Which interface and next hop the kernel would use for one address. |
| `ip neigh` | The ARP/neighbour table: IP to MAC address. |
| `ip -d link show cilium_vxlan` | Details of one interface, such as the VXLAN port. |
| `bridge link` / `bridge fdb` | Linux bridges and their forwarding tables (bridge-based CNIs). |
| `cat /etc/resolv.conf` | The DNS server and search domains this machine or Pod uses. |
| `cat /etc/hosts` | Fixed name-to-IP entries, checked before DNS. |

## Ports and connections

| Command | What it does |
|---|---|
| `ss -tlnp` | Listening TCP ports (`-t` TCP, `-l` listening, `-n` numbers not names, `-p` the process). Is the API server on 6443? Is etcd on 2379 only on the right addresses? |
| `ss -ulnp` | The same for UDP (DNS on 53, VXLAN on 8472). |
| `ss -tnp` | Open TCP connections, with their process. |
| `ss -s` | Summary counts: many connections in one state can point to a leak. |
| `netstat -tlnp` | Older equivalent of `ss -tlnp`, if `ss` is missing. |
| `nc -zv host 443` | Tests whether a TCP connection opens (`-z` connect only, `-v` say what happened). `-w 2` sets a 2-second timeout. `-u` for UDP (unreliable: UDP has no handshake). |
| `nc -l -p 8080` | Listens on a port, to test that traffic arrives. |

What failures look like: **connection refused** means the packet arrived but nothing listens there (wrong
`targetPort`, app down, no endpoints). **Timeout** means packets are dropped on the way (network policy,
firewall, routing).

## DNS

| Command | What it does |
|---|---|
| `nslookup web.shop` | Looks a name up with the DNS server from `/etc/resolv.conf`, applying search domains. In busybox it may print a `NXDOMAIN` for some search-domain attempts before the answer: read the final lines. |
| `nslookup web.shop.svc.cluster.local 10.96.0.10` | Asks a specific server: here the cluster DNS Service directly. |
| `dig web.shop.svc.cluster.local` | Detailed answer: status (`NOERROR`, `NXDOMAIN`, `SERVFAIL`), records and time taken. `+short` prints only the answer; `+search` applies search domains (dig does not by default). |
| `dig @10.96.0.10 -t SRV _http._tcp.web.shop.svc.cluster.local` | Queries a specific record type; SRV records list a Service's named ports. |
| `dig -x 10.244.1.7` | Reverse lookup: name for an IP. |
| `host web.shop` | A shorter lookup tool. |
| `getent hosts web` | Resolves the way applications do, including `/etc/hosts`. |

Cluster names: Service `NAME.NAMESPACE.svc.cluster.local`; StatefulSet Pod behind a headless Service
`POD.SERVICE.NAMESPACE.svc.cluster.local`. Pods have `ndots:5`, so short names try the search domains first.

## HTTP

| Command | What it does |
|---|---|
| `curl -v http://web:8080/health` | Makes a request and shows the connection, request and response headers. The first thing to try against a Service. |
| `curl -s -o /dev/null -w '%{http_code}\n' URL` | Prints only the status code. Add `%{time_connect} %{time_total}` to see where time goes. |
| `curl -k https://...` | Skips certificate checks (for testing only). `--cacert ca.crt` checks against a given CA instead. |
| `curl -H 'Host: shop.example.com' http://INGRESS_IP/` | Tests a host-based Ingress or Gateway route without DNS. |
| `curl --resolve shop.example.com:443:1.2.3.4 https://shop.example.com/` | Sends a hostname to a chosen IP while keeping TLS SNI correct: the right way to test HTTPS routes by IP. |
| `curl -m 3 URL` | Gives up after 3 seconds. Always use a timeout when testing policies, or a blocked call hangs. |
| `curl --cert c.crt --key c.key --cacert ca.crt https://API:6443/api` | Calls the API server with a client certificate. |
| `wget -qO- -T 3 http://web` | The busybox equivalent: prints the body, 3-second timeout. |

## Reachability

| Command | What it does |
|---|---|
| `ping -c 3 10.244.1.7` | ICMP echo to an address. **Service IPs do not answer ping**: they are virtual and only forward their ports. Pod and node IPs usually do. |
| `traceroute host` / `tracepath host` | The hops on the way. `tracepath` also reports the path MTU. |
| `mtr host` | traceroute and ping combined, with loss per hop. |
| `arping` | Checks a layer 2 neighbour, for example a MetalLB or Cilium L2-announced address. |

## Packet capture

| Command | What it does |
|---|---|
| `tcpdump -i any -nn port 53` | Shows DNS packets on all interfaces (`-nn` = no name or port lookups). |
| `tcpdump -i eth0 -nn host 10.244.1.7 and port 8080` | Traffic to and from one address and port. Filters combine with `and`, `or`, `not`. |
| `tcpdump -i any -nn 'tcp[tcpflags] & tcp-syn != 0'` | Only connection attempts (SYN packets): shows who is trying to connect, even if refused. |
| `tcpdump -w /tmp/c.pcap -c 1000` | Saves 1,000 packets to a file to open later in Wireshark. |
| `kubectl debug POD -it --image=nicolaka/netshoot -- tcpdump -i eth0 -nn` | Captures inside a Pod that has no tools, from an ephemeral container sharing its network. |

## iptables and conntrack

kube-proxy in iptables mode turns each Service into NAT rules. With Cilium's kube-proxy replacement these rules
are absent and the work is done in eBPF (see the Cilium guide).

| Command | What it does |
|---|---|
| `iptables-save \| grep web` | Dumps every rule; grep for a Service's name or ClusterIP to see its chains. |
| `iptables -t nat -L KUBE-SERVICES -n \| grep 10.96.0.10` | The entry rule for one ClusterIP. Follow `KUBE-SVC-...` to the `KUBE-SEP-...` chains, one per endpoint. |
| `iptables -L -n -v` | Filter-table rules with packet counters: a counter that goes up on a DROP rule shows what is blocking. |
| `iptables -I INPUT -p tcp --dport 10250 -s 10.0.0.0/8 -j ACCEPT` | Inserts a rule at the top (`-A` appends; `-D` deletes). Host firewall rules like this protect node ports that NetworkPolicies do not cover. |
| `nft list ruleset` | The same on systems using nftables. |
| `conntrack -L \| grep 10.96.0.10` | Tracked connections and their address translation. |
| `conntrack -S` | Statistics; `insert_failed` and `drop` hint at a full table. `sysctl net.netfilter.nf_conntrack_max` is the limit. |
| `ipvsadm -Ln` | Virtual servers and backends when kube-proxy uses IPVS mode. |

## Namespaces

Every Pod has its own network namespace. From a node you can step into it:

```bash
crictl ps --name web                       # find the container
crictl inspect CONTAINER_ID | grep -m1 pid # its process ID on the node
nsenter -t PID -n ip addr                  # run node tools inside the Pod's network
nsenter -t PID -n ss -tlnp
```

`ip netns list` shows namespaces created with `ip netns` (container runtimes usually do not register theirs there).

## A troubleshooting order

1. **Name**: does it resolve? `nslookup NAME` from the client Pod.
2. **Service**: does it have endpoints? `kubectl get endpointslices -l kubernetes.io/service-name=NAME`. None
   means the selector or readiness is wrong.
3. **Pod directly**: does `curl POD_IP:PORT` work? If yes, the problem is in the Service or policy layer.
4. **Listening**: inside the Pod, `ss -tlnp` or `netstat -tlnp`. Is the app on the port and on `0.0.0.0`, not
   `127.0.0.1`?
5. **Policy**: any NetworkPolicy selecting the client (egress) or server (ingress)? With Cilium,
   `hubble observe --verdict DROPPED`.
6. **Node and CNI**: CNI Pods healthy, routes present, MTU consistent, tunnel ports open between nodes.
