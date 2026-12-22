# shellcheck shell=bash
kubectl -n ckad-12 expose deployment shop --port=80 --target-port=8080
kubectl -n ckad-12 expose deployment api --port=80 --target-port=8080
kubectl -n ckad-12 create ingress store --class=traefik --rule='store.lab/api*=api:80' --rule='store.lab/*=shop:80'
