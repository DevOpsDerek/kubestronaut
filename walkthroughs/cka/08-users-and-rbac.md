# 8. Add a user: certificates, kubeconfig and RBAC

Exam domain: Cluster Architecture, Installation and Configuration (RBAC, authentication).

Kubernetes has no user objects. A user is whoever presents a client certificate signed by the cluster's CA: the
certificate's common name (`CN`) is the user name, and each organisation (`O`) is a group. You get such a certificate
through the CertificateSigningRequest API. **Local cluster only**: AKS users sign in through Microsoft Entra ID
instead.

Make a key and a signing request on your own machine, in a scratch directory:

```bash
kubectl create namespace walk
cd "$(mktemp -d)"
openssl genrsa -out jane.key 2048
openssl req -new -key jane.key -subj "/CN=jane/O=walk-devs" -out jane.csr
kubectl apply -f - <<YAML
apiVersion: certificates.k8s.io/v1
kind: CertificateSigningRequest
metadata: { name: walk-jane }
spec:
  request: $(base64 < jane.csr | tr -d '\n')
  signerName: kubernetes.io/kube-apiserver-client
  expirationSeconds: 86400
  usages: [client auth]
YAML
kubectl get csr walk-jane                   # Pending
```

The `request` is the CSR file, base64-encoded on one line. `signerName: kubernetes.io/kube-apiserver-client` asks
for a certificate the API server accepts for logging in. Approve it and collect the certificate:

```bash
kubectl certificate approve walk-jane
sleep 3
kubectl get csr walk-jane                   # Approved,Issued
kubectl get csr walk-jane -o jsonpath='{.status.certificate}' | base64 --decode > jane.crt
openssl x509 -in jane.crt -noout -subject -issuer -enddate
```

Now build a kubeconfig for Jane: a cluster (the API server's address and CA), a user (her key and certificate) and a
context that joins them. These are the same four commands you would use in the exam:

```bash
server=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
kubectl config view --raw --minify -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 --decode > ca.crt
kubectl --kubeconfig jane.kubeconfig config set-cluster lab --server="$server" --certificate-authority=ca.crt --embed-certs
kubectl --kubeconfig jane.kubeconfig config set-credentials jane --client-key=jane.key --client-certificate=jane.crt --embed-certs
kubectl --kubeconfig jane.kubeconfig config set-context jane@lab --cluster=lab --user=jane --namespace=walk
kubectl --kubeconfig jane.kubeconfig config use-context jane@lab
kubectl --kubeconfig jane.kubeconfig auth whoami
kubectl --kubeconfig jane.kubeconfig get pods
```

Jane is authenticated (`whoami` knows her name and groups) but not authorized: `Forbidden`. Give her group read
access to Pods in one namespace:

```bash
kubectl -n walk create role pod-reader --verb=get,list,watch --resource=pods
kubectl -n walk create rolebinding devs-read-pods --role=pod-reader --group=walk-devs
kubectl --kubeconfig jane.kubeconfig get pods                    # allowed: No resources found
kubectl --kubeconfig jane.kubeconfig get pods -n default         # Forbidden: a Role only covers its own namespace
kubectl --kubeconfig jane.kubeconfig get deployments             # Forbidden: only Pods were granted
```

As an administrator you can test someone's permissions without their credentials, by impersonating them. Remember the
groups, because that is where Jane's access comes from:

```bash
kubectl auth can-i list pods -n walk --as=jane                         # no: the binding is to the group
kubectl auth can-i list pods -n walk --as=jane --as-group=walk-devs    # yes
kubectl auth can-i --list -n walk --as=jane --as-group=walk-devs | head -n 8
```

Instead of writing your own Role, you can bind a built-in ClusterRole in one namespace. A RoleBinding that points at
a ClusterRole grants it only in the RoleBinding's namespace:

```bash
kubectl -n walk create rolebinding jane-view --clusterrole=view --user=jane
kubectl --kubeconfig jane.kubeconfig get deployments             # allowed now
kubectl --kubeconfig jane.kubeconfig get deployments -n default  # still Forbidden
```

| You want | Create |
|---|---|
| Rights in one namespace | Role and RoleBinding, or a ClusterRole and a RoleBinding |
| The same rights in every namespace, or on cluster objects such as nodes | ClusterRole and ClusterRoleBinding |

Check yourself:

1. Where does Kubernetes get a certificate user's name and groups from?
2. Jane gets `Forbidden`. Is that an authentication problem or an authorization problem? What would the other look
   like?
3. Why did `kubectl auth can-i ... --as=jane` say no while Jane herself could list Pods?
4. What does a RoleBinding that refers to a ClusterRole grant?

Then practise: `./lab begin cka-14` (add a user with a client certificate) and `cka-01` (least-privilege RBAC).

Clean up:

```bash
kubectl delete csr walk-jane
kubectl delete namespace walk
```
