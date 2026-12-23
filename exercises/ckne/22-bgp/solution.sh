# shellcheck shell=bash
router=$(kubectl -n ckne-22 get configmap router -o jsonpath='{.data.address}')
kubectl apply -f - <<YAML
apiVersion: cilium.io/v2
kind: CiliumBGPClusterConfig
metadata: { name: ckne-22 }
spec:
  bgpInstances:
    - name: ckne-22
      localASN: 65001
      peers:
        - name: router
          peerASN: 65000
          peerAddress: $router
          peerConfigRef: { name: ckne-22 }
---
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata: { name: ckne-22 }
spec:
  families:
    - afi: ipv4
      safi: unicast
      advertisements: { matchLabels: { advertise: ckne-22 } }
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata: { name: ckne-22, labels: { advertise: ckne-22 } }
spec:
  advertisements:
    - advertisementType: PodCIDR
    - advertisementType: Service
      service: { addresses: [LoadBalancerIP] }
      selector: { matchLabels: { app: shop } }
---
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata: { name: ckne-22 }
spec:
  blocks: [{ start: 10.99.1.10, stop: 10.99.1.20 }]
  serviceSelector: { matchLabels: { app: shop } }
YAML
# kubectl expose copied the Deployment's label app=shop onto the Service, so both selectors can use it.
lb() { kubectl -n ckne-22 get service shop -o jsonpath='{.status.loadBalancer.ingress[0].ip}'; }
learned() { [[ -n $(lb) ]] && router_vtysh 'show ip route bgp' | grep -q " $(lb)/32 "; }
retry 120 learned
