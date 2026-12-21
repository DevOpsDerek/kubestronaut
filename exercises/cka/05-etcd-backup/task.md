title: Back up etcd
domain: Cluster Architecture, Installation & Configuration
minutes: 10
targets: local
namespace: cka-05
---
# Back up etcd

Save an etcd snapshot to `/var/lib/etcd/backup/snapshot.db` on the control plane node.

- `./lab node` opens a shell on that node. The certificates are in `/etc/kubernetes/pki/etcd`.
- `etcdctl` and `etcdutl` are not installed on the node, but they are inside the etcd Pod, which
  mounts `/var/lib/etcd`.

Then practise reading the snapshot's status. For the restore steps, see the comments in the solution.
