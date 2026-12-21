title: Probes and resources
domain: Application Observability and Maintenance
minutes: 8
targets: local aks
namespace: ckad-02
---
# Probes and resources

Update Deployment `api` in namespace `ckad-02` (it listens on port 8080):

- readiness probe: HTTP GET `/healthz`, every 5 seconds
- liveness probe: HTTP GET `/healthz`, starting after 10 seconds
- requests of `50m` CPU and `32Mi` memory; a memory limit of `64Mi`
