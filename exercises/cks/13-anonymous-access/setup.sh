# shellcheck shell=bash
new_ns cks-13
kubectl apply -f - <<'YAML'
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata: { name: cks-13-peek }
rules: [{ apiGroups: [""], resources: [pods, services, nodes], verbs: [get, list] }]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata: { name: cks-13-monitoring }
roleRef: { apiGroup: rbac.authorization.k8s.io, kind: ClusterRole, name: cks-13-peek }
subjects: [{ apiGroup: rbac.authorization.k8s.io, kind: Group, name: system:unauthenticated }]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: { name: public-read, namespace: cks-13 }
roleRef: { apiGroup: rbac.authorization.k8s.io, kind: ClusterRole, name: view }
subjects:
  - { apiGroup: rbac.authorization.k8s.io, kind: Group, name: developers }
  - { apiGroup: rbac.authorization.k8s.io, kind: User, name: system:anonymous }
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata: { name: team-view, namespace: cks-13 }
roleRef: { apiGroup: rbac.authorization.k8s.io, kind: ClusterRole, name: view }
subjects: [{ apiGroup: rbac.authorization.k8s.io, kind: Group, name: developers }]
YAML
