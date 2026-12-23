title: Find a banned package with an SBOM
domain: Supply Chain Security
minutes: 8
targets: local
namespace: cks-22
---
# Find a banned package with an SBOM

Namespace `cks-22` runs three Deployments: `web`, `cache` and `queue`. Two SBOM tools are installed on the control
plane node, `kubestronaut-control-plane`: `trivy`, and the Kubernetes project's `bom`. Open a shell there with
`./lab node kubestronaut-control-plane`, the lab's version of `ssh`.

Your security team has banned version `3.3.1-r3` of the `libcrypto3` package.

1. Find the Deployment whose image contains `libcrypto3` version `3.3.1-r3`, and scale it to 0 replicas. Leave the
   other two Deployments running.
2. On the control plane node, save a software bill of materials (SBOM) of that Deployment's image, in SPDX JSON
   format, at `/opt/sbom/banned.spdx.json`.
3. Save an SBOM of the `web` Deployment's image, in CycloneDX format, at `/opt/sbom/web.cdx.json`.

Use either tool where it can do the job: `bom` writes only SPDX. Scan the images exactly as the Deployments name
them. The node has no `jq`, but `grep` and `bom document query` are enough.
