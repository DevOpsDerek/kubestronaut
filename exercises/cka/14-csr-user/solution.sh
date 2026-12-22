# shellcheck shell=bash
d="$ROOT/work/cka-14"
kubectl apply -f - <<YAML
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata: { name: jane }
spec:
  request: $(base64 <"$d/jane.csr" | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 86400
  usages: [client auth]
YAML
kubectl certificate approve jane
retry 30 sh -c "kubectl get csr jane -o jsonpath='{.status.certificate}' | grep -q ."
kubectl get csr jane -o jsonpath='{.status.certificate}' | base64 -d >"$d/jane.crt"
kubectl -n cka-14 create role pod-reader --verb=get,list,watch --resource=pods
kubectl -n cka-14 create rolebinding jane-pod-reader --role=pod-reader --user=jane
k="$d/jane.kubeconfig"
cluster=$(kubectl config view --minify -o jsonpath='{.clusters[0].name}')
kubectl config view --minify --raw --flatten -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d >"$d/ca.crt"
kubectl --kubeconfig "$k" config set-cluster "$cluster" --server="$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')" --certificate-authority="$d/ca.crt" --embed-certs
kubectl --kubeconfig "$k" config set-credentials jane --client-certificate="$d/jane.crt" --client-key="$d/jane.key" --embed-certs
kubectl --kubeconfig "$k" config set-context jane --cluster="$cluster" --user=jane --namespace=cka-14
kubectl --kubeconfig "$k" config use-context jane
kubectl --kubeconfig "$k" get pods
