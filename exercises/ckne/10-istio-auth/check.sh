# shellcheck shell=bash
code() { kubectl -n ckne-10 exec "$1" -c c -- curl -s -m 4 -o /dev/null -w '%{http_code}' "http://api$2"; }
# Istio sends new policies to the sidecars in the background, which can take a few minutes on a busy cluster.
settled() { [[ $(code client /clientip) == 403 && $(code intruder /hostname) == 403 && $(code legacy /hostname) == 000 ]]; }
if kubectl -n ckne-10 get authorizationpolicy api >/dev/null 2>&1; then retry 180 settled || true; fi
eq "mTLS is strict" STRICT kubectl -n ckne-10 get peerauthentication default -o jsonpath='{.spec.mtls.mode}'
eq "client may GET /hostname" 200 code client /hostname
eq "client is refused on other paths" 403 code client /clientip
eq "intruder is refused" 403 code intruder /hostname
eq "legacy cannot connect without mTLS" 000 code legacy /hostname
finish
