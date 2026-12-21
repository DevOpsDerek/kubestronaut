# shellcheck shell=bash
eq "Secret has the right type" kubernetes.io/tls kubectl -n cks-06 get secret web-tls -o jsonpath='{.type}'
ok "HTTPS reaches the app" web_tls secure.example.com /hostname
eq "your certificate is served" secure.example.com served_cn secure.example.com /hostname
finish
