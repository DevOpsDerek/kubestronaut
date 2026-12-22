# shellcheck shell=bash
spec_images() { kubectl -n cks-19 get deploy frontend -o json | jq -r '.spec.template.spec | [(.initContainers // [])[], .containers[]] | .[].image'; }
ok "every image uses @sha256:" sh -c "! kubectl -n cks-19 get deploy frontend -o json | jq -r '.spec.template.spec | [(.initContainers // [])[], .containers[]] | .[].image' | grep -v '@sha256:[0-9a-f]\{64\}$'"
eq "the Deployment is ready on the new spec" "1 1" kubectl -n cks-19 get deploy frontend -o jsonpath='{.status.updatedReplicas} {.status.readyReplicas}'
digests() { spec_images | sed 's/.*@//' | sort; }
running() { kubectl -n cks-19 get pods -l app=frontend --field-selector status.phase=Running -o json | jq -r '[.items[0].status | (.initContainerStatuses // [])[], .containerStatuses[]] | .[].imageID' | sed 's/.*@//' | sort; }
eq "the digests match what was running" "$(running)" digests
eq "same repositories as before" "busybox registry.k8s.io/e2e-test-images/agnhost traefik/whoami" sh -c "kubectl -n cks-19 get deploy frontend -o json | jq -r '.spec.template.spec | [(.initContainers // [])[], .containers[]] | .[].image' | sed 's/@.*//; s/:[^/]*\$//; s|^docker.io/library/||; s|^docker.io/||' | sort | tr '\n' ' ' | sed 's/ \$//'"
finish
