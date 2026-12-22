# 5. Identities, and a policy that reads HTTP

Exam domain: Network security and policy, Observability.

A Kubernetes NetworkPolicy works on IP addresses and ports. Cilium adds two things: it enforces policy by
**identity** (a number for each set of labels) rather than by IP, and it can look inside HTTP requests and allow only
some methods and paths.

```bash
kubectl create namespace walk
kubectl -n walk create deployment api --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --replicas=2 \
  -- /agnhost netexec --http-port=8080
kubectl -n walk expose deployment api --port=80 --target-port=8080
kubectl -n walk run client --image=busybox:1.37 --labels=role=client -- sleep 3600
kubectl -n walk run other --image=busybox:1.37 --labels=role=other -- sleep 3600
kubectl -n walk rollout status deployment api --timeout=2m
kubectl -n walk wait --for=condition=Ready pod/client pod/other --timeout=2m
```

## Endpoints and identities

Cilium tracks every Pod as an **endpoint**. Pods with the same labels share one **security identity**, wherever they
run:

```bash
kubectl -n walk get ciliumendpoints
kubectl get ciliumidentities -l io.kubernetes.pod.namespace=walk -o json |
  jq -r '.items[] | "\(.metadata.name)  \(.["security-labels"] | with_entries(select(.key | test("k8s:(app|role)$"))))"'
```

Both `api` Pods have the same identity, on different nodes and with different IPs. Each node keeps a map from every
IP it knows to an identity (and, for remote Pods, the node to send the packet to). Policy is checked against the
identity, so a Pod that restarts with a new IP needs no policy change:

```bash
ip=$(kubectl -n walk get pod client -o jsonpath='{.status.podIP}')
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg bpf ipcache list | grep -E "IDENTITY|$ip/"
```

Change a Pod's labels and it gets a different identity, and so different access. Cilium can take up to about 20
seconds to notice, so wait for it:

```bash
ident() { kubectl -n walk get ciliumendpoint "$1" -o jsonpath='{.status.identity.id}'; }
kubectl -n walk label pod other role=client --overwrite
until [ "$(ident other)" = "$(ident client)" ]; do sleep 2; done
kubectl -n walk get ciliumendpoints other client
kubectl -n walk label pod other role=other --overwrite
until [ "$(ident other)" != "$(ident client)" ]; do sleep 2; done
kubectl -n walk get ciliumendpoints other client
```

## A policy on HTTP methods and paths

This CiliumNetworkPolicy lets `role=client` send only `GET /hostname` and `POST /echo...` to the API. Everyone else
cannot connect at all:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: { name: api-http }
spec:
  endpointSelector: { matchLabels: { app: api } }
  ingress:
  - fromEndpoints: [{ matchLabels: { role: client } }]
    toPorts:
    - ports: [{ port: "8080", protocol: TCP }]    # the Pod's port, not the Service's 80
      rules:
        http:
        - { method: GET, path: "/hostname" }
        - { method: POST, path: "/echo.*" }
YAML
sleep 4
kubectl -n walk exec client -- wget -qO- -T 3 http://api/hostname; echo
kubectl -n walk exec client -- wget -qO- -T 3 --post-data=x 'http://api/echo?msg=allowed'; echo
kubectl -n walk exec client -- wget -qO- -T 3 http://api/clientip || echo "(GET /clientip refused)"
kubectl -n walk exec client -- wget -qO- -T 3 'http://api/echo?msg=hi' || echo "(GET /echo refused: wrong method)"
kubectl -n walk exec other -- wget -qO- -T 3 http://api/hostname || echo "(other: no connection at all)"
```

Two different refusals:

- A request that breaks an **HTTP rule** reaches Cilium's proxy (Envoy), which answers `403 Forbidden`. The
  connection itself was allowed.
- A Pod that matches no rule is dropped at the packet level, so it sees a **timeout**, as with a NetworkPolicy.

`path` is a regular expression that must match the **whole** path, query string included: `/echo` alone would refuse
`/echo?msg=hi`, which is why the rule says `/echo.*`. `method` is a regular expression too (`GET|HEAD`).

## See it in Hubble

HTTP flows carry the method, URL and status code, and the verdict. Each agent sees its own node's flows, and the two
`api` Pods are on different nodes, so ask every agent:

```bash
for agent in $(kubectl -n kube-system get pods -l k8s-app=cilium -o name); do
  kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --protocol http --last 20
done | sort | tail -n 12
```

An `http-request DROPPED` line is a request the policy refused, with its method and URL. On a cluster with Hubble Relay
and the `hubble` CLI on your machine, `hubble observe` sees every node at once.

`cilium-dbg endpoint list` on a node shows whether policy is enforced for each endpoint, per direction:

```bash
node=$(kubectl -n walk get pods -l app=api -o jsonpath='{.items[0].spec.nodeName}')
agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName="$node" -o name)
kubectl -n kube-system exec "$agent" -c cilium-agent -- cilium-dbg endpoint list | grep -E 'ENDPOINT|app=api'
```

Check yourself:

1. Two Pods have the same labels and run on different nodes. Do they have the same identity?
2. A client gets `403 Forbidden` from a Pod behind an L7 policy. Was the TCP connection allowed?
3. Why does a rule with `path: "/echo"` refuse `GET /echo?msg=hi`?
4. Which port goes in `toPorts` when the Service listens on 80 and the Pod on 8080?

Then practise: `./lab begin ckne-05` (identity-aware HTTP policy) and `./lab begin ckne-13` (a policy that allows too
much).

Clean up: `kubectl delete namespace walk`
