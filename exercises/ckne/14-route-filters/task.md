title: Redirects, rewrites and headers
domain: Advanced Traffic Management
minutes: 9
targets: local aks
namespace: ckne-14
---
# Redirects, rewrites and headers

Service `api` runs in namespace `ckne-14`. Create an HTTPRoute `api` on Gateway `traefik-gateway` (namespace `traefik`) for
host `filters.example.com`:

- `/v1/...` goes to Service `api` with the `/v1` prefix removed, and with the request header `x-from: gateway` added
- `/old` answers with a 301 redirect to `/v1/`
