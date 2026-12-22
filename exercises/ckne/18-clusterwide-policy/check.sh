# shellcheck shell=bash
conn() { kubectl -n "$1" exec client -- /agnhost connect "api.$2:8080" --timeout=2s; }
ok "the cluster-wide policy exists" kubectl get ciliumclusterwidenetworkpolicy no-dev-to-prod
no "dev cannot reach prod" conn ckne-18 ckne-18-prod
ok "stage still reaches prod" retry 5 conn ckne-18-stage ckne-18-prod
ok "prod still reaches itself" conn ckne-18-prod ckne-18-prod
ok "dev still reaches stage" conn ckne-18 ckne-18-stage
ok "dev still reaches its own api" conn ckne-18 ckne-18
finish
