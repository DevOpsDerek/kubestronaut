# shellcheck shell=bash
router_up >/dev/null
# Start from no BGP configuration and no address pools: only this exercise and walkthrough ckne 9 use them.
kubectl delete ciliumbgpclusterconfigs,ciliumbgppeerconfigs,ciliumbgpadvertisements,ciliumloadbalancerippools \
  --all >/dev/null
new_ns ckne-22
kubectl -n ckne-22 create configmap router --from-literal=address="$(router_ip)" --from-literal=asn="$ROUTER_ASN"
for app in shop other; do
  kubectl -n ckne-22 create deployment "$app" --image=registry.k8s.io/e2e-test-images/agnhost:2.53 \
    -- /agnhost netexec --http-port=8080
  kubectl -n ckne-22 expose deployment "$app" --type=LoadBalancer --port=80 --target-port=8080
done
kubectl -n ckne-22 scale deployment shop --replicas=2
kubectl -n ckne-22 rollout status deployment shop --timeout=120s
