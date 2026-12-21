# 4. Services, endpoints and DNS

Exam domain: Container Orchestration (networking, service discovery).

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27 --replicas=2
kubectl -n walk expose deployment web --port=80
kubectl -n walk rollout status deployment/web
kubectl -n walk get svc web
kubectl -n walk get endpointslices -l kubernetes.io/service-name=web -o wide
kubectl -n walk get pods -o wide
kubectl -n walk run client --rm -it --restart=Never --image=busybox:1.37 -- sh
```

Inside the client Pod:

```sh
cat /etc/resolv.conf            # the cluster DNS server and search domains
nslookup web                    # short name works: same namespace
nslookup web.walk.svc.cluster.local
wget -qO- http://web | head -n 4
exit
```

Now break the Service's selector and look at the endpoints again:

```bash
kubectl -n walk patch svc web -p '{"spec":{"selector":{"app":"nothing"}}}'
kubectl -n walk get endpointslices -l kubernetes.io/service-name=web
```

Check yourself:

1. The Service's ClusterIP did not change when the Pods did. Why?
2. Why did the short name `web` resolve from the client Pod?
3. A Service has no endpoints. Name two causes. (Selector mismatch, Pods not ready.)

Clean up: `kubectl delete namespace walk`
