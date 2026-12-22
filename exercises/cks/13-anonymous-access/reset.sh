# shellcheck shell=bash
kubectl delete clusterrolebinding cks-13-monitoring --ignore-not-found
kubectl delete clusterrole cks-13-peek --ignore-not-found
