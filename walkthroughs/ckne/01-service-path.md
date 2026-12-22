# 1. From Service name to Pod

Exam domain: Service networking and DNS, Core infrastructure and CNI.

Follow one request from a Service's name to the Pod that answers it, and see what removes a Pod from the path.

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --replicas=3 -- /agnhost netexec --http-port=8080
kubectl -n walk expose deployment web --port=80 --target-port=8080
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk get svc web                                          # the virtual ClusterIP
kubectl -n walk get endpointslices -l kubernetes.io/service-name=web # the three Pod IPs behind it
kubectl -n walk get pods -o wide                                     # compare the IPs
```

Call the Service several times. `/hostname` returns the name of the Pod that answered:

```bash
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
for i in 1 2 3 4 5 6; do kubectl -n walk exec client -- wget -qO- -T 3 http://web/hostname; echo; done
```

Who turns the ClusterIP into a Pod IP? In this lab Cilium replaces kube-proxy, so the table lives in eBPF maps
on every node. On AKS, kube-proxy writes iptables rules instead; the idea is the same.

```bash
ip=$(kubectl -n walk get svc web -o jsonpath='{.spec.clusterIP}')
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg service list | grep -A3 "$ip"
```

A Pod that is not ready is taken out of the path. Release a version whose readiness probe checks a port
nothing listens on, then watch the endpoints:

```bash
kubectl -n walk scale deployment web --replicas=1
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk patch deployment web --type=json -p '[{"op":"add","path":"/spec/template/spec/containers/0/readinessProbe","value":{"tcpSocket":{"port":9999},"periodSeconds":2}}]'
sleep 15
kubectl -n walk get pods                                             # the new Pod is 0/1, the old one keeps serving
kubectl -n walk get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{range .items[*].endpoints[*]}{.addresses[0]} ready={.conditions.ready}{"\n"}{end}'
```

The rollout stops, because the new Pod never becomes ready, and the old Pod keeps receiving traffic. That is the
readiness probe protecting users from a bad release.

Check yourself:

1. Why does `ping` to a ClusterIP not work, even though `wget` does?
2. Which object would you look at first if a Service answered with "connection refused"? And for a timeout?
3. What would `kubectl -n walk rollout undo deployment/web` do here?

Then practise: `./lab begin ckne-01` (a Service with no endpoints), `./lab begin ckne-11` (a Service without a
selector) and `./lab begin ckne-16` (affinity and source IP).

Clean up: `kubectl delete namespace walk`
