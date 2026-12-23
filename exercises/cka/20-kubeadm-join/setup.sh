# shellcheck shell=bash
kadm_down >/dev/null
kadm_nodes "$K8S_MINOR"
kadm_init
# As on a cluster built some time ago: the token that kubeadm init printed is gone.
docker exec "$KADM_CP" sh -c 'for t in $(kubeadm token list | awk "NR > 1 {print \$1}"); do kubeadm token delete "$t"; done' >/dev/null
