# 10. Admission control: the last gate before etcd

Exam domain: Kubernetes Security Fundamentals (admission control), Cluster Component Security (API server).

Every request that changes something passes through the same steps in the API server:

```text
request -> authentication -> authorization -> mutating admission -> schema validation -> validating admission -> etcd
           (who are you?)    (may you?)        (change the object)                         (accept it or not?)
```

Admission sees creates, updates, deletes and connects (`exec`, `attach`, `port-forward`). It never sees reads: `get`,
`list` and `watch` are decided by authorization alone. Mutating admission may change the object; validating admission
may only accept or refuse it, and one refusal is enough.

```bash
kubectl create namespace walk
```

## Built-in plugins

Admission plugins are compiled into the API server. Most are on by default, and `--enable-admission-plugins` adds
more:

```bash
kubectl -n kube-system exec kube-apiserver-kubestronaut-control-plane -- kube-apiserver -h |
  grep -o 'default enabled ones ([^)]*)' | tr ',' '\n'
kubectl -n kube-system get pod -l component=kube-apiserver -o jsonpath='{.items[0].spec.containers[0].command}' |
  jq -r '.[]' | grep admission
```

The ones that matter most for security:

| Plugin | On by default | What it does |
| --- | --- | --- |
| `NamespaceLifecycle` | yes | refuses objects in a namespace that does not exist or is being deleted |
| `ServiceAccount` | yes | sets `serviceAccountName: default` if none is given and mounts its token |
| `LimitRanger` | yes | fills in default requests and limits from a LimitRange, refuses values outside its range |
| `ResourceQuota` | yes | refuses what would take a namespace over its quota |
| `PodSecurity` | yes | enforces the Pod Security Standards (walkthrough 1) |
| `NodeRestriction` | no, kubeadm adds it | limits what kubelets may change (walkthrough 9) |
| `AlwaysPullImages` | no | forces `imagePullPolicy: Always`, so a Pod cannot use a private image another tenant left on the node |
| `ImagePolicyWebhook` | no | asks an outside service whether each image is allowed |
| `DenyServiceExternalIPs` | no | refuses Services that set `externalIPs`, which can hijack traffic (CVE-2020-8554) |

Switching built-in plugins on or off means changing the API server's flags, so it needs the control plane. On AKS you
cannot; you use the dynamic kinds below instead.

## Watch mutation happen

Ask for the same Pod twice: once as kubectl would send it (client dry run), and once as the API server would store it
(server dry run, which runs admission but saves nothing):

```bash
kubectl -n walk run demo --image=nginx:1.27 --dry-run=client -o yaml > client.yaml
kubectl -n walk run demo --image=nginx:1.27 --dry-run=server -o yaml > server.yaml
diff client.yaml server.yaml
```

Part of the difference is plain API defaults (`imagePullPolicy`, `schedulerName`, `terminationGracePeriodSeconds`).
The rest was added by admission plugins:

- `ServiceAccount`: `serviceAccountName: default`, the `kube-api-access-...` projected volume with a token, and its
  mount at `/var/run/secrets/kubernetes.io/serviceaccount`.
- `DefaultTolerationSeconds`: the two tolerations that let the Pod stay 300 seconds on a node that is not ready or
  unreachable.
- `Priority`: `priority: 0`, from the default priority class.

A LimitRange is configuration for the `LimitRanger` plugin. Add one and ask again:

```bash
kubectl -n walk apply -f - <<'EOF'
apiVersion: v1
kind: LimitRange
metadata:
  name: defaults
spec:
  limits:
  - type: Container
    default: {cpu: 200m, memory: 128Mi}
    defaultRequest: {cpu: 50m, memory: 64Mi}
EOF
kubectl -n walk run demo --image=nginx:1.27 --dry-run=server -o yaml | grep -E -A6 'limit-ranger|resources:'
```

The plugin filled in requests and limits and left a note in the `kubernetes.io/limit-ranger` annotation.

`NamespaceLifecycle` is just as easy to see:

```bash
kubectl -n does-not-exist run demo --image=nginx:1.27
```

## Your own rules, without a webhook

Admission policies are API objects with rules written in CEL, run inside the API server. A **policy** says what to
check or change, and a **binding** says where it applies. This mutating policy gives every new Pod in `walk` the
`RuntimeDefault` seccomp profile, unless it already chose one:

```bash
kubectl apply -f - <<'EOF'
apiVersion: admissionregistration.k8s.io/v1
kind: MutatingAdmissionPolicy
metadata:
  name: walk-default-seccomp
spec:
  matchConstraints:
    resourceRules:
    - apiGroups: [""]
      apiVersions: ["v1"]
      operations: ["CREATE"]
      resources: ["pods"]
  matchConditions:
  - name: no-seccomp-profile-yet
    expression: "!has(object.spec.securityContext) || !has(object.spec.securityContext.seccompProfile)"
  failurePolicy: Fail
  reinvocationPolicy: Never
  mutations:
  - patchType: ApplyConfiguration
    applyConfiguration:
      expression: >
        Object{
          spec: Object.spec{
            securityContext: Object.spec.securityContext{
              seccompProfile: Object.spec.securityContext.seccompProfile{type: "RuntimeDefault"}
            }
          }
        }
---
apiVersion: admissionregistration.k8s.io/v1
kind: MutatingAdmissionPolicyBinding
metadata:
  name: walk-default-seccomp
spec:
  policyName: walk-default-seccomp
  matchResources:
    namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: walk
EOF
sleep 3
kubectl -n walk run demo --image=nginx:1.27 --dry-run=server -o jsonpath='{.spec.securityContext}{"\n"}'
kubectl -n walk run demo --image=nginx:1.27 --dry-run=server -o jsonpath='{.spec.securityContext}{"\n"}' \
  --overrides='{"spec":{"securityContext":{"seccompProfile":{"type":"Unconfined"}}}}'
kubectl -n default run demo --image=nginx:1.27 --dry-run=server -o jsonpath='{.spec.securityContext}{"\n"}'
```

The first Pod got the profile, the second kept its own choice, and the Pod in `default` was not touched because the
binding does not cover that namespace. Mutation sets safe defaults; refusing `Unconfined` is a job for validation
(Pod Security `restricted` does exactly that).

A validating policy can enforce rules Pod Security knows nothing about, such as keeping every Service in `walk`
internal:

```bash
kubectl apply -f - <<'EOF'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata:
  name: walk-internal-services
spec:
  failurePolicy: Fail
  matchConstraints:
    resourceRules:
    - apiGroups: [""]
      apiVersions: ["v1"]
      operations: ["CREATE", "UPDATE"]
      resources: ["services"]
  validations:
  - expression: "!(object.spec.type in ['NodePort', 'LoadBalancer'])"
    messageExpression: "'Service type ' + object.spec.type + ' is not allowed here: keep Services internal (ClusterIP)'"
    reason: Forbidden
---
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata:
  name: walk-internal-services
spec:
  policyName: walk-internal-services
  validationActions: [Deny]
  matchResources:
    namespaceSelector:
      matchLabels:
        kubernetes.io/metadata.name: walk
EOF
sleep 3
kubectl -n walk create service nodeport web --tcp=80:80
kubectl -n walk create service clusterip web --tcp=80:80
kubectl -n walk patch service web -p '{"spec":{"type":"LoadBalancer"}}'
```

The policy checks updates too, so the Service cannot be switched to `LoadBalancer` after it was created. CKS
walkthrough 8 goes further with policies (variables, `Warn` and `Audit` actions, type checking).

## Webhooks

Kyverno, OPA Gatekeeper and image signature checkers work as **admission webhooks**: the API server sends the whole
object to an HTTPS service and waits for its answer. This cluster has none until you add one (`./lab addon kyverno`):

```bash
kubectl get mutatingwebhookconfigurations,validatingwebhookconfigurations
```

A webhook configuration looks like this, and most of its fields are security decisions:

```text
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingWebhookConfiguration
metadata:
  name: policy-engine
webhooks:
- name: validate.policy-engine.example.com
  clientConfig:
    service: {namespace: policy-engine, name: webhook, path: /validate}
    caBundle: LS0tLS1CRUdJTi...       # the CA the API server uses to check the webhook's TLS certificate
  rules:
  - operations: ["CREATE", "UPDATE"]
    apiGroups: [""]
    apiVersions: ["v1"]
    resources: ["pods"]
  namespaceSelector:                  # namespaces left out here are not checked at all
    matchExpressions:
    - {key: kubernetes.io/metadata.name, operator: NotIn, values: [kube-system]}
  failurePolicy: Fail                 # Fail: no answer means no; Ignore: no answer means yes
  timeoutSeconds: 5
  sideEffects: None
  admissionReviewVersions: ["v1"]
```

- `failurePolicy: Ignore` fails open: if the webhook is down or slow, everything is let through. `Fail` fails closed,
  which is safer, but a broken webhook then blocks every matching request, so exempt `kube-system` to avoid locking
  yourself out.
- Selectors are bypass paths. If a user can label their own namespace or object into the exempt set, the policy no
  longer applies to them.
- A webhook receives full objects. One that matches Secrets sees their values, so it must be trusted like the API server.
- Anyone who can edit webhook configurations or admission policies can switch the guards off or send every object to
  a server of their choosing. Grant write access to `admissionregistration.k8s.io` as carefully as `cluster-admin`.

Check yourself:

1. In what order do authentication, authorization and the two admission phases run? Which phase may change the
   object?
2. Which built-in plugin added the token volume to the Pod, and which added the two tolerations?
3. A validating webhook is down and its `failurePolicy` is `Ignore`. What happens to new Pods, and why is that a risk?
4. Why is the right to edit admission policies or webhook configurations as sensitive as `cluster-admin`?

Clean up:

```bash
kubectl delete validatingadmissionpolicybinding,validatingadmissionpolicy walk-internal-services
kubectl delete mutatingadmissionpolicybinding,mutatingadmissionpolicy walk-default-seccomp
kubectl delete namespace walk
rm -f client.yaml server.yaml
```
