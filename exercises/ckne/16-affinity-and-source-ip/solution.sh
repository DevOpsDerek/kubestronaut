# shellcheck shell=bash
kubectl -n ckne-16 patch svc web -p '{"spec":{"sessionAffinity":"ClientIP","sessionAffinityConfig":{"clientIP":{"timeoutSeconds":600}}}}'
kubectl -n ckne-16 patch svc edge -p '{"spec":{"externalTrafficPolicy":"Local"}}'
