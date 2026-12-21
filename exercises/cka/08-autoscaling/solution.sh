# shellcheck shell=bash
kubectl -n cka-08 set resources deploy/api --requests=cpu=100m
kubectl -n cka-08 autoscale deploy/api --min=2 --max=5 --cpu=50%
kubectl -n cka-08 wait --for=condition=ScalingActive hpa/api --timeout=180s
