# 3. Watch a network policy drop traffic

Exam domain: Network security and policy, Observability.

Hubble shows every flow Cilium handles, with the Pods' names and the verdict. Here you will see a policy drop
happen, then fix it from what Hubble shows. The commands use the Hubble CLI built into each Cilium agent, which
sees the flows of its own node.

```bash
kubectl create namespace walk
kubectl -n walk create deployment api --image=nginx:1.27
kubectl -n walk expose deployment api --port=80
kubectl -n walk rollout status deployment/api --timeout=2m
kubectl -n walk run client --image=busybox:1.37 --labels=role=client -- sleep 3600
kubectl -n walk run stranger --image=busybox:1.37 --labels=role=stranger -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client pod/stranger --timeout=2m
```

Allow only `role=client` to reach `api`:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: api-from-client }
spec:
  podSelector: { matchLabels: { app: api } }
  policyTypes: [Ingress]
  ingress: [{ from: [{ podSelector: { matchLabels: { role: client } } }], ports: [{ port: 80 }] }]
YAML
sleep 3
kubectl -n walk exec client -- wget -qO- -T 3 http://api | head -n 1   # allowed
kubectl -n walk exec stranger -- wget -qO- -T 3 http://api              # times out
```

Now ask Hubble on the node where `api` runs, because that is where the ingress policy is enforced:

```bash
node=$(kubectl -n walk get pods -l app=api -o jsonpath='{.items[0].spec.nodeName}')
agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName="$node" -o name)
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --verdict DROPPED --last 5
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --to-label app=api --last 10
```

Each drop names the source Pod, the destination, and the reason (`Policy denied`). The policy dropped the packets
silently, which is why the stranger saw a timeout rather than "connection refused".

Check yourself:

1. Why did the client's DNS lookup still work, although a policy now exists?
2. If `stranger` needed access too, what is the smallest change to the policy?
3. Where would you see the drop if the policy were an egress policy on `stranger` instead?

Then practise: `./lab begin ckne-09` (find dropped traffic with Hubble), `./lab begin ckne-13` (a policy that allows
too much) and `./lab begin ckne-18` (a cluster-wide policy).

Clean up: `kubectl delete namespace walk`
