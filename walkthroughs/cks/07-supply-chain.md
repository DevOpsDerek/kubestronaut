# 7. Know what you run: digests, scans and SBOMs

Exam domain: Supply Chain Security (image footprint, SBOM, static analysis, image scanning, registries).

## Tags move; digests do not

A tag such as `nginx:1.27` is a name the publisher can point at a new image at any time. The **digest** is the hash of
the image itself. The kubelet records which digest it actually ran:

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27
kubectl -n walk rollout status deployment web --timeout=2m
kubectl -n walk get pods -l app=web -o jsonpath='{.items[0].status.containerStatuses[0].imageID}{"\n"}'
```

Pin the Deployment to that exact image:

```bash
DIGEST=$(kubectl -n walk get pods -l app=web -o jsonpath='{.items[0].status.containerStatuses[0].imageID}')
kubectl -n walk set image deployment/web nginx="$DIGEST"
kubectl -n walk rollout status deployment web --timeout=2m
kubectl -n walk get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
```

`nginx:1.27@sha256:...` also works and keeps the tag readable; the digest wins. In the exam you will often need the
list of images that run in a namespace first:

```bash
kubectl -n walk get pods -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.spec.containers[*].image}{"\n"}{end}'
kubectl get pods -A -o jsonpath='{.items[*].spec.containers[*].image}' | tr ' ' '\n' | sort -u | head
```

## Scan images, and make an SBOM

Trivy finds known vulnerabilities (CVEs) in an image's packages. It is usually installed on the exam's node; here it
runs in a Pod. The first run downloads the vulnerability database, so it takes about a minute.

```bash
kubectl -n walk run trivy --image=aquasec/trivy:0.77.0 --restart=Never --command -- sh -c '
  echo "== nginx:1.27 (Debian)";        trivy image --quiet --severity HIGH,CRITICAL nginx:1.27 | grep Total
  echo "== nginx:1.27-alpine";          trivy image --quiet --severity HIGH,CRITICAL nginx:1.27-alpine | grep Total
  echo "== only CVEs with a fix";       trivy image --quiet --severity CRITICAL --ignore-unfixed nginx:1.27-alpine | grep Total
  echo "== SBOM";
  trivy image --quiet --format cyclonedx --output /tmp/sbom.json nginx:1.27-alpine
  echo "packages listed: $(grep -c "\"purl\"" /tmp/sbom.json)"
  trivy sbom --quiet --severity CRITICAL /tmp/sbom.json | grep Total'
kubectl -n walk wait --for=jsonpath='{.status.phase}'=Succeeded pod/trivy --timeout=10m
kubectl -n walk logs trivy
```

What to take from it:

- The smaller base image has far fewer packages, so far fewer findings. Distroless and `scratch` images go further: no
  shell and no package manager for an attacker to use.
- `--ignore-unfixed` hides CVEs that have no fixed version yet, which you cannot act on today.
- An **SBOM** (Software Bill of Materials, here CycloneDX) lists every package in the image. Scanning the SBOM later
  finds new CVEs without pulling the image again. `trivy image --format spdx-json` writes SPDX instead; the Kubernetes
  project's `bom generate` tool is another way to make one.
- In CI, `trivy image --exit-code 1 --severity CRITICAL <image>` fails the build when it finds a critical CVE.

## Scan manifests before they reach the cluster

Static analysis reads YAML and Dockerfiles and flags risky settings. `trivy config` does that for Kubernetes manifests
(the KSV checks):

```bash
cat > risky.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: risky }
spec:
  hostPID: true
  containers:
  - name: app
    image: busybox:latest
    command: [sleep, "3600"]
    securityContext: { privileged: true }
YAML
kubectl -n walk create configmap manifests --from-file=risky.yaml
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: scan-yaml }
spec:
  restartPolicy: Never
  containers:
  - name: trivy
    image: aquasec/trivy:0.77.0
    args: [config, --quiet, --severity, "MEDIUM,HIGH,CRITICAL", /scan]
    volumeMounts: [{ name: manifests, mountPath: /scan }]
  volumes: [{ name: manifests, configMap: { name: manifests } }]
YAML
kubectl -n walk wait --for=jsonpath='{.status.phase}'=Succeeded pod/scan-yaml --timeout=5m
kubectl -n walk logs scan-yaml | grep -E '^KSV'
```

`kubesec scan risky.yaml` gives a score and advice for the same kind of file (its container image has no ARM build, so
it is not run here). For Dockerfiles, look for these findings:

| Finding | Fix |
| --- | --- |
| `FROM ubuntu` or `:latest` | pin a version, or better a digest; prefer a small base |
| `curl ... \| sh` | download, check a checksum, then run |
| `ENV PASSWORD=...` or a copied key file | pass secrets at run time; every layer keeps what was added |
| no `USER` line | `USER 10001` so the container does not run as root |
| one stage with compilers and tools | multi-stage build: copy only the binary into the final image |

## Enforce it at admission

Scanning only helps if bad images are refused. Inside the cluster: a ValidatingAdmissionPolicy that allows only your
registry, or digests only (walkthrough 8, labs `cks-07` and `cks-19`). The older **ImagePolicyWebhook** admission
plugin sends each image to an external service that answers allow or deny; it is configured with an
`AdmissionConfiguration` file and a kubeconfig for the service, and `defaultAllow: false` makes it fail closed.

Check yourself:

1. Where do you find the digest of the image a Pod is really running?
2. Why does a smaller base image usually have fewer CVEs?
3. What is an SBOM useful for after the image has been scanned once?
4. A Dockerfile has `ENV DB_PASSWORD=...` in an early layer, removed in a later one. Is the password gone from the
   image?

Then practise: `./lab begin cks-19` (pin by digest), `./lab begin cks-22` (find a banned package with an SBOM),
`./lab begin cks-17` (fix static analysis findings) and `./lab begin cks-07` (trusted registry).

Clean up: `kubectl delete namespace walk`
