title: Give an app its own identity and token
domain: Application Environment, Configuration and Security
minutes: 8
targets: local aks
namespace: ckad-16
---
# Give an app its own identity and token

In namespace `ckad-16`:

1. Create a ServiceAccount `reporter` that may **get and list ConfigMaps** in the namespace, and nothing else.
2. Stop the namespace's `default` ServiceAccount from mounting API tokens automatically.
3. Change Deployment `reporter` to use ServiceAccount `reporter`. Besides the usual API token, mount a
   projected token for audience `vault`, valid for **3600** seconds, at `/var/run/secrets/vault/token`.
