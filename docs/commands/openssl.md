# openssl: certificates and keys

Kubernetes authenticates components and users with X.509 certificates. `openssl` lets you read them (who is
this for, who signed it, when does it expire), create keys and signing requests, and test TLS endpoints. Used in
the CKA (certificates, users), CKS (TLS, Ingress) and CKNE (Gateway TLS). Lab exercises: `cka-14`, `cks-06`,
`ckne-03`, `ckne-12`.

## Reading certificates

| Command | What it does |
|---|---|
| `openssl x509 -in cert.crt -noout -text` | Everything about a certificate: subject, issuer, validity, key usage, SANs. |
| `openssl x509 -in cert.crt -noout -subject -issuer -dates` | The key facts only. For a user, `CN` is the user name and each `O` is a group. |
| `openssl x509 -in cert.crt -noout -ext subjectAltName` | The names and IPs the certificate is valid for. A missing SAN is a common cause of "certificate is valid for X, not Y" errors. |
| `openssl x509 -in cert.crt -noout -enddate` | Just the expiry date. `-checkend 86400` exits non-zero if it expires within a day. |
| `openssl verify -CAfile ca.crt cert.crt` | Checks that the CA signed the certificate. |
| `openssl req -in user.csr -noout -text` | Reads a certificate signing request. |
| `kubectl get secret web-tls -o jsonpath='{.data.tls\.crt}' \| base64 -d \| openssl x509 -noout -subject -dates` | Reads the certificate inside a TLS Secret. |
| `kubectl config view --raw -o jsonpath='{.users[0].user.client-certificate-data}' \| base64 -d \| openssl x509 -noout -subject` | Who your kubeconfig says you are. |

## Creating keys, requests and certificates

| Command | What it does |
|---|---|
| `openssl genrsa -out jane.key 2048` | A new RSA private key. Keep it private (`chmod 600`). |
| `openssl req -new -key jane.key -subj "/CN=jane/O=developers" -out jane.csr` | A signing request for user `jane` in group `developers`. Submit it as a Kubernetes CertificateSigningRequest (base64 of the file goes in `spec.request`). |
| `openssl req -new -newkey rsa:2048 -nodes -keyout jane.key -subj "/CN=jane" -out jane.csr` | Key and request in one step (`-nodes` = do not encrypt the key). |
| `openssl x509 -req -in jane.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 30 -out jane.crt` | Signs a request directly with a CA key (when you have the CA, such as on a kubeadm control plane). |
| `openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=shop.lab" -addext "subjectAltName=DNS:shop.lab" -keyout tls.key -out tls.crt` | A self-signed certificate for testing Ingress or Gateway TLS. Then `kubectl create secret tls NAME --cert=tls.crt --key=tls.key`. |
| `openssl rand -base64 32` | 32 random bytes, base64-encoded: an encryption key for an EncryptionConfiguration. |

The Kubernetes way to get a user certificate signed is the CSR API, not the CA key:

```bash
kubectl apply -f csr.yaml        # signerName: kubernetes.io/kube-apiserver-client, usages: [client auth]
kubectl certificate approve jane
kubectl get csr jane -o jsonpath='{.status.certificate}' | base64 -d > jane.crt
```

## Testing TLS endpoints

| Command | What it does |
|---|---|
| `openssl s_client -connect shop.lab:443 -servername shop.lab </dev/null` | Connects and prints the certificate chain the server sends. `-servername` sets SNI, which gateways use to pick the certificate. |
| `... \| openssl x509 -noout -subject -dates` | Only the served certificate's subject and dates. |
| `openssl s_client -connect API:6443 -showcerts` | The API server's certificate chain. |
| `openssl s_client -connect host:443 -tls1_1` | Checks whether an old protocol version is accepted (it should be refused). |

## Where Kubernetes keeps certificates

| Path | What it is |
|---|---|
| `/etc/kubernetes/pki/ca.crt`, `ca.key` | The cluster CA. |
| `/etc/kubernetes/pki/apiserver.crt` | The API server's serving certificate (its SANs list every name and IP it answers to). |
| `/etc/kubernetes/pki/apiserver-kubelet-client.crt` | How the API server authenticates to kubelets. |
| `/etc/kubernetes/pki/etcd/` | etcd's own CA and certificates. |
| `/var/lib/kubelet/pki/` | The kubelet's client and serving certificates. |

`kubeadm certs check-expiration` lists all of them with their expiry dates.
