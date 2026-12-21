title: Automatic certificates for a Gateway
domain: Network Security and Policy
minutes: 12
targets: local aks
namespace: ckne-12
---
# Automatic certificates for a Gateway

cert-manager is installed (the setup did that). Service `web` runs in namespace `ckne-12`.

1. Create a self-signed Issuer `selfsigned`.
2. Create a Certificate `web` for `auto.example.com` that cert-manager stores in Secret `web-tls`.
3. Create a Gateway `edge` (class `traefik`, HTTPS on port 8443, same host) that uses that Secret, and an
   HTTPRoute `web` to Service `web`.
