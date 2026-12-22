title: Remove access for unauthenticated users
domain: Cluster Hardening
minutes: 7
targets: local aks
namespace: cks-13
---
# Remove access for unauthenticated users

Someone made parts of the API readable without logging in. Find every RoleBinding and ClusterRoleBinding that
grants permissions to the user `system:anonymous` or the group `system:unauthenticated`, and remove them.

- Keep Kubernetes' own bindings: `system:public-info-viewer` (health and version checks) and, on kubeadm clusters,
  `kubeadm:bootstrap-signer-clusterinfo` in `kube-public` (lets joining nodes read the `cluster-info` ConfigMap).
- Keep bindings for real users and groups, such as group `developers`.

Hint: `kubectl get clusterrolebindings,rolebindings -A -o json | jq` and look at `.subjects`.
