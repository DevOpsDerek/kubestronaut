# 1. Inside a node: the kubelet, the runtime and static Pods

Exam domain: Troubleshooting (cluster and node components), Cluster Architecture, Installation and Configuration.

Every node runs two things you must be able to inspect: the kubelet, which is a systemd service, and the container
runtime (containerd), which the kubelet drives through the CRI. Start with what the API server can tell you:

```bash
kubectl create namespace walk
kubectl get nodes -o wide                  # VERSION is the kubelet's version; CONTAINER-RUNTIME is the runtime's
kubectl describe node kubestronaut-worker | sed -n '/Conditions:/,/Addresses:/p'
kubectl get --raw /api/v1/nodes/kubestronaut-worker/proxy/healthz; echo
kubectl get --raw /api/v1/nodes/kubestronaut-worker/proxy/configz |
  jq '.kubeletconfig | {staticPodPath, cgroupDriver, containerRuntimeEndpoint, clusterDNS, authorization}'
```

The last two go through the API server to the kubelet itself: `configz` is the configuration it is running with. When
a node is `NotReady` the kubelet usually cannot answer, and you have to go onto the node.

**On the node.** On the local cluster, open a shell with `./lab node kubestronaut-worker`. On AKS, use
`kubectl debug node/<name> -it --image=busybox:1.37` and then `chroot /host`. Type `exit` to leave. In the exam you
`ssh` to the node and then `sudo -i`.

```bash
# on the node: ./lab node kubestronaut-worker
systemctl status kubelet --no-pager | head -n 5     # active (running)? enabled?
systemctl cat kubelet --no-pager | grep -E '^# /|ExecStart=|EnvironmentFile'
ps -o args= -C kubelet | tr ' ' '\n'                # the flags it is really running with
grep -E 'staticPodPath|cgroupDriver|clusterDNS' -A1 /var/lib/kubelet/config.yaml
journalctl -u kubelet --no-pager | tail -n 5        # the first place to look when a node is NotReady
crictl ps                                           # running containers, and the Pod each belongs to
crictl pods --namespace kube-system | head -n 5
```

The kubelet takes its settings from three places, and a broken node in the exam is nearly always one of them:

- the systemd unit and its drop-in files (`systemctl cat kubelet` lists them; on a kubeadm install they are in
  `/usr/lib/systemd/system/kubelet.service.d/`), which give the command line;
- the configuration file named by `--config`, usually `/var/lib/kubelet/config.yaml`;
- the kubeconfig named by `--kubeconfig`, `/etc/kubernetes/kubelet.conf`, which it uses to reach the API server.

After a fix, run `systemctl daemon-reload` if you changed a unit file, then `systemctl restart kubelet`, and check
`systemctl is-enabled kubelet` so that the fix survives a reboot.

The kubelet also runs Pods that have nothing to do with the API server: every manifest in its `staticPodPath`. That
is how the control plane runs. Make one on the worker (local cluster only, because AKS does not let you change node
files):

```bash
# on the node: ./lab node kubestronaut-worker
cat > /etc/kubernetes/manifests/static-web.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: static-web
  namespace: walk
spec:
  containers:
  - name: web
    image: nginx:1.27
YAML
```

Back in your own terminal, find it and try to delete it:

```bash
sleep 20
kubectl -n walk get pods -o wide        # static-web-kubestronaut-worker: the node's name is added to the name
kubectl -n walk get pod static-web-kubestronaut-worker -o jsonpath='{.metadata.ownerReferences[0].kind}{"\n"}'
kubectl -n walk delete pod static-web-kubestronaut-worker
sleep 10
kubectl -n walk get pods                # it is back
```

What you see in the API is a read-only **mirror Pod**, owned by the Node. Deleting it changes nothing on the node, so
the kubelet creates the mirror again: its `AGE` starts again, but `RESTARTS` stays at 0, because the container never
stopped. Only removing the file stops the Pod:

```bash
# on the node: ./lab node kubestronaut-worker
rm /etc/kubernetes/manifests/static-web.yaml
```

The control plane works the same way. When `kubectl` stops answering, for example after a bad edit to the API
server's manifest, the runtime and the log files on the node still work:

```bash
# on the node: ./lab node kubestronaut-control-plane
ls /etc/kubernetes/manifests
crictl ps --name kube-apiserver                    # the API server is just a container here
ls /var/log/pods | grep kube-apiserver             # its logs, readable when kubectl is not
crictl logs --tail 3 "$(crictl ps -q --name kube-apiserver)"
```

If the container keeps exiting, `crictl ps -a --name kube-apiserver` shows the exited attempts and `crictl logs <id>`
prints why. A YAML mistake that stops the kubelet from even creating the container shows up in
`journalctl -u kubelet` instead.

Check yourself:

1. A node is `NotReady`. Which two commands do you run first on that node?
2. You edited `/etc/kubernetes/manifests/kube-apiserver.yaml` and `kubectl` stopped answering. Where do you look?
3. Why does `kubectl delete pod` not remove a static Pod, and what does?
4. Which setting tells the kubelet where the static Pod manifests are, and in which file is it?

Then practise: `./lab begin cka-06` (a broken node), `cka-07` (a broken scheduler) and `cka-17` (a broken controller
manager).

Clean up: `kubectl delete namespace walk`
