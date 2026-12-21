title: Ingress with TLS
domain: Cluster Setup
minutes: 10
targets: local aks
namespace: cks-06
---
# Ingress with TLS

Service `web` runs in namespace `cks-06`.

1. Create a self-signed certificate for `secure.example.com` and store it in a TLS Secret `web-tls`.
2. Create an Ingress `web` (class `traefik`) that serves the host over HTTPS with that certificate.

Try it on the local cluster:
`curl -kv --connect-to ::localhost:9443 https://secure.example.com/hostname`
