# shellcheck shell=bash
sa=system:serviceaccount:ckad-16:reporter
eq "reporter can list ConfigMaps" yes kubectl auth can-i list configmaps -n ckad-16 --as $sa
eq "reporter cannot list Secrets" no kubectl auth can-i list secrets -n ckad-16 --as $sa
eq "reporter cannot change ConfigMaps" no kubectl auth can-i update configmaps -n ckad-16 --as $sa
eq "default does not automount tokens" false kubectl -n ckad-16 get sa default -o jsonpath='{.automountServiceAccountToken}'
eq "the Deployment uses reporter" reporter kubectl -n ckad-16 get deploy reporter -o jsonpath='{.spec.template.spec.serviceAccountName}'
eq "a projected token for vault, 3600s" "vault 3600" sh -c "kubectl -n ckad-16 get deploy reporter -o json | jq -r '[.spec.template.spec.volumes[]?.projected.sources[]?.serviceAccountToken | select(.)] | .[0] | \"\(.audience) \(.expirationSeconds)\"'"
aud() { kubectl -n ckad-16 exec deploy/reporter -- cat /var/run/secrets/vault/token | cut -d. -f2 | tr '_-' '/+' | { b=$(cat); while (( ${#b} % 4 )); do b+='='; done; echo "$b"; } | base64 -d 2>/dev/null | jq -r '.aud[0]'; }
eq "the token file is for audience vault" vault aud
finish
