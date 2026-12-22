title: Fix a Service that sends traffic nowhere
domain: Troubleshooting
minutes: 6
targets: local aks
namespace: cka-15
---
# Fix a Service that sends traffic nowhere

In namespace `cka-15`, Pod `client` cannot reach Service `api`:

    kubectl -n cka-15 exec client -- wget -qO- -T 3 http://api/hostname

Make that command print a Pod name. **Do not change Deployment `api`**: fix whatever else is wrong.
