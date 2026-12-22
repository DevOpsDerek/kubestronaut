# shellcheck shell=bash
defaults() { kubectl get sc -o json | jq -r '[.items[] | select(.metadata.annotations["storageclass.kubernetes.io/is-default-class"] == "true") | .metadata.name] | join(" ")'; }
eq "keep is the only default class" keep defaults
eq "keep: same provisioner, Retain, WaitForFirstConsumer" "rancher.io/local-path Retain WaitForFirstConsumer" kubectl get sc keep -o jsonpath='{.provisioner} {.reclaimPolicy} {.volumeBindingMode}'
eq "data is Bound to class keep" "Bound keep" kubectl -n cka-19 get pvc data -o jsonpath='{.status.phase} {.spec.storageClassName}'
eq "app is running and mounts data at /data" "Running data /data" kubectl -n cka-19 get pod app -o jsonpath='{.status.phase} {.spec.volumes[?(@.persistentVolumeClaim)].persistentVolumeClaim.claimName} {.spec.containers[0].volumeMounts[?(@.name=="data")].mountPath}'
finish
