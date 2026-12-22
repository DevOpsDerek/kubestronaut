# 1. The API server and kubelet, seen from a Pod

Exam domain: Cluster Hardening (restrict access to the API), Cluster Setup (kubelet security).

An attacker who gets code running in one Pod starts by asking what the network lets them reach. Do the same, with
`curl` in a Pod:

```bash
kubectl create namespace walk
kubectl -n walk run probe --image=curlimages/curl:8.17.0 --restart=Never --command -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/probe --timeout=2m
```

## The API server without credentials

Every Pod can reach the API server at `https://kubernetes.default.svc`. A request without a token is not rejected at
login: it is accepted as the user `system:anonymous`, and then RBAC decides.

```bash
kubectl -n walk exec probe -- curl -sk https://kubernetes.default.svc/version | grep gitVersion
kubectl -n walk exec probe -- curl -sk https://kubernetes.default.svc/api/v1/namespaces | grep message
```

`/version` works and the namespace list is `Forbidden`. A built-in binding allows the health and version paths for
everyone, logged in or not:

```bash
kubectl get clusterrolebinding system:public-info-viewer -o wide
kubectl get clusterrole system:public-info-viewer -o jsonpath='{.rules[0].nonResourceURLs}{"\n"}'
```

Keep that binding. What you remove are bindings that someone added for `system:anonymous` or
`system:unauthenticated`: that is lab `cks-13`. To turn anonymous requests off completely, the API server takes
`--anonymous-auth=false`, but load balancers that probe `/livez` without a token then fail. Newer clusters can
instead allow anonymous requests only on chosen paths, in an `AuthenticationConfiguration` file:

```text
apiVersion: apiserver.config.k8s.io/v1
kind: AuthenticationConfiguration
anonymous:
  enabled: true
  conditions:
  - path: /livez
  - path: /readyz
  - path: /healthz
```

## The API server with the Pod's token

Unless told otherwise, Kubernetes mounts a ServiceAccount token into every Pod. The quotes keep `$(...)` from running
on your machine: it runs inside the Pod.

```bash
kubectl -n walk exec probe -- ls /var/run/secrets/kubernetes.io/serviceaccount
kubectl -n walk exec probe -- sh -c 'curl -sk -X POST -H "Content-Type: application/json" \
  -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)" \
  -d "{\"apiVersion\":\"authentication.k8s.io/v1\",\"kind\":\"SelfSubjectReview\"}" \
  https://kubernetes.default.svc/apis/authentication.k8s.io/v1/selfsubjectreviews' | grep -A2 '"username"'
kubectl -n walk exec probe -- sh -c 'curl -sk \
  -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)" \
  https://kubernetes.default.svc/api/v1/namespaces/walk/secrets' | grep message
```

The token works (the API server knows who you are) but the `default` ServiceAccount has no permissions. Now make the
common mistake: give the namespace's `default` ServiceAccount the `edit` role "so the app works".

```bash
kubectl -n walk create secret generic db --from-literal=password=hunter2
kubectl -n walk create rolebinding default-edit --clusterrole=edit --serviceaccount=walk:default
sleep 2
kubectl -n walk exec probe -- sh -c 'curl -sk \
  -H "Authorization: Bearer $(cat /var/run/secrets/kubernetes.io/serviceaccount/token)" \
  https://kubernetes.default.svc/api/v1/namespaces/walk/secrets/db' | grep '"password"'
```

The value is only base64 (`echo aHVudGVyMg== | base64 -d`). Every Pod in the namespace that uses `default` can now read
every Secret there, and create Pods. An attacker in any
one of them has all of it. Ask what a ServiceAccount can do before an attacker does:

```bash
kubectl auth can-i --list -n walk --as=system:serviceaccount:walk:default | head -n 12
```

## The kubelet

Each node's kubelet listens on port 10250, and Pods can reach it. Find a worker's address and try it, first without
a token and then with one:

```bash
NODE=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o jsonpath='{.items[0].metadata.name}')
NODE_IP=$(kubectl get node "$NODE" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
echo "$NODE $NODE_IP"
kubectl -n walk exec probe -- curl -sk "https://$NODE_IP:10250/pods"; echo
kubectl -n walk exec probe -- sh -c "curl -sk https://$NODE_IP:10250/pods \
  -H \"Authorization: Bearer \$(cat /var/run/secrets/kubernetes.io/serviceaccount/token)\""; echo
kubectl -n walk exec probe -- curl -s -m 3 "http://$NODE_IP:10255/pods" || echo "port 10255 is closed"
```

`Unauthorized` means the kubelet refuses anonymous requests; `Forbidden` means it asked the API server whether this
user may use `nodes/proxy`, and the answer was no. Even `edit` does not include that. These three kubelet settings are
what lab `cks-11` puts right:

```bash
kubectl get --raw "/api/v1/nodes/$NODE/proxy/configz" | jq '.kubeletconfig | {authentication, authorization, readOnlyPort}'
```

| Setting in `/var/lib/kubelet/config.yaml` | Safe value | If it is wrong |
| --- | --- | --- |
| `authentication.anonymous.enabled` | `false` | anyone who can reach port 10250 is a user |
| `authorization.mode` | `Webhook` | `AlwaysAllow` lets every user run commands in every container on the node |
| `readOnlyPort` | `0` (here `null`: not set) | port 10255 lists Pods and their environment with no login at all |

Granting `get` on `nodes/proxy` is as dangerous as `create` on `pods/exec`: the kubelet API runs commands in any
container on that node.

## Close the gaps

Remove the binding, and stop mounting a token into Pods that never call the API:

```bash
kubectl -n walk delete rolebinding default-edit
kubectl -n walk patch serviceaccount default -p '{"automountServiceAccountToken": false}'
kubectl -n walk run probe2 --image=curlimages/curl:8.17.0 --restart=Never --command -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/probe2 --timeout=2m
kubectl -n walk exec probe2 -- ls /var/run/secrets/kubernetes.io/serviceaccount || echo "no token in this Pod"
```

`probe` still has its token: the setting applies when a Pod is created. Apps that do call the API get their own
ServiceAccount with a Role for exactly what they need (lab `cks-05`), and a NetworkPolicy can stop Pods that should
never reach the API server or the kubelet at all.

On AKS, also limit who can reach the API server from outside: `az aks update --api-server-authorized-ip-ranges`, or a
private cluster.

Check yourself:

1. A request with no token reaches the API server. Which user and group does it get, and which binding lets it read
   `/version`?
2. A Pod's ServiceAccount is bound to `edit` in its namespace. What can someone who runs code in that Pod do? Which
   two changes above take that away?
3. Which kubelet settings produced `Unauthorized`, and then `Forbidden`?
4. Why does `automountServiceAccountToken: false` not remove the token from a running Pod?

Then practise: `./lab begin cks-13` (anonymous access), `./lab begin cks-05` (ServiceAccounts) and
`./lab begin cks-11` (kubelet hardening, local only).

Clean up: `kubectl delete namespace walk`
