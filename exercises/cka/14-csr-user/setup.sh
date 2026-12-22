# shellcheck shell=bash
new_ns cka-14
kubectl delete csr jane --ignore-not-found
d="$ROOT/work/cka-14"; rm -rf "$d"; mkdir -p "$d"
openssl req -new -newkey rsa:2048 -nodes -subj "/CN=jane/O=developers" -keyout "$d/jane.key" -out "$d/jane.csr" 2>/dev/null
kubectl -n cka-14 run hello --image=registry.k8s.io/pause:3.10
