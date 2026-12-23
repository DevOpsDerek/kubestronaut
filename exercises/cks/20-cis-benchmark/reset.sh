# shellcheck shell=bash
k=/etc/kubernetes
restored=no
for f in kube-apiserver kube-controller-manager kube-scheduler etcd; do
  if on_node "$CP_NODE" test -f "$k/$f.yaml.cks20"; then
    on_node "$CP_NODE" mv "$k/$f.yaml.cks20" "$k/manifests/$f.yaml"
    restored=yes
  fi
done
on_node "$CP_NODE" chmod 600 "$k/admin.conf" "$k/super-admin.conf"
on_node "$CP_NODE" rm -rf /opt/kube-bench /usr/local/bin/kube-bench
if [[ $restored == yes ]]; then
  wait_api
  retry 180 kubectl -n kube-system wait --for=condition=Ready pod -l tier=control-plane --timeout=10s >/dev/null 2>&1
fi
