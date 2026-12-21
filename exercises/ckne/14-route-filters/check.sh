# shellcheck shell=bash
body=$(web filters.example.com /v1/users) || true
ok "/v1 reaches the app" grep -q '^Hostname: api-' <<<"$body"
ok "prefix is removed" grep -q '^GET /users HTTP' <<<"$body"
ok "header is added" grep -qi '^x-from: gateway' <<<"$body"
eq "/old redirects permanently" 301 web filters.example.com /old -o /dev/null -w '%{http_code}'
ok "to /v1/" grep -qiE '^location: .*/v1/?.?$' <<<"$(web filters.example.com /old -D - -o /dev/null)"
finish
