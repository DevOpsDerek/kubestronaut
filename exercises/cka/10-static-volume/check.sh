# shellcheck shell=bash
eq "reclaim policy keeps the volume" Retain kubectl get pv cka-10-pv -o jsonpath='{.spec.persistentVolumeReclaimPolicy}'
eq "volume size, mode and class" "1Gi ReadWriteOnce manual" kubectl get pv cka-10-pv -o jsonpath='{.spec.capacity.storage} {.spec.accessModes[0]} {.spec.storageClassName}'
eq "claim is bound to that volume" "Bound cka-10-pv" kubectl -n cka-10 get pvc static -o jsonpath='{.status.phase} {.spec.volumeName}'
eq "claim asks for 500Mi" 500Mi kubectl -n cka-10 get pvc static -o jsonpath='{.spec.resources.requests.storage}'
finish
