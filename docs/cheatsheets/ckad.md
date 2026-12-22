# CKAD cheat sheet

Hands-on. Domains: design and build 20%, deployment 20%, observability 15%, environment, configuration and
security 25%, networking 20%. Practise: `./lab list ckad`, walkthroughs `./lab walk ckad`

## Speed

```bash
alias k=kubectl
export do='--dry-run=client -o yaml'
k config set-context --current --namespace=<ns>        # stop typing -n
k explain pod.spec.containers.securityContext          # field names and types
k replace --force -f pod.yaml                          # recreate after changing an immutable field
```

In `vi`: `:set et sw=2 ts=2` makes Tab insert two spaces, and `:set paste` keeps pasted YAML intact.

## Generate instead of typing

```bash
k run web --image=nginx --port=80 $do > pod.yaml
k run tmp --rm -it --restart=Never --image=busybox -- sh
k create deploy web --image=nginx --replicas=3 $do > deploy.yaml
k create job once --image=busybox $do -- echo hi
k create cronjob tick --image=busybox --schedule='*/5 * * * *' $do -- date
k create job now --from=cronjob/tick
k expose deploy web --port=80 --target-port=8080
k create ingress web --class=traefik --rule='app.example.com/*=web:80'
k create configmap app --from-literal=A=1 --from-file=app.conf
k create secret generic app --from-literal=token=x
k create serviceaccount bot
k create quota q --hard=pods=10,requests.cpu=2
```

`$do` is split into words by Bash. In zsh, write `${=do}`.

## Rollouts

```bash
k set image deploy/web nginx=nginx:1.29
k rollout status deploy/web
k rollout history deploy/web
k rollout undo deploy/web --to-revision=2
k scale deploy/web --replicas=5
```

| Strategy | How |
|---|---|
| Rolling | `strategy.rollingUpdate.maxSurge` / `maxUnavailable` |
| Recreate | `strategy.type: Recreate` |
| Canary | A second Deployment with a label the Service selects; replicas set the share |
| Blue/green | Two Deployments; change the Service's selector to switch |

## Pod template to remember

```yaml
apiVersion: v1
kind: Pod
metadata: { name: app }
spec:
  serviceAccountName: bot
  automountServiceAccountToken: false
  securityContext: { runAsNonRoot: true, runAsUser: 1000, fsGroup: 1000 }
  volumes:
    - { name: conf, configMap: { name: app } }
    - { name: secret, secret: { secretName: app } }
    - { name: tmp, emptyDir: {} }
  initContainers:
    - { name: init, image: busybox, command: [sh, -c, "echo ready"] }
    - name: logger                    # restartPolicy Always makes it a sidecar
      image: busybox
      restartPolicy: Always
      command: [sh, -c, "sleep infinity"]
  containers:
    - name: app
      image: nginx
      env:
        - { name: ONE, valueFrom: { configMapKeyRef: { name: app, key: A } } }
        - { name: TOKEN, valueFrom: { secretKeyRef: { name: app, key: token } } }
      envFrom: [{ configMapRef: { name: app } }]
      volumeMounts: [{ name: conf, mountPath: /etc/app, readOnly: true }]
      resources:
        requests: { cpu: 100m, memory: 64Mi }
        limits: { memory: 128Mi }
      startupProbe: { httpGet: { path: /, port: 80 }, failureThreshold: 30, periodSeconds: 2 }
      readinessProbe: { httpGet: { path: /, port: 80 } }
      livenessProbe: { tcpSocket: { port: 80 }, initialDelaySeconds: 10 }
      securityContext:
        allowPrivilegeEscalation: false
        readOnlyRootFilesystem: true
        capabilities: { drop: [ALL], add: [NET_BIND_SERVICE] }
```

## Jobs

| Field | Effect |
|---|---|
| `completions` / `parallelism` | Successful runs needed / at the same time |
| `backoffLimit` | Retries before it fails |
| `activeDeadlineSeconds` | Time limit |
| `ttlSecondsAfterFinished` | Deletes itself afterwards |
| CronJob `concurrencyPolicy` | `Allow`, `Forbid` or `Replace` |

A Job's Pod needs `restartPolicy: Never` or `OnFailure`.

## Helm and Kustomize

```bash
helm repo add podinfo https://stefanprodan.github.io/podinfo && helm repo update
helm search repo podinfo --versions
helm show values <chart>
helm install web <chart> -n ns --create-namespace --set replicas=2 -f values.yaml
helm upgrade web <chart> --reuse-values --set replicas=3
helm rollback web 1; helm list -A; helm uninstall web -n ns
kubectl kustomize ./overlay        # preview
kubectl apply -k ./overlay
```

## Debugging

```bash
k get pods -o wide; k describe pod x               # read Events at the bottom
k logs x -c app --previous                         # the crashed instance
k logs -l app=web --all-containers --tail=20 -f
k exec -it x -- sh
k debug -it x --image=busybox --target=app         # when the image has no shell
k get events --sort-by=.lastTimestamp
k top pod --containers
```
