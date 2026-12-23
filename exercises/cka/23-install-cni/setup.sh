# shellcheck shell=bash
kadm_down >/dev/null
# A Pod CIDR that is not Flannel's default (10.244.0.0/16), and no network plugin.
# shellcheck disable=SC2034 # both are read by kadm_nodes, kadm_init and kadm_join
KADM_POD_CIDR=10.32.0.0/16 KADM_CNI=no
kadm_nodes "$K8S_MINOR"
kadm_init
kadm_join
# The nodes keep the manifest of kind's own network plugin, which a real node would not have.
# shellcheck disable=SC2153 # KADM_CP and KADM_WORKER come from kubeadm.sh
for n in "$KADM_CP" "$KADM_WORKER"; do docker exec "$n" rm -f /root/cni.yaml; done
