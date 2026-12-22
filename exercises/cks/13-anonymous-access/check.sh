# shellcheck shell=bash
# Anonymous users cannot run "can-i" themselves, so ask the API server on their behalf.
anon() {
  kubectl create -o jsonpath='{.status.allowed}' -f - <<YAML
apiVersion: authorization.k8s.io/v1
kind: SubjectAccessReview
spec:
  user: system:anonymous
  groups: [system:unauthenticated]
  resourceAttributes: { verb: $1, resource: $2, namespace: "${3:-}" }
YAML
}
eq "anonymous cannot list Pods in cks-13" false anon list pods cks-13
eq "anonymous cannot list Services anywhere" false anon list services
eq "anonymous cannot list nodes" false anon list nodes
left() { kubectl get clusterrolebindings,rolebindings -A -o json | jq -r '[.items[] | select(.metadata.name != "system:public-info-viewer" and .metadata.name != "kubeadm:bootstrap-signer-clusterinfo") | select(any(.subjects[]?; .name == "system:anonymous" or .name == "system:unauthenticated")) | .metadata.name] | join(" ")'; }
eq "no other binding names anonymous or unauthenticated" "" left
ok "system:public-info-viewer is still there" kubectl get clusterrolebinding system:public-info-viewer
eq "developers can still view cks-13" yes kubectl auth can-i list pods -n cks-13 --as=jo --as-group=developers
finish
