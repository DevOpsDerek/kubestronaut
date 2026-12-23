# shellcheck shell=bash
# On kubeadm-cp. A new control plane node needs the cluster's CAs and keys. Upload them, encrypted, to the Secret
# kube-system/kubeadm-certs, which is deleted after two hours. The last line printed is the key that decrypts them:
#   kubeadm init phase upload-certs --upload-certs
key=$(docker exec "$KADM_CP" sh -c 'kubeadm init phase upload-certs --upload-certs 2>/dev/null | tail -n 1')
# A new token, and with --certificate-key, the whole join command for a control plane node:
#   kubeadm token create --print-join-command --certificate-key <key>
join=$(docker exec "$KADM_CP" kubeadm token create --print-join-command --certificate-key "$key")
# On kubeadm-cp2, then on kubeadm-cp3, as root, run that command (it ends in --control-plane --certificate-key ...).
# One node at a time: each join adds an etcd member.
for node in "$KADM_CP2" "$KADM_CP3"; do
  docker exec "$node" sh -c "$join"
  kadm_kubectl wait --for=condition=Ready "node/$node" --timeout=180s
done
# The load balancer uses each API server once it answers /readyz: ./lab kubeadm status
all_up() { [[ $(kadm_lb_servers | grep -c ' UP$') == 3 ]]; }
retry 60 all_up
