# shellcheck shell=bash
kubectl delete crd widgets.lab.example.com gadgets.lab.example.com --ignore-not-found
rm -rf "$ROOT/work/cka-13"
