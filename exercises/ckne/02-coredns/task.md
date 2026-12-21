title: Customize CoreDNS
domain: Service Networking and DNS
minutes: 12
targets: local
namespace: ckne-02
disruptive: yes
---
# Customize CoreDNS

A legacy application looks up `db.corp.internal`. Configure CoreDNS (ConfigMap `coredns` in `kube-system`)
so that this name resolves to Service `db` in namespace `ckne-02`. Normal cluster names must keep working.

Test from the Pod `client`: `kubectl -n ckne-02 exec client -- nslookup db.corp.internal`

(On AKS the Corefile is managed for you; there you would use a `coredns-custom` ConfigMap instead.)
