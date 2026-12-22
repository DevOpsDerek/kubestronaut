# shellcheck shell=bash
d="$ROOT/work/cka-14"
eq "the CSR was approved" Approved kubectl get csr jane -o jsonpath='{.status.conditions[?(@.type=="Approved")].type}'
ok "the CSR has a certificate" sh -c "kubectl get csr jane -o jsonpath='{.status.certificate}' | grep -q ."
ok "jane.crt is a certificate for CN jane" sh -c "openssl x509 -in '$d/jane.crt' -noout -subject | grep -q 'CN *= *jane'"
eq "jane can list Pods in cka-14" yes kubectl auth can-i list pods -n cka-14 --as jane
eq "jane cannot delete Pods" no kubectl auth can-i delete pods -n cka-14 --as jane
eq "jane cannot list Secrets" no kubectl auth can-i list secrets -n cka-14 --as jane
eq "jane cannot list Pods in default" no kubectl auth can-i list pods -n default --as jane
eq "the kubeconfig uses context jane" jane kubectl --kubeconfig "$d/jane.kubeconfig" config current-context
ok "the kubeconfig works on its own" kubectl --kubeconfig "$d/jane.kubeconfig" get pod hello
finish
