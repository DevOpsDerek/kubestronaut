# shellcheck shell=bash
present() { on_node "$CP_NODE" test -e "/opt/candidates/$1"; }
# A kept file must be unchanged: the same as the node's own binary, which is the official build.
same() { on_node "$CP_NODE" cmp -s "/opt/candidates/$1" "$2"; }
# shellcheck disable=SC2016 # expanded on the node
apiserver() { on_node "$CP_NODE" sh -c 'echo "/proc/$(pgrep -x kube-apiserver | head -n 1)/root/usr/local/bin/kube-apiserver"'; }
no "kubectl, which does not match, is deleted" present kubectl
no "kube-scheduler, which does not match, is deleted" present kube-scheduler
ok "kubelet, which matches, is kept unchanged" same kubelet /usr/bin/kubelet
ok "kubeadm, which matches, is kept unchanged" same kubeadm /usr/bin/kubeadm
ok "kube-apiserver, which matches, is kept unchanged" same kube-apiserver "$(apiserver)"
finish
