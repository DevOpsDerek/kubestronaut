# The Kubernetes API without kubectl

Everything `kubectl` does is an HTTPS request to the API server. Knowing the requests helps when `kubectl` is not
there (inside a Pod, in a script), when you need to see exactly what is allowed, and for CKS tasks about API access.
Walkthrough: `./lab walk cks 1`. Labs: `cks-05`, `cks-13`.

## See what kubectl sends

| Command | What it does |
|---|---|
| `kubectl get pods -v=6` | Logs each request's method, URL and status code. `-v=8` adds the bodies. The quickest way to learn an API path. |
| `kubectl get --raw /api/v1/namespaces/default/pods \| jq` | Sends a GET to any path with your kubeconfig's credentials. |
| `kubectl get --raw '/readyz?verbose'` | Health checks: `/livez`, `/readyz`, `/healthz`. |
| `kubectl api-resources -o wide` | Every resource type: short names, API group, whether it is namespaced, and its verbs. |
| `kubectl api-versions` | Every group/version the server serves. |
| `kubectl get --raw /apis \| jq -r '.groups[].name'` | The same, from the discovery endpoint. |

## API paths

```text
/api/v1/namespaces/NS/pods                       core group ("" in RBAC): Pods, Services, ConfigMaps, Secrets ...
/api/v1/namespaces/NS/pods/NAME
/api/v1/namespaces/NS/pods/NAME/log              subresources: log, exec, status, eviction, binding
/api/v1/nodes/NAME                               cluster-scoped: no namespace in the path
/apis/apps/v1/namespaces/NS/deployments/NAME     named groups: /apis/GROUP/VERSION/...
/apis/apps/v1/namespaces/NS/deployments/NAME/scale
/apis/rbac.authorization.k8s.io/v1/clusterroles
```

Query parameters: `?labelSelector=app%3Dweb` (URL-encode the `=`), `?fieldSelector=status.phase%3DRunning`,
`?limit=50`, `?watch=1` (a stream of changes; use `curl -N`).

## kubectl proxy: your credentials, no TLS fuss

```text
kubectl proxy --port=8001 &
curl -s localhost:8001/api/v1/namespaces/default/pods | jq -r '.items[].metadata.name'
curl -s -X POST -H 'Content-Type: application/json' localhost:8001/api/v1/namespaces/default/configmaps \
  -d '{"apiVersion":"v1","kind":"ConfigMap","metadata":{"name":"demo"},"data":{"a":"1"}}'
curl -s -X PATCH -H 'Content-Type: application/merge-patch+json' \
  localhost:8001/api/v1/namespaces/default/configmaps/demo -d '{"data":{"b":"2"}}'
curl -s -X DELETE localhost:8001/api/v1/namespaces/default/configmaps/demo
kill %1
```

The proxy listens on localhost only. Never run it with `--address=0.0.0.0`: anyone who can reach the port gets your
access.

## curl with a token

A bearer token is how ServiceAccounts authenticate. From your machine:

```text
APISERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
kubectl config view --minify --raw -o jsonpath='{.clusters[0].cluster.certificate-authority-data}' | base64 -d > ca.crt
TOKEN=$(kubectl create token app -n dev --duration=10m)       # a short-lived token for ServiceAccount dev/app
curl -s --cacert ca.crt -H "Authorization: Bearer $TOKEN" "$APISERVER/api/v1/namespaces/dev/pods"
```

From inside a Pod, everything is mounted for you:

```text
SA=/var/run/secrets/kubernetes.io/serviceaccount
curl -s --cacert $SA/ca.crt -H "Authorization: Bearer $(cat $SA/token)" \
  https://kubernetes.default.svc/api/v1/namespaces/$(cat $SA/namespace)/pods
```

`401 Unauthorized` means the server does not accept the credentials; `403 Forbidden` means it knows who you are, and
RBAC says no. The JSON body names the user it saw.

## curl with a client certificate

Users in a kubeconfig often authenticate with a certificate and key instead:

```text
kubectl config view --minify --raw -o jsonpath='{.users[0].user.client-certificate-data}' | base64 -d > client.crt
kubectl config view --minify --raw -o jsonpath='{.users[0].user.client-key-data}' | base64 -d > client.key
curl -s --cacert ca.crt --cert client.crt --key client.key "$APISERVER/api/v1/namespaces/kube-system/pods"
openssl x509 -in client.crt -noout -subject       # CN is the user name, O the groups
```

## Who am I, what may I do

| Command | Request it sends |
|---|---|
| `kubectl auth whoami` | `POST /apis/authentication.k8s.io/v1/selfsubjectreviews` |
| `kubectl auth can-i list secrets -n dev` | `POST /apis/authorization.k8s.io/v1/selfsubjectaccessreviews` |
| `kubectl auth can-i --list -n dev` | `POST .../selfsubjectrulesreviews` |
| `kubectl get pods --as=jane --as-group=dev` | adds the headers `Impersonate-User: jane` and `Impersonate-Group: dev` |

Impersonation needs the `impersonate` verb on `users`, `groups` or `serviceaccounts`; the audit log records both the
real user and the impersonated one.

## API versions and removals

APIs move from alpha to beta to stable, and old versions are removed. A manifest with a removed `apiVersion` fails
with "no matches for kind". To find and fix them:

| Command | What it does |
|---|---|
| `kubectl explain deployment \| head -n 3` | The group and version the server serves for a kind. |
| `kubectl get --raw /metrics \| grep apiserver_requested_deprecated_apis` | Deprecated APIs that clients have actually called, and the release that removes them. |
| `kubectl convert -f old.yaml --output-version apps/v1` | Rewrites a manifest for a newer version. A plugin: install `kubectl-convert` separately. |

`kubectl apply` also prints a `Warning:` line when you use a deprecated API: read it, do not ignore it.
