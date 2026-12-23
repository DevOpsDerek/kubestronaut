# shellcheck shell=bash
report=$(on_node "$CP_NODE" kube-bench run --targets master,etcd --check 1.1.13,1.2.6,1.2.7,1.2.8,1.2.15,1.3.2,1.4.1,2.2 \
  --noremediations --nosummary --nototals 2>/dev/null) || true
passed() { local id; for id; do grep -q "^\[PASS\] $id " <<<"$report" || return 1; done; }
ok "1.1.13: admin.conf and super-admin.conf are readable by their owner only" passed 1.1.13
ok "1.2.6, 1.2.7, 1.2.8: the API server authorises with Node and RBAC, not AlwaysAllow" passed 1.2.6 1.2.7 1.2.8
ok "1.2.15: the API server does not serve profiling data" passed 1.2.15
ok "1.3.2: the controller manager does not serve profiling data" passed 1.3.2
ok "1.4.1: the scheduler does not serve profiling data" passed 1.4.1
ok "2.2: etcd requires client certificates" passed 2.2
no "RBAC is enforced: a ServiceAccount with no roles cannot read Secrets" \
  kubectl auth can-i get secrets -n kube-system --as=system:serviceaccount:cks-20:default
ready() { [[ $(kubectl -n kube-system get pods -l tier=control-plane -o jsonpath='{range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' | sort -u) == True ]]; }
ok "every control plane component is running and ready" ready
finish
