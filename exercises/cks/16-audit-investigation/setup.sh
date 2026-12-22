# shellcheck shell=bash
new_ns cks-16
d="$ROOT/work/cks-16"; rm -rf "$d"; mkdir -p "$d"
n=0
ev() { # verb resource namespace name user ip code
  n=$((n + 1))
  jq -cn --arg ts "$(printf '2026-12-21T02:%02d:%02d.000000Z' $((n / 60 % 60)) $((n % 60)))" --arg v "$1" --arg r "$2" --arg ns "$3" --arg n "$4" --arg u "$5" --arg ip "$6" --argjson c "$7" --arg id "$RANDOM$RANDOM" '{
    kind: "Event", apiVersion: "audit.k8s.io/v1", level: "Metadata", auditID: $id, stage: "ResponseComplete",
    requestURI: "/api/v1/namespaces/\($ns)/\($r)/\($n)", verb: $v,
    user: { username: $u, groups: ["system:authenticated"] }, sourceIPs: [$ip], userAgent: "kubectl/v1.37.0",
    objectRef: { resource: $r, namespace: $ns, name: $n, apiVersion: "v1" }, responseStatus: { code: $c },
    requestReceivedTimestamp: $ts }'
}
{
  for i in $(seq 1 60); do
    ev get configmaps payments settings system:serviceaccount:payments:api 10.244.1.$((i % 20 + 2)) 200
    ev list pods payments "" alex@example.com 192.168.10.14 200
  done
  ev get secrets payments db-creds system:serviceaccount:payments:api 10.244.1.7 200
  ev delete secrets payments db-creds intern@example.com 192.168.10.77 403
  ev delete secrets staging db-creds ci-bot@example.com 10.0.5.12 200
  ev get secrets payments db-creds sam@example.com 172.16.4.20 200
  ev delete secrets payments db-creds sam@example.com 172.16.4.20 200
  ev get secrets payments db-creds system:serviceaccount:payments:api 10.244.1.7 404
  for i in $(seq 1 40); do ev list secrets kube-system "" system:kube-controller-manager 172.18.0.3 200; done
} >"$d/audit.log"
