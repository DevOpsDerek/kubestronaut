# 11. Delivering apps: desired state in Git, drift and GitOps

Exam domain: Cloud Native Application Delivery (application delivery fundamentals, GitOps, CI/CD).

`kubectl create`, `scale` and `set image` are **imperative**: each one tells the cluster to do something now, and
afterwards nothing records what you meant. `kubectl apply -f` is **declarative**: you describe the state you want in a
file and the cluster works out the changes. A file can be reviewed, versioned in Git and applied again at any time.

Kubernetes controllers keep the cluster matching the objects stored in the API (walkthrough 3 showed a ReplicaSet
replacing a deleted Pod). **GitOps** adds one more loop on top: an agent keeps the objects in the API matching the files
in a Git repository. This walkthrough plays that agent by hand, with a local repository standing in for GitHub.

```bash
kubectl create namespace walk
git init -q gitops
git -C gitops config user.name student
git -C gitops config user.email student@example.com
cat > gitops/app.yaml <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: web
  namespace: walk
spec:
  replicas: 2
  selector:
    matchLabels: {app: web}
  template:
    metadata:
      labels: {app: web}
    spec:
      containers:
      - name: web
        image: nginx:1.27
EOF
git -C gitops add app.yaml
git -C gitops commit -qm "web: nginx 1.27, 2 replicas"
git -C gitops log --oneline
```

The agent's whole job is one step, repeated: read what Git says and apply it.

```bash
reconcile() { git -C gitops show HEAD:app.yaml | kubectl apply -f -; }
reconcile
kubectl -n walk rollout status deployment/web --timeout=2m
```

## Drift

Someone fixes production by hand, at 2 a.m., without telling anyone:

```bash
kubectl -n walk scale deployment web --replicas=5
kubectl -n walk set image deployment/web web=nginx:1.28
```

The cluster no longer matches Git. That gap is **drift**. `kubectl diff` shows what applying the file would change; it
exits 1 when there are differences and 0 when there are none, so a script can test for drift:

```bash
git -C gitops show HEAD:app.yaml | kubectl diff -f - ; echo "kubectl diff exit code: $?"
```

The API server records which client last set each field, in `managedFields`. Here you can see the hand edits by
`kubectl` (the scale) and `kubectl-set`, next to `kubectl-client-side-apply` (the apply):

```bash
kubectl -n walk get deployment web --show-managed-fields -o json |
  jq -r '.metadata.managedFields[] | [.manager, .operation, (.subresource // "-")] | @tsv'
```

The next reconcile puts the cluster back to what Git says, and the 2 a.m. fix is gone:

```bash
reconcile
kubectl -n walk get deployment web -o jsonpath='{.spec.replicas} {.spec.template.spec.containers[0].image}{"\n"}'
```

That is the point of GitOps: a change that is not in Git does not last. The right way to make the fix is a commit.

## Change and roll back through Git

```bash
perl -pi -e 's/nginx:1.27/nginx:1.28/' gitops/app.yaml    # or edit the file
git -C gitops diff
git -C gitops commit -qam "web: nginx 1.28"
reconcile
kubectl -n walk rollout status deployment/web --timeout=2m
```

The new version is bad? Roll back the way you rolled forward, with a commit that undoes it:

```bash
git -C gitops revert --no-edit HEAD
reconcile
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk get deployment web -o jsonpath='{.spec.template.spec.containers[0].image}{"\n"}'
git -C gitops log --oneline
```

The Git log is now the history of production: who changed what, when, and why, with a review on every change if
pull requests are required.

## Push or pull

A real agent such as **Argo CD** or **Flux** (both graduated CNCF projects) runs inside the cluster and does what
`reconcile` did, every few minutes and on every new commit:

```text
while true; do
  git pull                       # the desired state
  kubectl apply -f manifests/    # make the cluster match, which also undoes drift
  sleep 180
done
```

| | Push (CI/CD pipeline deploys) | Pull (GitOps agent) |
| --- | --- | --- |
| Who runs `apply` | the pipeline, after build and tests | an agent inside the cluster |
| Cluster credentials | stored in the CI system | stay in the cluster |
| Drift | stays until the next deploy | undone on the next sync |
| Rollback | run the pipeline again for the old version | `git revert` |
| Examples | GitHub Actions, Jenkins, Tekton | Argo CD, Flux |

Most teams use both: **CI** (continuous integration) builds, tests and pushes an image on every commit; **CD**
(continuous delivery) then gets it into the cluster, by a pipeline step or by a commit to the repository a GitOps agent
watches. The OpenGitOps principles name four properties: the desired state is **declarative**, **versioned and
immutable**, **pulled automatically**, and **continuously reconciled**.

Raw YAML files are only one way to keep the desired state. **Helm** packages manifests as a chart with values and
tracks each install as a release; **Kustomize** (built into `kubectl apply -k`) patches a shared base for each
environment. Both work with Argo CD and Flux. CKA walkthrough 9 uses them, and the
[Kustomize guide](../../docs/commands/kustomize.md) covers the details.

Check yourself:

1. What is the difference between `kubectl scale --replicas=5` and changing `replicas` in a file and applying it?
2. What is drift, and how does a GitOps agent deal with it?
3. Why is a pull-based agent safer than a pipeline that runs `kubectl apply` from outside the cluster?
4. How do you roll back a bad release in a GitOps setup?

Clean up:

```bash
kubectl delete namespace walk
rm -rf gitops
```
