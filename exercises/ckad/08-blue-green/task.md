title: Blue/green switch
domain: Application Deployment
minutes: 6
targets: local aks
namespace: ckad-08
---
# Blue/green switch

Service `web` in namespace `ckad-08` sends traffic to Deployment `web-blue` (label `version: blue`).

1. Create Deployment `web-green`: the same image, arguments and 2 replicas, with labels `app: web` and
   `version: green`.
2. Once it is ready, switch the Service to it, so that no request reaches blue.
3. Keep blue running for a quick way back.
