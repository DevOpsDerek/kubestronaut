# shellcheck shell=bash
code() { kubectl -n ckne-10 exec "$1" -c c -- curl -s -m 4 -o /dev/null -w '%{http_code}' "http://api$2"; }
# Istio sends new policies to the sidecars in the background, which can take a few minutes on a busy cluster.
# Even then, a connection a sidecar opened before the change keeps the old rules until Envoy drains it, and each
# sidecar thread has its own connections: so results can flip for a while. Wait for five clean rounds in a row.
settled() { [[ $(code client /clientip) == 403 && $(code intruder /hostname) == 403 && $(code legacy /hostname) == 000 ]]; }
steady() { local i; for i in 1 2 3 4 5; do settled || return 1; done; }
if kubectl -n ckne-10 get authorizationpolicy api >/dev/null 2>&1; then retry 180 steady || true; fi
eq "mTLS is strict" STRICT kubectl -n ckne-10 get peerauthentication default -o jsonpath='{.spec.mtls.mode}'
eq "client may GET /hostname" 200 code client /hostname
eq "client is refused on other paths" 403 code client /clientip
eq "intruder is refused" 403 code intruder /hostname
eq "legacy cannot connect without mTLS" 000 code legacy /hostname
finish
