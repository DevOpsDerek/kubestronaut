# shellcheck shell=bash
# 1. ImagePullBackOff: the tag does not exist (kubectl describe pod)
kubectl -n cka-03 set image deploy/web web=registry.k8s.io/e2e-test-images/agnhost:2.53
# 2. CreateContainerConfigError: the ConfigMap is missing
kubectl -n cka-03 create configmap web-config --from-literal=MODE=prod
# 3. No endpoints: the Service selector does not match (kubectl get endpointslices)
kubectl -n cka-03 patch svc web -p '{"spec":{"selector":{"app":"web"}}}'
kubectl -n cka-03 rollout status deploy/web --timeout=120s
