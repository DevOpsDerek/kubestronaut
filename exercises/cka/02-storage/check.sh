# shellcheck shell=bash
eq "claim is bound" Bound kubectl -n cka-02 get pvc data -o jsonpath='{.status.phase}'
eq "claim asks for 1Gi" 1Gi kubectl -n cka-02 get pvc data -o jsonpath='{.spec.resources.requests.storage}'
eq "pod mounts the claim" data kubectl -n cka-02 get pod writer -o jsonpath='{.spec.volumes[*].persistentVolumeClaim.claimName}'
eq "file has the right content" kubestronaut kubectl -n cka-02 exec writer -- cat /data/hello
finish
