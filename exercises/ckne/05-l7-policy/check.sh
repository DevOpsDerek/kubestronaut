# shellcheck shell=bash
code() { kubectl -n ckne-05 exec "$1" -- curl -s -m 3 -o /dev/null -w '%{http_code}' "http://api$2"; }
eq "client may GET /hostname" 200 code client /hostname
eq "client gets 403 on other paths" 403 code client /clientip
eq "intruder gets no connection" 000 code intruder /hostname
finish
