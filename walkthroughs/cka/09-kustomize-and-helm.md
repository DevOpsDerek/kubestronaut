# 9. Install and change things with Kustomize and Helm

Exam domain: Cluster Architecture, Installation and Configuration (Helm and Kustomize).

Both tools turn files into Kubernetes objects. Kustomize patches plain YAML and is built into `kubectl`. Helm fills
in templates from values, and remembers each install as a release that you can upgrade and roll back.

**Kustomize.** A base holds the plain objects; an overlay says what to change for one environment:

```bash
kubectl create namespace walk
cd "$(mktemp -d)" && mkdir -p base overlays/prod
kubectl create deployment web --image=nginx:1.27 --port=80 --dry-run=client -o yaml > base/deployment.yaml
kubectl create service clusterip web --tcp=80:80 --dry-run=client -o yaml > base/service.yaml
cat > base/kustomization.yaml <<'YAML'
resources: [deployment.yaml, service.yaml]
YAML
cat > overlays/prod/kustomization.yaml <<'YAML'
resources: [../../base]
namespace: walk
namePrefix: prod-
labels:
- pairs: { env: prod }
images:
- name: nginx
  newName: traefik/whoami
  newTag: v1.11
replicas:
- name: web
  count: 2
configMapGenerator:
- name: web-config
  literals: [GREETING=hello]
patches:
- target: { kind: Deployment, name: web }
  patch: |-
    - op: add
      path: /spec/template/spec/containers/0/envFrom
      value: [{ configMapRef: { name: web-config } }]
YAML
kubectl kustomize overlays/prod | grep -E 'name: |image:|replicas:|env: prod'
```

Read the output before you apply it. Every name has the `prod-` prefix, and so does every reference to a name: the
Service still selects the Deployment's Pods, and the `configMapRef` points at the generated ConfigMap, whose name also
ends in a hash of its contents. Apply it:

```bash
kubectl apply -k overlays/prod
kubectl -n walk rollout status deployment/prod-web --timeout=2m
kubectl -n walk get deployments,services,configmaps -l env=prod
```

Change the generated ConfigMap and apply again. Its contents change, so its hash changes, so the Deployment's Pod
template changes, and the Pods are replaced with the new setting. Without the hash, Pods would keep the old values
until something else restarted them:

```bash
perl -pi -e 's/GREETING=hello/GREETING=bonjour/' overlays/prod/kustomization.yaml    # or edit the file
kubectl apply -k overlays/prod
kubectl -n walk rollout status deployment/prod-web --timeout=2m
kubectl -n walk get configmaps -l env=prod          # a new ConfigMap, with a new hash
kubectl -n walk get deployment prod-web -o jsonpath='{.spec.template.spec.containers[0].envFrom[0].configMapRef.name}{"\n"}'
```

`kubectl delete -k overlays/prod` removes everything the overlay made.

**Helm.** A chart is a folder of templates plus `values.yaml`. `helm create` writes a working example chart, and
`helm template` shows what it renders without installing anything:

```bash
helm create demo >/dev/null
ls demo demo/templates
helm template demo ./demo --set replicaCount=3 | grep -E '^kind:|replicas:|image:'
```

Install it as a release, overriding a few values, then upgrade and roll back:

```bash
helm install demo ./demo -n walk --set image.repository=traefik/whoami --set image.tag=v1.11
helm list -n walk
helm get values demo -n walk                        # only what you set; helm get values --all shows everything
helm upgrade demo ./demo -n walk --reuse-values --set replicaCount=2
kubectl -n walk rollout status deployment/demo --timeout=2m
kubectl -n walk get deployment demo                 # 2 replicas
helm history demo -n walk
helm rollback demo 1 -n walk
helm history demo -n walk                           # the rollback is a new revision, 3
kubectl -n walk rollout status deployment/demo --timeout=2m
kubectl -n walk get deployment demo                 # back to 1 replica
```

Watch out for `--reuse-values`. Without it, `helm upgrade` starts again from the chart's defaults plus whatever you
pass on that command line, so the image settings from the install would have been lost. Installing from a repository
works the same way, with a chart reference instead of a folder:

```text
helm repo add traefik https://traefik.github.io/charts && helm repo update
helm search repo traefik/traefik --versions | head -n 5     # chart versions and app versions
helm show values traefik/traefik > values.yaml               # every setting, with comments
helm install traefik traefik/traefik -n traefik --create-namespace --version <chart version> -f values.yaml
```

Check yourself:

1. Which command shows what an overlay would apply, without applying it?
2. Why does Kustomize add a hash to the names of generated ConfigMaps?
3. You ran `helm upgrade` with one `--set` and lost the other settings. What happened, and how do you avoid it?
4. After `helm rollback demo 1`, why is the new revision 3 and not 1?

Then practise: `./lab begin cka-12` (Helm releases), `ckad-06` (a Kustomize overlay) and `ckad-15` (roll back a Helm
release).

Clean up: `kubectl delete namespace walk`
