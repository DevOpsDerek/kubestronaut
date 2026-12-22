# 8. Refuse bad Pods with a ValidatingAdmissionPolicy

Exam domain: Supply Chain Security (allow only trusted images), Minimize Microservice Vulnerabilities (admission
controllers).

A **ValidatingAdmissionPolicy** checks objects with CEL expressions inside the API server: no webhook and no extra
software. It has two parts: the **policy** (what to check) and a **binding** (where, and what to do on failure).

```bash
kubectl create namespace walk
kubectl label namespace walk policy.walk/images=enforced
```

## The policy

This one refuses `:latest` and images without a tag or digest, in containers and init containers:

```bash
kubectl apply -f - <<'YAML'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata: { name: walk-image-tags }
spec:
  failurePolicy: Fail
  matchConstraints:
    resourceRules:
    - apiGroups: [""]
      apiVersions: [v1]
      operations: [CREATE, UPDATE]
      resources: [pods]
  variables:
  - name: containers
    expression: "object.spec.containers + (has(object.spec.initContainers) ? object.spec.initContainers : [])"
  validations:
  - expression: "variables.containers.all(c, !c.image.endsWith(':latest'))"
    messageExpression: "'the :latest tag is not allowed: ' + variables.containers.filter(c, c.image.endsWith(':latest')).map(c, c.image).join(', ')"
  - expression: "variables.containers.all(c, c.image.contains('@sha256:') || c.image.substring(c.image.lastIndexOf('/') + 1).contains(':'))"
    message: "every image needs a tag or a digest"
YAML
```

How to read it:

| Part | Meaning |
| --- | --- |
| `matchConstraints` | which requests the policy can ever see: here, creating or updating Pods |
| `variables` | named expressions, used as `variables.<name>` |
| `validations[].expression` | must be `true`, or the request fails |
| `object` | the object being created; `oldObject` is the previous one on UPDATE |
| `all`, `exists`, `filter`, `map` | CEL list macros: `list.all(x, condition)` |
| `message` / `messageExpression` | the text the user sees |

The `lastIndexOf('/')` part looks for the tag after the last `/`, so a registry with a port, such as
`localhost:5000/app`, does not count as tagged.

## The binding

Nothing is checked until a binding says where. This one applies to namespaces with the label, and denies:

```bash
kubectl apply -f - <<'YAML'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata: { name: walk-image-tags }
spec:
  policyName: walk-image-tags
  validationActions: [Deny]
  matchResources:
    namespaceSelector:
      matchLabels: { policy.walk/images: enforced }
YAML
sleep 3
kubectl -n walk run latest --image=nginx:latest || true
kubectl -n walk run untagged --image=nginx || true
kubectl -n walk run port --image=localhost:5000/app || true
kubectl -n walk run good --image=nginx:1.27 --dry-run=server
```

Namespaces without the label are not affected:

```bash
kubectl run other --image=nginx:latest --dry-run=server
```

## Roll it out gently

`validationActions` can be `Deny`, `Warn` (the user sees a warning, the request succeeds) and `Audit` (recorded in the
audit log). Start with `[Warn, Audit]`, look at what would fail, then switch to `[Deny]`:

```bash
kubectl patch validatingadmissionpolicybinding walk-image-tags --type=merge -p '{"spec":{"validationActions":["Warn","Audit"]}}'
sleep 3
kubectl -n walk run warned --image=nginx:latest --dry-run=server
kubectl patch validatingadmissionpolicybinding walk-image-tags --type=merge -p '{"spec":{"validationActions":["Deny"]}}'
```

Like Pod Security Admission, a policy on `pods` lets a Deployment through and stops its Pods: the error is in the
ReplicaSet's events (`kubectl events --types=Warning`). Add `deployments`, `statefulsets` and so on to `resources`, with
expressions on `object.spec.template.spec`, to catch them at `kubectl apply`.

## When the expression is wrong

A typo in a field name does not stop you creating the policy. The API server type-checks it and writes the problem into
the policy's status:

```bash
kubectl apply -f - <<'YAML'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata: { name: walk-typo }
spec:
  matchConstraints:
    resourceRules:
    - { apiGroups: [""], apiVersions: [v1], operations: [CREATE], resources: [pods] }
  validations:
  - expression: "object.spec.container.all(c, c.image != '')"
YAML
sleep 3
kubectl get validatingadmissionpolicy walk-typo -o jsonpath='{.status.typeChecking}'; echo
```

`failurePolicy` decides what happens when an expression fails at run time: `Fail` refuses the request (safer), `Ignore`
lets it through.

Before this feature, the same job needed an admission webhook such as OPA Gatekeeper or Kyverno, or the
ImagePolicyWebhook plugin. Policies can also take settings from another object (`paramKind`, for example a ConfigMap
with a list of registries), so one policy serves many namespaces with different values.

Check yourself:

1. What does the binding add that the policy does not have?
2. Write a CEL expression that is true when every container's image starts with `registry.k8s.io/`.
3. You want to know what a new policy would break, without breaking it. Which `validationActions` do you use?
4. A policy has a typo in a field name. Where do you see it?

Then practise: `./lab begin cks-07` (allow only a trusted registry) and `./lab begin cks-19` (pin images by digest).

Clean up:

```bash
kubectl delete validatingadmissionpolicybinding walk-image-tags
kubectl delete validatingadmissionpolicy walk-image-tags walk-typo
kubectl delete namespace walk
```
