# shellcheck shell=bash
eq "the name was found" inventroy kubectl -n ckne-19 get cm answer -o jsonpath='{.data.name}'
ok "Service inventroy exists in ckne-19" kubectl -n ckne-19 get svc inventroy
eq "app was not changed" "$(printf inventroy | base64)" kubectl -n ckne-19 get pod app -o jsonpath='{.spec.containers[0].env[0].value}'
working() { kubectl -n ckne-19 logs app --tail=2 | grep -qx OK; }
ok "app's calls now succeed" retry 30 working
finish
