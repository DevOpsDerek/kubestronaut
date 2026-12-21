# shellcheck shell=bash
tmp=$(mktemp -d)
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=secure.example.com" \
  -addext "subjectAltName=DNS:secure.example.com" -keyout "$tmp/tls.key" -out "$tmp/tls.crt"
kubectl -n cks-06 create secret tls web-tls --cert="$tmp/tls.crt" --key="$tmp/tls.key"
rm -rf "$tmp"
kubectl -n cks-06 create ingress web --class=traefik --rule="secure.example.com/*=web:80,tls=web-tls"
sleep 5
