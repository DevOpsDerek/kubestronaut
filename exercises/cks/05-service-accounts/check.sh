# shellcheck shell=bash
no "cluster-admin binding is gone" kubectl get clusterrolebinding cks-05-oops
no "default account cannot read secrets" kubectl auth can-i get secrets -n cks-05 --as=system:serviceaccount:cks-05:default
ok "worker can list configmaps" kubectl auth can-i list configmaps -n cks-05 --as=system:serviceaccount:cks-05:worker
no "worker cannot read secrets" kubectl auth can-i get secrets -n cks-05 --as=system:serviceaccount:cks-05:worker
no "worker has no access elsewhere" kubectl auth can-i list configmaps -n default --as=system:serviceaccount:cks-05:worker
ok "rollout finished" kubectl -n cks-05 rollout status deploy/worker --timeout=30s
eq "deployment uses it" worker kubectl -n cks-05 get deploy worker -o jsonpath='{.spec.template.spec.serviceAccountName}'
no "no token in the pod" kubectl -n cks-05 exec deploy/worker -- ls /var/run/secrets/kubernetes.io/serviceaccount/token
finish
