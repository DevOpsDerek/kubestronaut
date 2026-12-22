# 10. How Kubernetes is extended: CRI, CNI, CSI, CRDs and operators

Exam domain: Cluster Architecture, Installation and Configuration (extension interfaces, CRDs and operators).

Kubernetes does not run containers, wire up networks or create disks itself. It defines interfaces and lets plugins
do the work: the CRI for container runtimes, the CNI for networking and the CSI for storage. And it lets you add your
own object types with CustomResourceDefinitions. Find each one on the lab cluster:

```bash
kubectl create namespace walk
kubectl get nodes -o wide | awk '{print $1, $NF}'           # the container runtime behind the CRI, per node
kubectl get csidrivers                                      # none here; AKS has disk.csi.azure.com and file.csi.azure.com
kubectl get storageclass                                    # this one uses a provisioner that is not CSI
kubectl get apiservices | grep -v Local                     # metrics-server adds an API: that is how kubectl top works
kubectl get crds | wc -l                                    # object types added by Cilium, the Gateway API and Traefik
kubectl api-resources --api-group=cilium.io | head -n 6
```

On a node, the kubelet talks to the runtime through a socket, and the runtime calls the CNI plugin named in the first
file it finds in `/etc/cni/net.d/` every time a Pod sandbox is created:

```bash
# on the node: ./lab node kubestronaut-worker
cat /etc/crictl.yaml                                        # where crictl finds the runtime's socket
grep containerRuntimeEndpoint /var/lib/kubelet/config.yaml  # the same socket, for the kubelet
ls /etc/cni/net.d/                                          # one file: Cilium's
cat /etc/cni/net.d/05-cilium.conflist
ls /opt/cni/bin/                                            # the plugin binaries
```

A node whose CNI configuration is missing stays `NotReady`, with "network plugin not ready" or "cni plugin not
initialized" in `kubectl describe node`. Installing a CNI, usually with a manifest or a Helm chart, writes that file.

**Your own object type.** A CustomResourceDefinition adds a new kind to the API, with a schema the API server enforces:

```bash
kubectl apply -f - <<'YAML'
apiVersion: apiextensions.k8s.io/v1
kind: CustomResourceDefinition
metadata: { name: backups.walk.example.com }
spec:
  group: walk.example.com
  scope: Namespaced
  names: { kind: Backup, plural: backups, singular: backup, shortNames: [bk] }
  versions:
  - name: v1
    served: true
    storage: true
    schema:
      openAPIV3Schema:
        type: object
        properties:
          spec:
            type: object
            required: [schedule]
            properties:
              schedule: { type: string }
              retainDays: { type: integer, minimum: 1, default: 7 }
    additionalPrinterColumns:
    - { name: Schedule, type: string, jsonPath: .spec.schedule }
    - { name: Retain, type: integer, jsonPath: .spec.retainDays }
YAML
kubectl wait --for=condition=Established crd/backups.walk.example.com --timeout=30s
kubectl api-resources --api-group=walk.example.com
sleep 3                                                     # the schema takes a moment to be published
kubectl explain backup.spec
```

Now use it like any built-in kind:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: walk.example.com/v1
kind: Backup
metadata: { name: nightly }
spec: { schedule: "0 2 * * *" }
YAML
kubectl -n walk get bk                                      # the printer columns; retainDays got its default
kubectl -n walk apply -f - <<'YAML'
apiVersion: walk.example.com/v1
kind: Backup
metadata: { name: broken }
spec: { retainDays: 0 }
YAML
```

The second one is rejected: `schedule` is required and `retainDays` must be at least 1. The API server checks the
schema, but nothing acts on a Backup yet. That is the job of an **operator**: a controller, usually a Deployment, that
watches its custom resources and makes the real world match them. Cilium is one:

```bash
kubectl -n kube-system get deployment cilium-operator
kubectl get ciliumidentities | head -n 4                   # objects the operator and agents manage for you
```

Deleting a CRD deletes every object of that kind with it, in every namespace.

Check yourself:

1. Which interface would a new storage vendor implement, and which a new container runtime?
2. A new node stays `NotReady` and `describe` mentions the network plugin. Where do you look on the node?
3. What does a CRD give you on its own, and what does an operator add?
4. How do you find the fields a custom resource accepts?

Then practise: `./lab begin cka-13` (work with custom resources).

Clean up:

```bash
kubectl delete namespace walk
kubectl delete crd backups.walk.example.com
```
