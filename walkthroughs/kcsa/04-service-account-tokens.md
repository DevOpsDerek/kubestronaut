# 4. Inside a ServiceAccount token

Exam domain: Kubernetes Security Fundamentals (authentication, ServiceAccounts).

```bash
kubectl create namespace walk
kubectl -n walk run app --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/app --timeout=2m
kubectl -n walk get pod app -o jsonpath='{.spec.volumes[0]}' ; echo
kubectl -n walk exec app -- ls /var/run/secrets/kubernetes.io/serviceaccount
```

The token is a projected volume, not a Secret. Decode its claims (the middle part of the JWT):

```bash
kubectl -n walk exec app -- cat /var/run/secrets/kubernetes.io/serviceaccount/token |
  cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null; echo
```

Look at `aud` (who may accept it), `exp` (when it expires, about an hour after `iat`), `iss` (the issuer), and the
`kubernetes.io` section, which binds the token to this Pod. When the Pod is deleted, the token stops working.

Now a Pod without a token:

```bash
kubectl -n walk patch serviceaccount default -p '{"automountServiceAccountToken": false}'
kubectl -n walk run quiet --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/quiet --timeout=2m
kubectl -n walk exec quiet -- ls /var/run/secrets/kubernetes.io/serviceaccount   # no such directory
```

And a token for another audience, as you might give to a vault:

```bash
kubectl -n walk create token default --audience=vault --duration=10m | cut -d. -f2 | tr '_-' '/+' | base64 -d 2>/dev/null; echo
```

Check yourself:

1. Why are these tokens safer than the old Secret-based ones?
2. Which identity does `app` use against the API server?
3. Why would the API server reject the `vault` token?

Clean up: `kubectl delete namespace walk`
