# Cluster components

`./lab up` installs Cilium, the Gateway API resources, Traefik and (locally) metrics-server. The rest is
optional, because each one uses memory that a laptop may not have to spare.

```bash
./lab addon falco
```

| Add-on | Relevant to | How to look at it (inside `./lab shell`) |
|---|---|---|
| `cert-manager` | CKNE, CKS: certificates for Ingress and Gateways | `kubectl get certificates -A` |
| `istio` | CKNE, CKS, KCSA: mTLS and authorization | `kubectl get peerauthentications,authorizationpolicies -A` |
| `kyverno` | CKS, KCSA: policy as code | `kubectl get validatingpolicies`, `kubectl get policyreport -A` |
| `falco` | CKS, KCSA: runtime threat detection | `kubectl -n falco logs ds/falco -c falco -f` |
| `trivy` | CKS, KCSA: vulnerability and misconfiguration reports | `kubectl get vulnerabilityreports -A` |
| `monitoring` | CKNE, KCNA: Prometheus and Grafana | `kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80` |
| `hubble-ui` | CKNE: map of network flows | `kubectl -n kube-system port-forward svc/hubble-ui 12000:80` |
| `multus` | CKNE: Pods with several interfaces | `kubectl get network-attachment-definitions -A` |

**On a laptop, run only one of `falco`, `trivy` and `monitoring` at a time.** Together they can overload the cluster
until its API server stops responding. Uninstall one before you add the next.

`monitoring` is the largest; allow at least 1 GB for it. The Grafana user is `admin`, and this prints the
password:

```bash
kubectl -n monitoring get secret monitoring-grafana -o jsonpath='{.data.admin-password}' | base64 -d
```

To remove one: `helm uninstall <release> -n <namespace>` (`helm list -A` shows both), or recreate the cluster.
Some leave cluster-wide objects behind. After removing Kyverno, delete the webhook configuration
`kyverno-cleanup-validating-webhook-cfg`, which refuses requests once nothing answers it, and the Kyverno CRDs
(`kubectl get crd -o name | grep kyverno`).

## Upgrading or adding one

Versions are pinned in [versions.env](../versions.env). Change one, run `./lab up` to apply it, and then
`./lab test` to confirm that the exercises still work.

To add a component, write an `addon_<name>` function in [scripts/addons.sh](../scripts/addons.sh) and add the
name to `ADDONS` in the same file.
