# Helm: install and manage charts

Helm installs packaged applications (charts) as **releases**, keeps a revision history for each, and can roll
them back. It is in the CKA and CKAD curricula. Lab exercises: `cka-12`, `ckad-15`.

A release belongs to a namespace: add `-n NS` to every command, or Helm looks in the current one.

## Finding charts

| Command | What it does |
|---|---|
| `helm repo add bitnami https://charts.bitnami.com/bitnami` | Adds a chart repository under a short name. |
| `helm repo update` | Refreshes the index of every added repository. Run it before searching or installing. |
| `helm repo list` | Repositories you have added. |
| `helm search repo nginx` | Searches added repositories. `--versions` lists every chart version, not just the latest. |
| `helm search hub nginx` | Searches Artifact Hub online. |
| `helm show values bitnami/nginx` | The chart's default values: every setting you can change. Save it with `> values.yaml` and edit. |
| `helm show chart bitnami/nginx` | Chart metadata: version and app version. |
| `helm pull bitnami/nginx --untar` | Downloads the chart into a folder, to read or change its templates. |

## Installing and changing

| Command | What it does |
|---|---|
| `helm install web bitnami/nginx -n web --create-namespace` | Installs the chart as release `web`, creating the namespace if needed. |
| `helm install web ./mychart` | Installs from a local folder (or `.tgz`). |
| `helm install web oci://registry.example.com/charts/web --version 1.2.0` | Installs from an OCI registry. |
| `... --set replicaCount=3 --set service.type=NodePort` | Overrides values on the command line. Nested keys use dots; lists use `x[0]=y`. |
| `... -f values.yaml` | Overrides values from a file. Several `-f` files are merged, later ones winning. |
| `... --version 15.4.2` | Installs a specific chart version, not the latest. |
| `... --wait --timeout 5m` | Waits until the resources are ready before reporting success. |
| `helm upgrade web bitnami/nginx --reuse-values --set replicaCount=5` | Upgrades the release. **Without `--reuse-values` (or `-f` again), values you set before go back to defaults.** |
| `helm upgrade --install web bitnami/nginx` | Installs if the release does not exist, upgrades if it does. Common in scripts and CI. |
| `helm template web bitnami/nginx -f values.yaml` | Renders the manifests without installing anything: check what a values change does. |
| `helm lint ./mychart` | Checks a chart for problems. |
| `helm uninstall web -n web` | Removes the release and the resources it created. `--keep-history` keeps its record. |

## Inspecting and rolling back

| Command | What it does |
|---|---|
| `helm list -n web` | Releases in a namespace, with revision, status and chart version. `-A` for all namespaces; `-a` includes failed and pending ones. |
| `helm status web -n web` | The release's state and the chart's notes. |
| `helm history web -n web` | Every revision with its status and description. Find the last good one here. |
| `helm get values web -n web` | The values **you** set. `--all` includes defaults; `--revision 2` shows an older revision. |
| `helm get manifest web -n web` | The exact manifests Helm applied. |
| `helm rollback web 2 -n web` | Returns to revision 2. This creates a **new** revision (with revision 2's contents). |

Helm stores each revision as a Secret in the release's namespace (`sh.helm.release.v1.NAME.vN`), so deleting the
namespace removes the release record too.

## Exam tips

- Read the task for the exact release name, namespace, chart version and values.
- `helm show values CHART | grep -n -A5 service` is a quick way to find a value's name.
- After installing, check with `helm list` and `kubectl get all -n NS`.
