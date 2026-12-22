# shellcheck shell=bash
kubectl delete ciliumclusterwidenetworkpolicy no-dev-to-prod --ignore-not-found
kubectl delete namespace ckne-18-stage ckne-18-prod --ignore-not-found --wait
