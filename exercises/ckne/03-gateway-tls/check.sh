# shellcheck shell=bash
eq "Gateway is programmed" True kubectl -n ckne-03 get gateway edge -o jsonpath='{.status.conditions[?(@.type=="Programmed")].status}'
eq "listener terminates TLS" "HTTPS web-tls" kubectl -n ckne-03 get gateway edge -o jsonpath='{.spec.listeners[0].protocol} {.spec.listeners[0].tls.certificateRefs[0].name}'
ok "HTTPS reaches the app" web_tls tls.example.com /hostname
eq "your certificate is served" tls.example.com served_cn tls.example.com /hostname
finish
