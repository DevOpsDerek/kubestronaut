# 9. An app that talks to the API: ServiceAccounts, RBAC and tokens

Exam domain: Application Environment, Configuration and Security (ServiceAccounts, authentication and authorization).

Every Pod runs as a ServiceAccount, `default` unless you say otherwise. Kubernetes mounts a short-lived token for that
account into the Pod, and RBAC decides what the token may do. Give an app its own account that may read ConfigMaps,
and nothing else:

```bash
kubectl create namespace walk
kubectl -n walk create configmap settings --from-literal=mode=fast
kubectl -n walk create serviceaccount reporter
kubectl -n walk create role read-config --verb=get,list --resource=configmaps
kubectl -n walk create rolebinding reporter-reads-config --role=read-config --serviceaccount=walk:reporter
kubectl auth can-i list configmaps -n walk --as=system:serviceaccount:walk:reporter   # yes
kubectl auth can-i list secrets -n walk --as=system:serviceaccount:walk:reporter      # no
```

`--as=system:serviceaccount:<namespace>:<name>` checks what a ServiceAccount may do without running anything as it.
Now run the app as that account and call the API from inside it, the way a client library does:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: reporter }
spec:
  serviceAccountName: reporter
  containers:
  - name: app
    image: curlimages/curl:8.11.1
    command: [sleep, "3600"]
YAML
kubectl -n walk wait --for=condition=Ready pod/reporter --timeout=2m
kubectl -n walk exec reporter -- ls /var/run/secrets/kubernetes.io/serviceaccount
kubectl -n walk exec reporter -- sh -c '
  SA=/var/run/secrets/kubernetes.io/serviceaccount
  for what in configmaps secrets; do
    echo "== $what: HTTP $(curl -s -o /dev/null -w "%{http_code}" --cacert $SA/ca.crt \
      -H "Authorization: Bearer $(cat $SA/token)" \
      https://kubernetes.default.svc/api/v1/namespaces/$(cat $SA/namespace)/$what)"
  done'
```

200 for ConfigMaps and 403 for Secrets: the token proves who the app is, and the RoleBinding decides what it may do.
The three files are the token, the cluster's CA certificate and the namespace's name.

Most apps never call the API, so a token is just something an attacker could steal. Turn off the automatic mount for
the namespace's `default` account, and check a new Pod:

```bash
kubectl -n walk patch serviceaccount default -p '{"automountServiceAccountToken":false}'
kubectl -n walk run plain --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/plain --timeout=2m
kubectl -n walk exec plain -- ls /var/run/secrets/kubernetes.io/serviceaccount || echo "no token mounted"
```

The same field exists in a Pod's spec (`automountServiceAccountToken: false`), where it wins over the account's
setting.

Some apps need a token for something other than the Kubernetes API, such as a secrets store that trusts the cluster.
A projected volume mounts one with its own audience and lifetime, and the kubelet renews it before it expires:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: vault-client }
spec:
  serviceAccountName: reporter
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
    volumeMounts: [{ name: vault-token, mountPath: /var/run/secrets/vault, readOnly: true }]
  volumes:
  - name: vault-token
    projected:
      sources:
      - serviceAccountToken: { audience: vault, expirationSeconds: 3600, path: token }
YAML
kubectl -n walk wait --for=condition=Ready pod/vault-client --timeout=2m
kubectl -n walk exec vault-client -- sh -c 'wc -c /var/run/secrets/vault/token'
kubectl -n walk create token reporter --audience=vault --duration=10m | cut -c1-40   # the same kind of token, by hand
```

The API server would refuse that token, because its audience is `vault`, not the API server. The KCSA walkthrough
`./lab walk kcsa 4` decodes a token to show the audience and expiry inside it.

Check yourself:

1. Which account does a Pod run as if its spec names none?
2. How do you check whether ServiceAccount `reporter` in namespace `walk` may delete Pods, without running anything?
3. An app does not use the API. What should you change, and where?
4. Why give a token an audience?

Then practise: `./lab begin ckad-16` (an app's own identity and token) and `cks-05` (lock down a ServiceAccount).

Clean up: `kubectl delete namespace walk`
