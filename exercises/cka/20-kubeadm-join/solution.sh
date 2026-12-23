# shellcheck shell=bash
# On kubeadm-cp. The old token is gone, so create a new one; this prints the whole join command:
#   kubeadm token create --print-join-command
join=$(docker exec "$KADM_CP" kubeadm token create --print-join-command)
# On kubeadm-worker, as root, run that command. It authenticates with the token, checks the API server against the
# CA certificate hash, and gets the kubelet its own certificate.
docker exec "$KADM_WORKER" sh -c "$join"
# Back on kubeadm-cp:
kadm_kubectl wait --for=condition=Ready "node/$KADM_WORKER" --timeout=180s
kadm_kubectl label node "$KADM_WORKER" node-role.kubernetes.io/worker=
