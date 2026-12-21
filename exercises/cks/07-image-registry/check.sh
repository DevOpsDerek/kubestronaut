# shellcheck shell=bash
try() { kubectl -n "$1" run probe --image="$2" --dry-run=server; }
ok "trusted image is allowed" try cks-07 registry.k8s.io/pause:3.10
no "other images are rejected" try cks-07 nginx:1.29
no "look-alike registries are rejected" try cks-07 registry.k8s.io.evil.example/pause:3.10
no "init containers are covered" kubectl -n cks-07 run probe --image=registry.k8s.io/pause:3.10 --dry-run=server \
  --overrides='{"spec":{"initContainers":[{"name":"i","image":"nginx:1.29"}]}}'
ok "other namespaces are unaffected" try default nginx:1.29
finish
