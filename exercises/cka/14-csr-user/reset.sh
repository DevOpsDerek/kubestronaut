# shellcheck shell=bash
kubectl delete csr jane --ignore-not-found
rm -rf "$ROOT/work/cka-14"
