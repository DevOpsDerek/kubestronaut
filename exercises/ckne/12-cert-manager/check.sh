# shellcheck shell=bash
eq "Certificate is ready" True kubectl -n ckne-12 get certificate web -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
eq "Secret was issued by cert-manager" web kubectl -n ckne-12 get secret web-tls -o jsonpath='{.metadata.annotations.cert-manager\.io/certificate-name}'
eq "Gateway uses the Secret" web-tls kubectl -n ckne-12 get gateway edge -o jsonpath='{.spec.listeners[0].tls.certificateRefs[0].name}'
ok "HTTPS reaches the app" web_tls auto.example.com /hostname
eq "that certificate is served" auto.example.com served_cn auto.example.com /hostname
finish
