# shellcheck shell=bash
on_node "$CP_NODE" mkdir -p /etc/kubernetes/audit /var/log/kubernetes/audit
on_node "$CP_NODE" tee /etc/kubernetes/audit/policy.yaml <<'YAML'
apiVersion: audit.k8s.io/v1
kind: Policy
rules:
  - level: Metadata
    resources: [{ group: "", resources: [secrets] }]
  - level: None
YAML

# Edit the static Pod manifest. By hand you would use vi; back it up OUTSIDE the manifests directory.
# shellcheck disable=SC2016 # the variables are meant to expand on the node
on_node "$CP_NODE" sh -c '
  f=/etc/kubernetes/manifests/kube-apiserver.yaml
  sed -e "s|^    - kube-apiserver\$|&\n    - --audit-policy-file=/etc/kubernetes/audit/policy.yaml\n    - --audit-log-path=/var/log/kubernetes/audit/audit.log\n    - --audit-log-maxage=7\n    - --audit-log-maxbackup=2|" \
    -e "s|^    volumeMounts:|&\n    - { name: audit-policy, mountPath: /etc/kubernetes/audit, readOnly: true }\n    - { name: audit-log, mountPath: /var/log/kubernetes/audit }|" -e "s|^  volumes:|&\n  - { name: audit-policy, hostPath: { path: /etc/kubernetes/audit, type: DirectoryOrCreate } }\n  - { name: audit-log, hostPath: { path: /var/log/kubernetes/audit, type: DirectoryOrCreate } }|" $f >/tmp/api.yaml && cp /tmp/api.yaml $f'
wait_api
