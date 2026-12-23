# shellcheck shell=bash
new_ns cks-20
# kube-bench on the control plane node, as in the exam: copied out of its image, with a command that finds its checks.
if ! on_node "$CP_NODE" test -x /opt/kube-bench/kube-bench; then
  dir=$(mktemp -d)
  c=$(docker create "$KUBE_BENCH_IMAGE")
  docker cp -q "$c:/usr/local/bin/kube-bench" "$dir/"
  docker cp -q "$c:/opt/kube-bench/cfg" "$dir/"
  docker rm -f "$c" >/dev/null
  on_node "$CP_NODE" mkdir -p /opt/kube-bench
  docker cp -q "$dir/kube-bench" "$CP_NODE:/opt/kube-bench/"
  docker cp -q "$dir/cfg" "$CP_NODE:/opt/kube-bench/"
  rm -rf "$dir"
fi
on_node "$CP_NODE" sh -c 'cat >/usr/local/bin/kube-bench && chmod 755 /usr/local/bin/kube-bench' <<'SH'
#!/bin/sh
exec /opt/kube-bench/kube-bench --config-dir /opt/kube-bench/cfg --config /opt/kube-bench/cfg/config.yaml "$@"
SH
# Then the failures. Each changed manifest restarts its component.
# shellcheck disable=SC2016 # expanded on the node
on_node "$CP_NODE" sh -c '
  k=/etc/kubernetes
  for f in kube-apiserver kube-controller-manager kube-scheduler etcd; do cp -n $k/manifests/$f.yaml $k/$f.yaml.cks20; done
  sed -i "s/--authorization-mode=Node,RBAC/--authorization-mode=AlwaysAllow/" $k/manifests/kube-apiserver.yaml
  sed -i "s/- --client-cert-auth=true/- --client-cert-auth=false/" $k/manifests/etcd.yaml
  sed -i "/- --profiling=/d" $k/manifests/kube-apiserver.yaml $k/manifests/kube-controller-manager.yaml $k/manifests/kube-scheduler.yaml
  chmod 644 $k/admin.conf $k/super-admin.conf'
wait_api
