# shellcheck shell=bash
kubectl delete ciliumbgpclusterconfigs,ciliumbgppeerconfigs,ciliumbgpadvertisements,ciliumloadbalancerippools \
  --all --ignore-not-found >/dev/null
router_down >/dev/null
