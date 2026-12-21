# shellcheck shell=bash
ok "the whole file is valid" kubectl apply --dry-run=server -f "$ROOT/work/ckad-09/app.yaml"
eq "CronJob exists" "0 3 * * *" kubectl -n ckad-09 get cronjob tidy -o jsonpath='{.spec.schedule}'
eq "Ingress routes to the Service" "old.example.com web 80" kubectl -n ckad-09 get ingress web -o jsonpath='{.spec.rules[0].host} {.spec.rules[0].http.paths[0].backend.service.name} {.spec.rules[0].http.paths[0].backend.service.port.number}'
finish
