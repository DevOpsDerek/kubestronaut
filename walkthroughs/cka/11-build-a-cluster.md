# 11. Build a cluster with kubeadm

Exam domain: Cluster Architecture, Installation and Configuration (prepare the nodes, create a cluster with kubeadm,
install a CNI, join nodes, a highly available control plane).

kind builds the lab cluster by running `kubeadm` for you. Here you run it yourself, on two bare nodes: containers made
from the same node image, with containerd, kubeadm, the kubelet and kubectl installed, and nothing configured. That is
an exam node before `kubeadm init`. They have their own Docker network and leave the lab cluster alone. They need
about 1 GiB of memory, and internet access for packages and images.

```bash
./lab kubeadm nodes
./lab kubeadm status
```

**Check the node is ready for kubeadm.** These are the prerequisites from the kubeadm install guide: a container
runtime, the three binaries in versions that match, IP forwarding, and bridged traffic that iptables can see.

```bash
# on the node: ./lab node kubeadm-cp
systemctl is-active containerd
kubeadm version -o short; kubelet --version; kubectl version --client | head -n 1
apt-mark showhold                       # installed from pkgs.k8s.io and held, so apt upgrade cannot move them
sysctl net.ipv4.ip_forward net.bridge.bridge-nf-call-iptables
systemctl is-enabled kubelet            # enabled, but not running yet: it has no configuration
swapon --show
cat /etc/default/kubelet
```

One thing differs from an exam node. Docker Desktop's VM has swap, and the kubelet will not start with swap on unless
it is told to. A real node runs `swapoff -a` and removes swap from `/etc/fstab`. In a container that would switch swap
off for the whole VM, so the lab instead set `--fail-swap-on=false` in `/etc/default/kubelet`, the file the kubelet's
systemd unit reads for extra flags.

kubeadm runs the control plane from images. This node already has them, which saves time:

```bash
# on the node: ./lab node kubeadm-cp
kubeadm config images list --kubernetes-version "$(kubeadm version -o short)"
crictl images | grep -E 'kube-apiserver|etcd|coredns'
```

**Initialise the control plane.** `--pod-network-cidr` is the range Pods get their addresses from, and it must match
what your CNI expects. Without `--kubernetes-version`, kubeadm asks dl.k8s.io for the newest patch release of its minor
version and pulls those images. Naming the installed version keeps everything on it:

```bash
# on the node: ./lab node kubeadm-cp
kubeadm init --pod-network-cidr=10.244.0.0/16 --kubernetes-version="$(kubeadm version -o short)" | tee /root/init.log | tail -n 22
```

Read the phases at the top of `/root/init.log`. Preflight checks, then certificates for every component in
`/etc/kubernetes/pki`, kubeconfig files for the admin, the kubelet, the controller manager and the scheduler, and
static Pod manifests for etcd and the control plane, which the kubelet starts. Then the bootstrap token and the
addons: CoreDNS and kube-proxy. The end tells you what to do next.

```bash
# on the node: ./lab node kubeadm-cp
grep -E '^\[[a-z-]+\]' /root/init.log | cut -d' ' -f1 | uniq -c
mkdir -p ~/.kube && cp /etc/kubernetes/admin.conf ~/.kube/config
kubectl get nodes                       # NotReady: no CNI yet
ls /etc/kubernetes /etc/kubernetes/manifests
kubectl -n kube-system get pods
```

The node is `NotReady`, and once the CoreDNS Pods appear they stay `Pending`, as kubeadm said: there is no Pod
network yet. kube-proxy is failing
too, and that one is about this lab, not kubeadm. The loop waits up to a minute for its first attempt:

```bash
# on the node: ./lab node kubeadm-cp
for i in $(seq 30); do kubectl -n kube-system logs daemonset/kube-proxy --tail=2 2>/dev/null | grep . && break; sleep 2; done
```

`permission denied` on `nf_conntrack_max`. kube-proxy sizes the kernel's connection-tracking table, which the whole
machine shares, and a container may not change it. On a real node this works. The fix is still worth knowing:
kube-proxy's settings are in the ConfigMap `kube-proxy` in `kube-system`, and its Pods read them only when they start.
`maxPerCore: 0` tells it to leave the table alone:

```bash
# on the node: ./lab node kubeadm-cp
kubectl -n kube-system get configmap kube-proxy -o yaml | grep -A2 '^    conntrack:'
kubectl -n kube-system get configmap kube-proxy -o yaml | sed 's/maxPerCore: null/maxPerCore: 0/' | kubectl replace -f -
kubectl -n kube-system rollout restart daemonset kube-proxy
kubectl -n kube-system rollout status daemonset kube-proxy --timeout=2m
```

**Install a CNI.** The lab saved kind's own small CNI, kindnet, at `/root/cni.yaml`, so this step works offline. Its
Pod range matches the one you gave `kubeadm init`:

```bash
# on the node: ./lab node kubeadm-cp
grep -A1 POD_SUBNET /root/cni.yaml
kubectl apply -f /root/cni.yaml
kubectl wait --for=condition=Ready node/kubeadm-cp --timeout=2m
kubectl -n kube-system rollout status deployment coredns --timeout=2m
ls /etc/cni/net.d
```

The kubelet reports `Ready` once a network configuration appears in `/etc/cni/net.d`. In the exam you install the CNI
the task names, usually from a URL. Check the Pod range it expects before you run `kubeadm init`, or tell it yours:

```text
kubectl apply -f https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml   # expects 10.244.0.0/16
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/<version>/manifests/tigera-operator.yaml
#   then Calico's custom-resources.yaml, whose IP pool defaults to 192.168.0.0/16
```

**Join the worker.** A join needs two things from the control plane. The token lets the new node authenticate to the
API server for long enough to get its own certificate. The CA certificate hash lets the node check that it is talking
to the right API server: it is a hash of the cluster CA's public key, so you can compute it yourself.

```bash
# on the node: ./lab node kubeadm-cp
kubeadm token list                      # the token from init expires after 24 hours
openssl x509 -pubkey -noout -in /etc/kubernetes/pki/ca.crt | openssl pkey -pubin -outform der | sha256sum | cut -d' ' -f1
kubeadm token create --print-join-command
```

In the exam you copy that last line and paste it, as root, on the worker. Here your machine passes it across, which is
the same as running it in `./lab node kubeadm-worker`:

```bash
join=$(docker exec kubeadm-cp kubeadm token create --print-join-command)
echo "$join"
docker exec kubeadm-worker sh -c "$join"
```

```bash
# on the node: ./lab node kubeadm-worker
ls /etc/kubernetes /etc/kubernetes/manifests    # a kubeconfig for the kubelet and the CA, and no static Pods
grep server: /etc/kubernetes/kubelet.conf
systemctl is-active kubelet
```

**Use the cluster.** A Pod on the worker, a Service in front of it, and a client that finds the Service by name:

```bash
# on the node: ./lab node kubeadm-cp
kubectl wait --for=condition=Ready node/kubeadm-worker --timeout=3m
kubectl get nodes -o wide
kubectl get csr                         # the worker's certificate requests, approved automatically
kubectl run web --image=registry.k8s.io/e2e-test-images/agnhost:2.53 --port=8080 -- netexec --http-port=8080
kubectl expose pod web --port=80 --target-port=8080
kubectl wait --for=condition=Ready pod/web --timeout=2m
kubectl get pod web -o wide             # on kubeadm-worker: the control plane has a NoSchedule taint
kubectl run client --image=busybox:1.37 --restart=Never -- sh -c 'nslookup web.default.svc.cluster.local; wget -qO- http://web/hostname; echo'
kubectl wait --for=jsonpath='{.status.phase}'=Succeeded pod/client --timeout=2m
kubectl logs client
```

That one answer proves the pieces you installed: CoreDNS resolved the name, kube-proxy turned the Service address into
the Pod's, and kindnet carried the packets between the nodes.

**A highly available control plane.** This cluster has one control plane node. For more, you need a stable address in
front of all of them, given to `kubeadm init` as `--control-plane-endpoint`. It goes into every kubeconfig and
certificate, so it must be there from the start: this cluster was built without one, and cannot grow more control
plane nodes. Walkthrough 13 builds a cluster with three.

```text
# A load balancer or DNS name in front of all the control plane nodes:
kubeadm init --control-plane-endpoint=k8s-api.example.com:6443 --upload-certs --pod-network-cidr=10.244.0.0/16
# init prints two join commands. On each extra control plane node:
kubeadm join k8s-api.example.com:6443 --token <token> --discovery-token-ca-cert-hash sha256:<hash> \
    --control-plane --certificate-key <key>
# --upload-certs stores the CA and keys in the cluster, encrypted, for two hours. To upload them again:
kubeadm init phase upload-certs --upload-certs
```

With stacked etcd, each control plane node also runs an etcd member, and etcd needs a majority to accept writes. Three
nodes survive the loss of one, five survive two, and four are no better than three. The other choice, external etcd,
puts etcd on its own machines. Only one controller manager and one scheduler act at a time; the others wait, and a
Lease records which one leads. Every API server also keeps a Lease of its own, so with three control plane nodes you
would see three `apiserver-` Leases:

```bash
# on the node: ./lab node kubeadm-cp
kubectl -n kube-system get lease
kubectl -n kube-system get lease kube-scheduler -o jsonpath='{.spec.holderIdentity}{"\n"}'
```

To take a node out of a cluster: `kubectl drain` it, `kubectl delete node` it, then run `kubeadm reset` on it, which
undoes what `kubeadm init` or `kubeadm join` did on that machine.

Check yourself:

1. Which `kubeadm init` flag must agree with your CNI, and what do the nodes and CoreDNS do until a CNI is installed?
2. A join command carries a token and a CA certificate hash. What does each one prove, and to whom?
3. The token from `kubeadm init` has expired. How do you join a new node?
4. Where does kube-proxy keep its settings, and what must you do after changing them?
5. Why must a cluster that may need more control plane nodes be created with `--control-plane-endpoint`?
6. Why do highly available control planes have three or five nodes, rather than two or four?

Then practise: `./lab begin cka-20` (join a node with kubeadm), `./lab begin cka-23` (install a Pod network on a new
cluster), walkthrough 12, which upgrades a kubeadm cluster, and walkthrough 13, which builds a highly available
control plane.

Clean up:

```bash
./lab kubeadm down
```
