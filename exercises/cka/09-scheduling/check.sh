# shellcheck shell=bash
j() { kubectl -n cka-09 get deploy spread -o json | jq -e "$1"; }
eq "2 replicas are ready" 2 kubectl -n cka-09 get deploy spread -o jsonpath='{.status.readyReplicas}'
eq "they are on different nodes" 2 sh -c "kubectl -n cka-09 get pods -o jsonpath='{range .items[*]}{.spec.nodeName}{\"\\n\"}{end}' | sort -u | grep -c ."
ok "the rule is a hard one" j '.spec.template.spec | (.affinity.podAntiAffinity.requiredDuringSchedulingIgnoredDuringExecution // [] | length > 0) or any(.topologySpreadConstraints[]?; .whenUnsatisfiable=="DoNotSchedule")'
ok "the taint is tolerated" j 'any(.spec.template.spec.tolerations[]?; .key=="dedicated" and (.operator=="Exists" or .value=="infra") and (.effect=="NoSchedule" or .effect==null))'
ok "limited to linux nodes" j '.spec.template.spec | (.nodeSelector["kubernetes.io/os"]=="linux") or ([.affinity.nodeAffinity.requiredDuringSchedulingIgnoredDuringExecution.nodeSelectorTerms[]?.matchExpressions[]?|select(.key=="kubernetes.io/os" and .values==["linux"])]|length>0)'
finish
