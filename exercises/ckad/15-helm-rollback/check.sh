# shellcheck shell=bash
eq "the broken tag was found" 2.99-hotfix kubectl -n ckad-15 get cm answer -o jsonpath='{.data.tag}'
eq "the release is back on the working image" registry.k8s.io/e2e-test-images/agnhost:2.53 kubectl -n ckad-15 get deploy shop -o jsonpath='{.spec.template.spec.containers[0].image}'
eq "it kept 3 replicas from revision 2" "3" kubectl -n ckad-15 get deploy shop -o jsonpath='{.status.readyReplicas}'
ok "it was a Helm rollback (revision 4 or later)" test "$(helm -n ckad-15 status shop -o json | jq .version)" -ge 4
finish
