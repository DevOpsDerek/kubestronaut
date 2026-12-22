title: Give StatefulSet Pods stable DNS names
domain: Service Networking and DNS
minutes: 6
targets: local aks
namespace: ckne-15
---
# Give StatefulSet Pods stable DNS names

StatefulSet `db` in namespace `ckne-15` runs 3 replicas that must find each other by name, such as
`db-1.db.ckne-15.svc.cluster.local`. Those names do not resolve.

Fix it without changing the StatefulSet, so that each replica has its own DNS name that resolves to that Pod's
IP, and Pod `client` can reach `db-2.db:5432`.

Test: `kubectl -n ckne-15 exec client -- nslookup db-1.db.ckne-15.svc.cluster.local`

(Busybox's `nslookup` does not apply the search domains to names that contain a dot, so give it the full
name. Applications, and `wget`, do apply them: `wget -qO- http://db-2.db:5432/hostname` works.)
