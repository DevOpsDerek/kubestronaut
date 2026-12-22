# shellcheck shell=bash
d="$ROOT/work/cks-17"
ok "1. base image has a version" sh -c "grep -E '^FROM ' '$d/Dockerfile' | grep -vqE ':latest|^FROM [^:]+$'"
no "2. nothing is piped into a shell" grep -qE '\|\s*(ba)?sh' "$d/Dockerfile"
no "3. no credential in the Dockerfile" grep -q tok_live "$d/Dockerfile"
eq "4. the last USER is 10001" 10001 sh -c "grep -E '^USER ' '$d/Dockerfile' | tail -1 | awk '{print \$2}'"
j() { kubectl -n cks-17 get deploy api -o json | jq -r ".spec.template.spec | $1"; }
eq "5. image busybox:1.37" busybox:1.37 j '.containers[0].image'
eq "6. not privileged" false j '.containers[0].securityContext.privileged // false'
eq "7. no hostPID" false j '.hostPID // false'
eq "8. runAsNonRoot as 10001" "true 10001" j '[.securityContext // {}, .containers[0].securityContext // {}] | add | "\(.runAsNonRoot) \(.runAsUser)"'
ok "the file matches what is applied" kubectl diff -f "$d/deploy.yaml"
eq "the Pod is ready" 1 kubectl -n cks-17 get deploy api -o jsonpath='{.status.readyReplicas}'
finish
