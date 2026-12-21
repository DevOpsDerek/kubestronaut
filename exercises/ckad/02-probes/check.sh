# shellcheck shell=bash
c() { kubectl -n ckad-02 get deploy api -o jsonpath="{.spec.template.spec.containers[0]$1}"; }
eq "readiness probe" "/healthz 8080 5" c "['readinessProbe.httpGet.path','readinessProbe.httpGet.port','readinessProbe.periodSeconds']"
eq "liveness probe" "/healthz 8080 10" c "['livenessProbe.httpGet.path','livenessProbe.httpGet.port','livenessProbe.initialDelaySeconds']"
eq "requests" "50m 32Mi" c "['resources.requests.cpu','resources.requests.memory']"
eq "memory limit" 64Mi c .resources.limits.memory
ok "rollout finished" kubectl -n ckad-02 rollout status deploy/api --timeout=60s
finish
