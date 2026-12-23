# Ingress and the Gateway API

Two APIs bring HTTP traffic from outside the cluster to Services. Ingress is the older one: a single object, read
by an ingress controller, with anything beyond hosts and paths left to the controller's own annotations. The
Gateway API splits the job by owner. A **GatewayClass** names a controller. A **Gateway**, owned by the platform
team, has the listeners: ports, protocols, host names, TLS, and which namespaces may attach. **Routes**, owned by the
app teams, attach to a Gateway and say where requests go. The CKA asks for both, the CKAD for Ingress, and the
CKNE goes furthest with the Gateway API.

| | Ingress | Gateway API |
|---|---|---|
| Objects | IngressClass, Ingress | GatewayClass, Gateway, HTTPRoute (also GRPCRoute, TLSRoute, TCPRoute, UDPRoute), ReferenceGrant |
| Matches on | Host and path | Host, path, headers, query parameters, method |
| Traffic split, header changes, redirects, rewrites | Controller annotations, different for each controller | Built in: `weight` and filters |
| Created with | `kubectl create ingress` or YAML | YAML only |

In this lab, Traefik implements both. The IngressClass `traefik` is the default. The shared Gateway `traefik-gateway`
in namespace `traefik` has one listener, `web` (HTTP on port 8000), that accepts routes from every namespace. From
your machine, `curl -H 'Host: shop.lab' http://localhost:9080/` reaches Traefik (`localhost:9443` for HTTPS); inside
the cluster, `http://traefik.traefik`. On AKS, use the external IP of the `traefik` Service, on ports 80 and 443.

## Ingress

| Command | What it does |
|---|---|
| `kubectl get ingressclass` | The controllers installed. `(default)` marks the class an Ingress gets when it names none. |
| `kubectl create ingress shop --class=traefik --rule="shop.lab/api*=api:80" --rule="shop.lab/*=web:80"` | One Ingress with two paths. A trailing `*` makes a `Prefix` path; without it the path is `Exact`. |
| `--rule="shop.lab/*=web:80,tls=shop-tls"` | TLS for that host, with the certificate in Secret `shop-tls` in the same namespace. |
| `--default-backend=web:80` | Where requests that match no rule go. |
| `--annotation=KEY=VALUE` | Controller-specific settings, such as rewrites. Every controller has its own. |
| `kubectl create secret tls shop-tls --cert=tls.crt --key=tls.key` | The TLS Secret (type `kubernetes.io/tls`). Gateways use the same kind of Secret. |
| `kubectl get ingress -A` | Class, hosts and address. The controller fills in the address when it publishes one; Traefik is a NodePort in the local lab, so it stays empty there. |
| `kubectl describe ingress shop` | Each path's backend. A missing Service shows as `nothing:80 (<error: services "nothing" not found>)`. |

`Prefix` compares whole path elements: `/api` matches `/api` and `/api/v1`, but not `/apiv1`. When several paths
match, the longest wins, and `Exact` beats `Prefix` on a tie.

Lab exercises: `ckad-12` (Ingress), `cks-06` (Ingress with TLS). Walkthrough: `./lab walk ckad 11`.

## Gateway API

| Command | What it does |
|---|---|
| `kubectl get gatewayclass` | Controllers that can run Gateways. `ACCEPTED=True` means the controller has claimed the class. Short name `gc`. |
| `kubectl get gateway -A` | Gateways, their class and address, and whether they are `PROGRAMMED` into the data plane. Short name `gtw`. |
| `kubectl describe gateway NAME -n NS` | Each listener's conditions and `Attached Routes`: the first thing to check when a route does nothing. |
| `kubectl get httproute -A` | Routes and their host names. A route's status is kept per Gateway, so read it with the next command. |
| `kubectl get httproute NAME -o jsonpath='{range .status.parents[*].conditions[*]}{.type}={.status} {.reason}{"\n"}{end}'` | `Accepted` (the Gateway took the route) and `ResolvedRefs` (its backends exist and may be used). |
| `kubectl get referencegrant -A` | What may be referred to from another namespace. Short name `refgrant`. |
| `kubectl api-resources --api-group=gateway.networking.k8s.io` | Which Gateway API kinds this cluster has, their API versions and short names. |
| `kubectl explain httproute.spec.rules.filters` | Field documentation, without leaving the terminal. |

There is no `kubectl create` for these kinds, so you write the YAML. The Gateway page in the Kubernetes
documentation (Concepts, Services, Load Balancing, and Networking) has examples to start from.

### A route

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
  namespace: shop
spec:
  parentRefs:                       # the Gateway to attach to
  - name: traefik-gateway
    namespace: traefik
    sectionName: web                # one listener of it; leave out for all of them
  hostnames: [shop.lab]
  rules:
  - matches:
    - path: {type: PathPrefix, value: /api}
    filters:                        # /api/x reaches the backend as /x
    - type: URLRewrite
      urlRewrite:
        path: {type: ReplacePrefixMatch, replacePrefixMatch: /}
    backendRefs:
    - {name: api, port: 80}
  - matches:
    - headers: [{name: x-canary, value: "true"}]
    backendRefs:
    - {name: web-v2, port: 80}
  - filters:                        # no matches: every other request
    - type: RequestHeaderModifier
      requestHeaderModifier:
        add: [{name: x-env, value: lab}]
    backendRefs:                    # a 90/10 split
    - {name: web-v1, port: 80, weight: 90}
    - {name: web-v2, port: 80, weight: 10}
```

Tested in the lab: `/api/hostname` reached `api` as `/hostname`, a request with `x-canary: true` reached `web-v2`,
the backend received `x-env: lab`, and 40 requests split 36 to 4.

- A request goes to the most specific match, whatever the order of the rules. An `Exact` path beats a `PathPrefix`,
  a longer prefix beats a shorter one, then a method match wins, then more header matches, then more query parameter
  matches. A rule without `matches` matches every path, as `PathPrefix /` does.
- Other filters: `RequestRedirect` with `{scheme: https, statusCode: 301}` sends clients to HTTPS (tested: `301
  https://secure.lab/x`). `ResponseHeaderModifier` changes response headers. `RequestMirror` copies requests to a
  second backend, where the controller supports it.

### A Gateway of your own

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: edge
  namespace: shop
spec:
  gatewayClassName: traefik
  listeners:
  - name: http
    protocol: HTTP
    port: 8000                      # Traefik's internal HTTP port in this lab
    hostname: "*.shop.lab"          # optional: only routes for these hosts may attach
    allowedRoutes:
      namespaces: {from: Same}      # the default. Or All, or Selector with a label selector
  - name: https
    protocol: HTTPS
    port: 8443                      # Traefik's internal HTTPS port in this lab
    hostname: shop.lab
    tls:
      mode: Terminate
      certificateRefs: [{name: shop-tls}]   # a kubernetes.io/tls Secret in the Gateway's namespace
```

To test the HTTPS listener from your machine: `curl -kv --connect-to ::localhost:9443 https://shop.lab/`.

### Across namespaces

A route that sends traffic to a Service in another namespace needs that namespace's permission, a ReferenceGrant:

```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: ReferenceGrant
metadata:
  name: routes-from-shop
  namespace: backend                # where the Service is
spec:
  from:
  - {group: gateway.networking.k8s.io, kind: HTTPRoute, namespace: shop}
  to:
  - {group: "", kind: Service}      # "" is the core API group
```

Without it, the route has `ResolvedRefs=False` with reason `RefNotPermitted`, and Traefik answers 500. A Gateway that
uses a TLS Secret from another namespace needs one too, with `kind: Gateway` in `from` and `kind: Secret` in `to`.

This lab has Gateway API 1.7, where ReferenceGrant and the TCP, TLS and UDP routes are `v1`. Older clusters may
only have ReferenceGrant as `v1beta1`, and those routes only in the experimental channel. `kubectl api-resources`
shows what yours serves.

### Why a route does nothing

Each reason below was produced in the lab, with Traefik:

| Route status | What it means | Fix |
|---|---|---|
| No status at all | No controller has looked at it: `parentRefs` names a Gateway that does not exist (tested), or one whose class no controller runs. | Check the name and namespace with `kubectl get gateway -A`, and the class with `kubectl get gatewayclass`. |
| `Accepted=False`, `NoMatchingParent` | The Gateway exists, but no listener has the `sectionName` (or `port`) given. | `kubectl describe gateway` lists the listener names. |
| `Accepted=False`, `NotAllowedByListeners` | The listener does not take routes from this namespace. `allowedRoutes.namespaces.from` defaults to `Same`. | Set `from: All`, or `from: Selector` with a namespace label, on the listener. |
| `Accepted=False`, `NoMatchingListenerHostname` | None of the route's `hostnames` fits the listener's `hostname`: `*.own.lab` does not cover `b.other.lab`. | Change either host name. |
| `ResolvedRefs=False`, `BackendNotFound` | A Service in `backendRefs` does not exist. Traefik answers 500. | Fix the name, or create the Service. |
| `ResolvedRefs=False`, `RefNotPermitted` | The Service is in another namespace and no ReferenceGrant allows it. | Add a ReferenceGrant in the Service's namespace. |

When the status is fine but requests still fail, check the Service's endpoints (`kubectl get endpointslices -l
kubernetes.io/service-name=NAME`) and the `Host` header you send.

## Certificates from cert-manager

`./lab addon cert-manager` installs it, with its Gateway API support turned on.

| Command or field | What it does |
|---|---|
| `kubectl get issuer,clusterissuer -A` | Where certificates come from: self-signed, a CA in a Secret, or ACME (Let's Encrypt). An Issuer serves one namespace; a ClusterIssuer serves all. |
| `kubectl get certificate -A` | Certificates and whether they are `READY`. The result goes into the Secret named in `spec.secretName`. |
| `kubectl describe certificate NAME` | Events, and why one is not ready. Then `kubectl get certificaterequest`, and for ACME, `order` and `challenge`. |
| Annotation `cert-manager.io/issuer: NAME` (or `cert-manager.io/cluster-issuer`) | On a Gateway or an Ingress: cert-manager creates a Certificate for each TLS host, stored in the Secret the listener or the Ingress names. |

Lab exercises: `cka-04` (Gateway API), `ckne-03` (TLS on a Gateway), `ckne-04` (traffic split), `ckne-12`
(cert-manager), `ckne-14` (route filters), `ckne-21` (header routing). Walkthrough: `./lab walk ckne 4`.
