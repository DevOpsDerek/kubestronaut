# shellcheck shell=bash
pod_nodes_labelled() {
  local n
  # Skip Pods that are shutting down after a rollout.
  for n in $(kubectl -n cks-12 get pods -l app=untrusted -o json | jq -r '.items[] | select(.metadata.deletionTimestamp == null) | .spec.nodeName'); do
    [[ $(kubectl get node "$n" -o jsonpath='{.metadata.labels.sandbox}') == true ]] || return 1
  done
}
eq "one node is labelled sandbox=true" 1 sh -c "kubectl get nodes -l sandbox=true -o name | wc -l | tr -d ' '"
eq "RuntimeClass uses handler runc" runc kubectl get runtimeclass sandboxed -o jsonpath='{.handler}'
eq "RuntimeClass schedules onto sandbox nodes" true kubectl get runtimeclass sandboxed -o jsonpath='{.scheduling.nodeSelector.sandbox}'
eq "Deployment uses the RuntimeClass" sandboxed kubectl -n cks-12 get deploy untrusted -o jsonpath='{.spec.template.spec.runtimeClassName}'
ok "rollout finished" kubectl -n cks-12 rollout status deploy/untrusted --timeout=30s
eq "2 Pods ready" 2 kubectl -n cks-12 get deploy untrusted -o jsonpath='{.status.readyReplicas}'
ok "every Pod is on a sandbox node" pod_nodes_labelled
finish
