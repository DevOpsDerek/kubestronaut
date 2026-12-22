title: Add a user with a client certificate
domain: Cluster Architecture, Installation & Configuration
minutes: 10
targets: local
namespace: cka-14
---
# Add a user with a client certificate

A new developer, `jane`, sent a certificate signing request: `work/cka-14/jane.csr` (her key is `jane.key` beside it).

1. Create a CertificateSigningRequest called `jane` for it, using signer `kubernetes.io/kube-apiserver-client`
   and usage `client auth`. Approve it.
2. Save the issued certificate as `work/cka-14/jane.crt`.
3. Let `jane` get, list and watch Pods in namespace `cka-14`, and nothing else.
4. Add user `jane` and a context `jane` (cluster as in your current context, namespace `cka-14`) to a new
   kubeconfig file `work/cka-14/jane.kubeconfig`, embedding the certificate and key. Its current context must be `jane`.

Test it: `kubectl --kubeconfig work/cka-14/jane.kubeconfig get pods`
