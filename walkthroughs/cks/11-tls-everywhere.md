# 11. TLS for Ingress, and encryption between Pods

Exam domain: Cluster Setup (set up Ingress with TLS), Minimize Microservice Vulnerabilities (Pod-to-Pod encryption).

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=traefik/whoami:v1.11
kubectl -n walk expose deployment web --port=80
kubectl -n walk rollout status deployment web --timeout=2m
```

## A certificate and a TLS Secret

A self-signed certificate is enough to practise. Modern clients check the **subjectAltName**, not the CN, so set both:

```bash
openssl req -x509 -newkey rsa:2048 -nodes -days 30 -keyout tls.key -out tls.crt \
  -subj "/CN=secure.walk.lab" -addext "subjectAltName=DNS:secure.walk.lab"
kubectl -n walk create secret tls web-tls --cert=tls.crt --key=tls.key
kubectl -n walk get secret web-tls -o jsonpath='{.data.tls\.crt}' | base64 -d |
  openssl x509 -noout -subject -enddate -ext subjectAltName
```

A TLS Secret has type `kubernetes.io/tls` and exactly two keys, `tls.crt` and `tls.key`. The last command is how you
check which certificate a Secret really holds.

## The Ingress

The `tls` section names the hosts and the Secret. With `kubectl create ingress`, add `tls=<secret>` to the rule:

```bash
kubectl -n walk create ingress web --class=traefik --rule='secure.walk.lab/*=web:80,tls=web-tls'
kubectl -n walk get ingress web -o jsonpath='{.spec.tls}{"\n"}'
```

Test from inside the cluster through Traefik's Service. `--resolve` sends the name to Traefik's address, so the TLS
handshake carries the right host name (SNI):

```bash
kubectl -n walk run client --image=curlimages/curl:8.17.0 --command -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
kubectl cp tls.crt walk/client:/tmp/tls.crt
TRAEFIK=$(kubectl -n traefik get service traefik -o jsonpath='{.spec.clusterIP}')
sleep 3
kubectl -n walk exec client -- curl -s --resolve "secure.walk.lab:443:$TRAEFIK" https://secure.walk.lab/ ||
  echo "curl refused the self-signed certificate (exit code 60)"
kubectl -n walk exec client -- curl -s --cacert /tmp/tls.crt --resolve "secure.walk.lab:443:$TRAEFIK" \
  https://secure.walk.lab/ | grep Hostname
kubectl -n walk exec client -- curl -svk --resolve "secure.walk.lab:443:$TRAEFIK" https://secure.walk.lab/ 2>&1 |
  grep -E 'subject:|issuer:|SSL connection'
```

A host the controller has no certificate for gets the controller's own default certificate. If you ever see it for
your host, the `tls` section, the host name or the Secret is wrong:

```bash
kubectl -n walk exec client -- curl -svk --resolve "other.walk.lab:443:$TRAEFIK" https://other.walk.lab/ 2>&1 |
  grep 'subject:'
```

The `tls` section adds HTTPS; it does not turn plain HTTP off. That part is controller-specific. For Traefik it is an
annotation that limits the route to the HTTPS entry point (other controllers use a redirect annotation instead):

```bash
kubectl -n walk exec client -- curl -s -o /dev/null --write-out 'HTTP before: %{http_code}\n' \
  -H 'Host: secure.walk.lab' "http://$TRAEFIK/"
kubectl -n walk annotate ingress web traefik.ingress.kubernetes.io/router.entrypoints=websecure
sleep 3
kubectl -n walk exec client -- curl -s -o /dev/null --write-out 'HTTP after: %{http_code}\n' \
  -H 'Host: secure.walk.lab' "http://$TRAEFIK/"
kubectl -n walk exec client -- curl -s -o /dev/null --write-out 'HTTPS after: %{http_code}\n' --cacert /tmp/tls.crt \
  --resolve "secure.walk.lab:443:$TRAEFIK" https://secure.walk.lab/
```

From your own machine, the local cluster publishes Traefik's HTTPS port on 9443:
`curl --cacert tls.crt --resolve secure.walk.lab:9443:127.0.0.1 https://secure.walk.lab:9443/`.

## Encryption between Pods

Ingress TLS ends at the controller. Traffic from the controller to the Pod, and between Pods, is plain text unless
something encrypts it. Cilium can encrypt all Pod traffic between nodes with WireGuard or IPsec; here it is off:

```bash
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg encrypt status
```

Turning it on is a change to Cilium's Helm values, and Cilium's Pods restart (do not run this on the shared lab
cluster unless you mean to):

```text
helm upgrade cilium cilium/cilium -n kube-system --reuse-values \
  --set encryption.enabled=true --set encryption.type=wireguard
kubectl -n kube-system rollout restart daemonset/cilium
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg encrypt status   # Encryption: Wireguard
```

A service mesh does it per connection instead, with mutual TLS: each Pod gets a certificate, and both sides prove who
they are. In Istio, this makes plain-text traffic to a namespace's Pods fail:

```text
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: { name: default, namespace: payments }
spec:
  mtls: { mode: STRICT }
```

Check yourself:

1. Which two keys does a `kubernetes.io/tls` Secret hold, and how do you print the certificate's subject and expiry?
2. Your HTTPS host shows the controller's default certificate. Name two likely causes.
3. Does a `tls` section in an Ingress stop plain HTTP?
4. Ingress TLS is on. Is the traffic from the controller to the Pod encrypted?

Then practise: `./lab begin cks-06` (Ingress with TLS). CKNE walkthrough 3 shows Cilium and Hubble in more depth.

Clean up: `kubectl delete namespace walk`, and delete `tls.crt` and `tls.key`.
