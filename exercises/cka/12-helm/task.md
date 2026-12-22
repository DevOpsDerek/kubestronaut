title: Install, upgrade and remove Helm releases
domain: Cluster Architecture, Installation & Configuration
minutes: 7
targets: local aks
namespace: cka-12
---
# Install, upgrade and remove Helm releases

A Helm chart is in `work/cka-12/webapp`. Namespace `cka-12` already has a release called `old`.

1. Install the chart as release `web` in namespace `cka-12`, with **2** replicas and a Service of type
   **NodePort**. Set these with `--set` or a values file, not by editing the chart.
2. Upgrade `web` to **3** replicas. The Service must stay NodePort.
3. Uninstall release `old`.

Hint: `helm show values work/cka-12/webapp` lists the values you can set.
