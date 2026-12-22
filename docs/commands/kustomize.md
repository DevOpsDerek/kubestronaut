# Kustomize: one base, many environments

Kustomize builds Kubernetes YAML from plain manifests plus a `kustomization.yaml` that says what to change: names,
labels, images, replica counts, generated ConfigMaps and Secrets, patches. No templates. It is built into `kubectl`
(`kubectl version --client` shows which Kustomize version), and it is in the CKA and CKAD curricula. Lab exercises:
`ckad-06`, `cka-12`. Walkthrough: `./lab walk cka 9`.

## The commands

| Command | What it does |
|---|---|
| `kubectl kustomize overlays/prod` | Prints the YAML the folder builds. Always look before you apply. |
| `kubectl apply -k overlays/prod` | Builds the folder and applies the result. |
| `kubectl delete -k overlays/prod` | Deletes everything the folder builds. |
| `kubectl diff -k overlays/prod` | Shows what applying would change in the cluster. |
| `kubectl kustomize overlays/prod \| kubectl apply --dry-run=server -f -` | Checks the result against the API server without changing anything. |
| `kustomize edit set image nginx=nginx:1.29` | Edits `kustomization.yaml` for you (the standalone `kustomize` binary only). |

The argument is a **folder** that contains `kustomization.yaml`, not the file itself.

## Base and overlays

```text
app/
├── base/
│   ├── kustomization.yaml      resources: [deployment.yaml, service.yaml]
│   ├── deployment.yaml
│   └── service.yaml
└── overlays/
    ├── dev/kustomization.yaml  resources: [../../base] + dev changes
    └── prod/kustomization.yaml resources: [../../base] + prod changes
```

The base is complete, valid YAML that you could apply on its own. Each overlay lists the base under `resources` and
changes only what differs. An overlay can also list other overlays, single files and remote bases (a Git URL).

## The fields you will use

```yaml
resources: [../../base]           # files, folders or other kustomizations to include
namespace: prod                   # sets metadata.namespace on every namespaced object
namePrefix: prod-                 # prod-web; references (Services, ConfigMap names) are updated to match
nameSuffix: -v2
labels:
- pairs: { env: prod }
  includeSelectors: false         # true would also add it to selectors: see the trap below
  includeTemplates: true          # also on Pod templates, so the Pods get it
commonAnnotations: { owner: team-shop }
images:
- name: nginx                     # matches the image name in the manifests
  newName: registry.example.com/nginx
  newTag: "1.29"                  # or digest: sha256:...
replicas:
- name: web
  count: 3
configMapGenerator:
- name: settings
  literals: [MODE=prod]
  files: [app.properties]         # key = file name; or key=path
secretGenerator:
- name: creds
  literals: [password=s3cret]
generatorOptions:
  disableNameSuffixHash: false    # keep the hash: see below
patches:
- path: memory-limit.yaml         # a strategic merge patch in a file
- target: { kind: Deployment, name: web }
  patch: |-                       # a JSON 6902 patch, inline
    - op: add
      path: /spec/template/spec/containers/0/envFrom
      value: [{ configMapRef: { name: settings } }]
```

A strategic merge patch is a partial object: `apiVersion`, `kind` and `metadata.name` to find the target, then only the
fields to change. Containers are matched by `name`, so you can change one container without repeating the others:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata: { name: web }
spec:
  template:
    spec:
      containers:
      - name: web
        resources: { limits: { memory: 128Mi } }
```

A JSON 6902 patch is a list of operations (`add`, `replace`, `remove`) on paths, for what a merge cannot express,
such as removing a field or changing one item of a list by index.

## Generated ConfigMaps and Secrets

Generators add a hash of the content to the name (`prod-settings-2h42td9ggm`) and update every reference to it in
the same build. Change a value and the name changes, so the Deployment's Pod template changes and the Pods restart
with the new settings. That is the point of the hash: with `disableNameSuffixHash: true`, a changed ConfigMap does not
restart anything. The old generated ConfigMaps stay in the cluster until you delete them.

## Traps

| Trap | What happens | Do this instead |
|---|---|---|
| `commonLabels` (deprecated) | adds the label to **selectors** too; a Deployment's selector cannot change, so the next apply to an existing Deployment fails | `labels:` with `includeSelectors: false` |
| `kubectl apply -f overlays/prod` | `-f` does not run Kustomize: it fails on `kustomization.yaml` ("apiVersion not set, kind not set") | `kubectl apply -k overlays/prod` |
| a resource in the folder but not under `resources:` | it is silently left out | list every file |
| a strategic merge patch for a name that does not exist | the build fails with "no matches for Id" | use the name from the base, before any `namePrefix` |
| a patch with a `target:` that matches nothing | silently skipped: no error, no change | read the built YAML before applying |

## Helm or Kustomize?

Helm packages an application with templates and values, and tracks releases you can roll back. Kustomize patches YAML
you already have, and keeps no state in the cluster. They combine: render a chart with `helm template`, then patch the
output with Kustomize (or use `helmCharts:` in a kustomization, which needs `kubectl kustomize --enable-helm`).
See the [Helm guide](helm.md).
