title: TLS on a Gateway
domain: Network Security and Policy
minutes: 12
targets: local aks
namespace: ckne-03
---
# TLS on a Gateway

Service `web` runs in namespace `ckne-03`.

1. Create a certificate for `tls.example.com` in a TLS Secret `web-tls`.
2. Create a Gateway `edge` in `ckne-03` (class `traefik`) with an HTTPS listener on port 8443 for that host,
   which terminates TLS with your certificate.
3. Attach an HTTPRoute `web` that sends traffic to Service `web`.

Port 8443 is Traefik's internal HTTPS port. Outside the cluster it is 9443 locally and 443 on AKS:
`curl -kv --connect-to ::localhost:9443 https://tls.example.com/hostname`
