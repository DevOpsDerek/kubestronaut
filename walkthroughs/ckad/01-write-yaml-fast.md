# 1. Write YAML fast: generators, dry runs and explain

Exam domain: all of them. The CKAD gives you about two hours for 15 to 20 tasks, so speed decides it.

Never type a manifest from scratch. `kubectl create` and `kubectl run` know the shape of most kinds, and
`--dry-run=client -o yaml` prints the object instead of creating it. Save it to a file, add what the task needs, then
apply it:

```bash
kubectl create namespace walk
cd "$(mktemp -d)"
kubectl -n walk create deployment api --image=nginx:1.27 --replicas=2 --port=80 --dry-run=client -o yaml > api.yaml
cat api.yaml
kubectl apply -f api.yaml
```

In the exam's bash, set `export do="--dry-run=client -o yaml"` once, and then type `kubectl create deployment api
--image=nginx $do`. (The shortcut does not work in zsh, which does not split variables into words.)

Generators exist for nearly everything a task asks for. Try a few:

```bash
kubectl -n walk run web --image=nginx:1.27 --port=80 --labels=app=web,tier=front --env=MODE=prod --dry-run=client -o yaml
kubectl -n walk create cronjob nightly --image=busybox:1.37 --schedule='0 2 * * *' --dry-run=client -o yaml -- sh -c 'echo backup'
kubectl -n walk create ingress api --rule='api.example.com/*=api:80' --dry-run=client -o yaml
```

| To make | Generator |
|---|---|
| Pod | `kubectl run NAME --image=IMG [--port] [--labels] [--env] [--restart=Never] [--command] -- ARGS` |
| Deployment | `kubectl create deployment NAME --image=IMG --replicas=N --port=P` |
| Job, CronJob | `kubectl create job NAME --image=IMG -- CMD`, `kubectl create cronjob NAME --image=IMG --schedule='*/5 * * * *' -- CMD` |
| ConfigMap, Secret | `kubectl create configmap NAME --from-literal=K=V --from-file=F`, `kubectl create secret generic NAME --from-literal=K=V` |
| Service | `kubectl expose deployment NAME --port=80 --target-port=8080`, or `kubectl create service clusterip NAME --tcp=80:8080` |
| Ingress | `kubectl create ingress NAME --class=C --rule='host/path*=svc:port'` |
| ServiceAccount, Role, RoleBinding | `kubectl create sa NAME`, `kubectl create role NAME --verb=get,list --resource=pods`, `kubectl create rolebinding NAME --role=R --serviceaccount=NS:SA` |
| ResourceQuota | `kubectl create quota NAME --hard=pods=5,requests.cpu=1` |
| PodDisruptionBudget | `kubectl create pdb NAME --selector=app=x --min-available=1` |

Then change things in place instead of editing YAML. Each of these is one command:

```bash
kubectl -n walk expose deployment api --port=80
kubectl -n walk set resources deployment api --requests=cpu=50m,memory=32Mi --limits=memory=64Mi
kubectl -n walk set env deployment/api MODE=prod
kubectl -n walk scale deployment api --replicas=3
kubectl -n walk label deployment api team=shop
kubectl -n walk rollout status deployment/api --timeout=2m
kubectl -n walk get deployment api -o jsonpath='{.spec.template.spec.containers[0].resources}{"\n"}{.spec.template.spec.containers[0].env}{"\n"}'
```

When a generator has no flag for what you need, such as a probe or a volume, `kubectl explain` gives you the exact
field names and nesting without leaving the terminal:

```bash
kubectl explain pod.spec.containers.livenessProbe.httpGet
kubectl explain deployment.spec.strategy.rollingUpdate
kubectl explain pod.spec.volumes --recursive | grep -E '^  [a-z]' | awk '{print $1}' | paste -sd' ' -   # every volume type
```

`explain` also tells you the current `apiVersion` of a kind, which is how you repair an outdated manifest:

```bash
kubectl explain cronjob | head -n 3                  # GROUP batch, VERSION v1, so apiVersion: batch/v1
kubectl api-resources | grep -E '^(cronjobs|ingresses|deployments) '
```

Most of a Pod's spec cannot be changed once it exists. `kubectl edit` then saves your change to a file in `/tmp` and
refuses. Replace the Pod instead:

```bash
kubectl -n walk run fixed --image=nginx:1.27
kubectl -n walk get pod fixed -o yaml | sed 's/image: nginx:1.27/image: nginx:1.27-missing/' | kubectl replace --force -f -
kubectl -n walk get pod fixed -o jsonpath='{.spec.containers[0].image}{"\n"}'
```

Check yourself:

1. Which flags print an object instead of creating it?
2. A task asks for a Pod with a readiness probe. What is the fastest way to write it?
3. How do you find the current `apiVersion` of NetworkPolicy without the docs?
4. `kubectl edit` refuses your change to a Pod. What now?

Then practise: `./lab begin ckad-09` (repair an outdated manifest), then time yourself on `./lab mock ckad`.

Clean up: `kubectl delete namespace walk`
