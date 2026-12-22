title: Keep clients on one Pod and preserve their IP
domain: Service Networking and DNS
minutes: 6
targets: local aks
namespace: ckne-16
---
# Keep clients on one Pod and preserve their IP

Namespace `ckne-16` runs Deployment `web` (3 replicas) behind two Services.

1. Service `web` (ClusterIP): each client must keep reaching the **same Pod** for up to **10 minutes**.
2. Service `edge` (NodePort): external traffic must only go to Pods on the node that received it, so that
   the Pods see the **real client source IP**. Keep its node port **30816**.

Test: `kubectl -n ckne-16 exec client -- sh -c 'for i in 1 2 3 4 5; do wget -qO- -T 2 http://web/hostname; echo; done'`
