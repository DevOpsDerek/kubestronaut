# 13. A highly available control plane

Exam domain: Cluster Architecture, Installation and Configuration (implement and configure a highly available control
plane).

Walkthrough 11 ended with what a highly available control plane needs. Here you build one: three control plane nodes,
each with its own API server, controller manager, scheduler and etcd member, behind a load balancer. Then you pause
one node, then a second, to see what keeps working and what stops. The nodes run beside the lab cluster, need about
2 GiB of memory, and internet access for packages. Read walkthrough 11 first: this one builds on it.

```bash
./lab kubeadm ha
```

**The load balancer.** `kubeadm-lb` runs HAProxy. Everything that talks to the control plane will use its address,
`kubeadm-lb:6443`, so no client depends on one node. It passes TCP connections through without opening them, so TLS
still runs between the client and an API server. It sends them only to API servers that answer `/readyz` with 200,
and none does yet:

```bash
docker exec kubeadm-lb sed -n '/^backend/,/^$/p' /usr/local/etc/haproxy/haproxy.cfg
./lab kubeadm status
```

kubeadm does not set up the load balancer; it only needs its address. On real machines it is a cloud load balancer,
an appliance, or HAProxy and keepalived running on the control plane nodes themselves.

**Initialise the first node.** This time with a configuration file. `controlPlaneEndpoint` is the file's form of
`--control-plane-endpoint`, and `podSubnet` of `--pod-network-cidr`. The second document sets the kube-proxy option
that walkthrough 11 changed by hand after `init`. A file can hold settings that no flag offers;
`kubeadm config print init-defaults` prints one to start from.

```bash
# on the node: ./lab node kubeadm-cp
cat >/root/kubeadm-config.yaml <<EOF
apiVersion: kubeadm.k8s.io/v1beta4
kind: ClusterConfiguration
kubernetesVersion: $(kubeadm version -o short)
controlPlaneEndpoint: kubeadm-lb:6443
networking:
  podSubnet: 10.244.0.0/16
---
apiVersion: kubeproxy.config.k8s.io/v1alpha1
kind: KubeProxyConfiguration
conntrack:
  maxPerCore: 0
EOF
kubeadm init --config /root/kubeadm-config.yaml --upload-certs | tee /root/init.log | tail -n 14
```

`--upload-certs` is one of the few flags allowed next to `--config`. `init` printed two join commands, and both use
the endpoint, not this node's address. The one for control plane nodes adds `--control-plane --certificate-key`.
Finish as in walkthrough 11, with a kubeconfig and the CNI:

```bash
# on the node: ./lab node kubeadm-cp
mkdir -p ~/.kube && cp /etc/kubernetes/admin.conf ~/.kube/config
kubectl apply -f /root/cni.yaml
kubectl wait --for=condition=Ready node/kubeadm-cp --timeout=3m
```

**Where the endpoint went.**

```bash
# on the node: ./lab node kubeadm-cp
grep server: /etc/kubernetes/*.conf
openssl x509 -in /etc/kubernetes/pki/apiserver.crt -noout -ext subjectAltName
```

The kubeconfigs for people, `admin.conf` and `super-admin.conf` (kept for emergencies), use the load balancer. The
kubelet, controller manager and scheduler on a control plane node use their own node's API server, so they keep working
even when the load balancer does not. The API server's certificate names `kubeadm-lb`, because a client that connects
through it checks that name. kubeadm refuses to add a control plane node to a cluster built without an endpoint.

**What `--upload-certs` did.** Every control plane node needs the same certificate authorities and keys: the cluster
CA, etcd's CA, the front proxy CA, and the key pair that signs ServiceAccount tokens. Without `--upload-certs` you
would copy those files to each new node yourself. With it, `init` stored them in a Secret, encrypted with the
certificate key it printed:

```bash
# on the node: ./lab node kubeadm-cp
kubectl -n kube-system get secret kubeadm-certs -o go-template='{{range $k, $v := .data}}{{$k}}{{"\n"}}{{end}}'
kubectl -n kube-system get secret kubeadm-certs -o jsonpath='{.metadata.ownerReferences[0].name}{"\n"}'
kubeadm token list
```

The Secret belongs to a second bootstrap token, described as a proxy for managing its TTL. When that token expires,
two hours after `init`, the garbage collector deletes the Secret with it. The key is not stored in the cluster. Keep
it secret all the same: with the key and the Secret, anyone has your CA keys.

**Join the other two.** So far the load balancer sends connections to `kubeadm-cp` only:

```bash
./lab kubeadm status
```

In the exam you would paste the control plane join command that `init` printed, as root, on each new node. After two
hours its key is useless, and you make a new one, as here: upload the certificates again, which prints a new key, then
print a join command that carries it. (A line about a remote version is kubeadm looking up the newest release.)

```bash
key=$(docker exec kubeadm-cp sh -c 'kubeadm init phase upload-certs --upload-certs | tail -n 1')
join=$(docker exec kubeadm-cp kubeadm token create --print-join-command --certificate-key "$key")
echo "$join"
docker exec kubeadm-cp2 sh -c "$join" | grep -E '^\[(download-certs|etcd)\]|has joined'
```

It downloaded the shared certificates from the Secret, made its own from them, and added an etcd member. Now the
third node, with the same command. Join control plane nodes one at a time: each one adds an etcd member, and etcd takes
new members one at a time.

```bash
docker exec kubeadm-cp3 sh -c "$join" | grep 'has joined'
./lab kubeadm status
```

**What each node runs.** Every control plane node got the same static Pods, the shared CA files, certificates of its
own, and an `admin.conf`:

```bash
# on the node: ./lab node kubeadm-cp2
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl wait --for=condition=Ready node --all --timeout=3m
kubectl get nodes
kubectl -n kube-system get pods -l tier=control-plane
ls /etc/kubernetes/manifests /etc/kubernetes/pki
```

etcd has three members. One of them is the leader (`IS LEADER`), and every write goes through it. Each API server
talks only to the etcd member on its own node:

```bash
# on the node: ./lab node kubeadm-cp
cp /proc/$(pgrep -x etcd)/root/usr/local/bin/etcdctl /usr/local/bin/
export ETCDCTL_ENDPOINTS=https://127.0.0.1:2379 ETCDCTL_CACERT=/etc/kubernetes/pki/etcd/ca.crt \
  ETCDCTL_CERT=/etc/kubernetes/pki/etcd/server.crt ETCDCTL_KEY=/etc/kubernetes/pki/etcd/server.key
etcdctl member list -w table
etcdctl endpoint status --cluster -w table
grep etcd-servers /etc/kubernetes/manifests/kube-apiserver.yaml
kubectl -n kube-system get lease
```

There is a Lease for each API server, and one each for the controller manager and the scheduler. Their `HOLDER` is the
one instance that acts; the other two wait for its Lease to lapse.

**Lose one node.** `docker pause` freezes every process on a node, as if it had hung, and the node keeps its address.
Pause `kubeadm-cp`. It started first, so it most likely leads etcd and holds both Leases. Then wait for the load
balancer to notice:

```bash
docker pause kubeadm-cp
for i in $(seq 30); do ./lab kubeadm status | grep -q 'kubeadm-cp DOWN' && break; sleep 2; done
./lab kubeadm status
docker logs kubeadm-lb 2>&1 | grep 'kubeadm-cp is DOWN' | tail -n 1
```

`Layer6 timeout`: the paused node's kernel still accepts the TCP connection, but nothing answers the TLS handshake,
so the check gives up after two seconds. After two failed checks the node is out. Through the other two, the cluster
still takes changes:

```bash
# on the node: ./lab node kubeadm-cp3
export KUBECONFIG=/etc/kubernetes/admin.conf
kubectl create configmap failover --from-literal=written=while-kubeadm-cp-was-down
for i in $(seq 30); do kubectl -n kube-system get lease kube-controller-manager kube-scheduler -o jsonpath='{.items[*].spec.holderIdentity}' | grep -q 'kubeadm-cp_' || break; sleep 2; done
kubectl -n kube-system get lease kube-controller-manager kube-scheduler
cp /proc/$(pgrep -x etcd)/root/usr/local/bin/etcdctl /usr/local/bin/
export ETCDCTL_ENDPOINTS=https://127.0.0.1:2379 ETCDCTL_CACERT=/etc/kubernetes/pki/etcd/ca.crt \
  ETCDCTL_CERT=/etc/kubernetes/pki/etcd/server.crt ETCDCTL_KEY=/etc/kubernetes/pki/etcd/server.key
etcdctl endpoint health --cluster --command-timeout=3s
etcdctl endpoint status --cluster --command-timeout=3s -w table
```

The Leases passed to instances on the other nodes once `kubeadm-cp` stopped renewing them. Two of three etcd members
answer, which is a majority, so etcd still accepts writes. If `kubeadm-cp` was the leader, the other two elected a new
one, and `RAFT TERM` went up by one. The warnings are etcdctl retrying the paused member.

**Lose a second node.**

```bash
docker pause kubeadm-cp2
for i in $(seq 30); do ./lab kubeadm status | grep -q 'kubeadm-cp3 DOWN' && break; sleep 2; done
./lab kubeadm status
```

`kubeadm-cp3` is still running, yet the load balancer has taken it out too. Ask its API server why:

```bash
# on the node: ./lab node kubeadm-cp3
curl -sk 'https://localhost:6443/readyz?verbose' | grep -E 'etcd|check'
crictl ps --name 'etcd|kube-apiserver'
```

One member of three is not a majority, and etcd will not serve reads or writes without one. So the API server reports
itself not ready, and the load balancer sends it nothing. Pods that were running keep running: a kubelet does not stop
containers when it loses the API server. But nothing can be read or changed until a majority is back. `/livez` fails
the same way, so after eight failed probes ten seconds apart the kubelet would restart the API server, which would not
help. An API server that keeps restarting is a classic sign of an etcd problem.

**Bring them back.**

```bash
docker unpause kubeadm-cp kubeadm-cp2
for i in $(seq 60); do [ "$(./lab kubeadm status | grep -c ' UP$')" = 3 ] && break; sleep 2; done
./lab kubeadm status
```

Look for the ConfigMap you wrote with one node down, and wait for the controller manager and the scheduler on
`kubeadm-cp`: within half a minute of waking up, each restarts once.

```bash
# on the node: ./lab node kubeadm-cp
kubectl wait --for=condition=Ready node --all --timeout=3m
kubectl get configmap failover -o jsonpath='{.data.written}{"\n"}'
for c in kube-controller-manager kube-scheduler; do
  for i in $(seq 30); do kubectl -n kube-system get pod $c-kubeadm-cp -o jsonpath='{.status.containerStatuses[0].restartCount}' | grep -q '^[1-9]' && break; sleep 2; done
done
kubectl -n kube-system get pods -l tier=control-plane
kubectl -n kube-system logs kube-scheduler-kubeadm-cp --previous --tail=1
```

The ConfigMap is there: two of three etcd members had agreed on it, and the third caught up when it came back. The
controller manager and the scheduler woke up still believing they led, failed to renew their Leases, which others now
held, and exited. A component that loses its Lease does that, so that two never act at once. The kubelet started them
again, and now they wait their turn.

Check yourself:

1. Why does a highly available control plane need a load balancer or DNS name in front of it, and which files does
   `kubeadm init` write its address into?
2. What does `--upload-certs` store, where, protected how, and for how long? How do you join a control plane node
   after that?
3. How does the join command for a control plane node differ from the one for a worker?
4. Why did the load balancer take `kubeadm-cp3` out when it was still running?
5. With three stacked etcd members, how many nodes can you lose and still change the cluster? And with five?
6. Which control plane components work on every node at once, and which have a single leader? Where do you see it?

Then practise: `./lab begin cka-22` (add control plane nodes once the uploaded certificates have expired).

Clean up:

```bash
./lab kubeadm down
```
