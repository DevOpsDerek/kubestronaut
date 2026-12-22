# 7. ConfigMaps, Secrets and the downward API

Exam domain: Application Environment, Configuration and Security (ConfigMaps, Secrets).

An app gets its configuration in two ways: as environment variables, fixed when the container starts, or as files in
a volume, which the kubelet keeps up to date. The downward API adds facts about the Pod itself. Build one Pod that
uses all of them:

```bash
kubectl create namespace walk
kubectl -n walk create configmap app --from-literal=LEVEL=info --from-literal=COLOR=blue
kubectl -n walk create secret generic app --from-literal=token=s3cret
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: app, labels: { team: blue } }
spec:
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
    resources: { limits: { memory: 64Mi } }
    env:
    - name: LEVEL                       # one key, under a name you choose
      valueFrom: { configMapKeyRef: { name: app, key: LEVEL } }
    - name: POD_NAME                    # downward API: facts about this Pod
      valueFrom: { fieldRef: { fieldPath: metadata.name } }
    - name: POD_IP
      valueFrom: { fieldRef: { fieldPath: status.podIP } }
    - name: MEMORY_LIMIT_MB
      valueFrom: { resourceFieldRef: { resource: limits.memory, divisor: 1Mi } }
    envFrom:                            # every key at once, with a prefix
    - prefix: CFG_
      configMapRef: { name: app }
    volumeMounts:
    - { name: config, mountPath: /etc/config }
    - { name: secret, mountPath: /etc/secret, readOnly: true }
    - { name: podinfo, mountPath: /etc/podinfo }
  volumes:
  - name: config
    configMap: { name: app }
  - name: secret
    secret: { secretName: app, defaultMode: 0400 }
  - name: podinfo
    downwardAPI:
      items: [{ path: labels, fieldRef: { fieldPath: metadata.labels } }]
YAML
kubectl -n walk wait --for=condition=Ready pod/app --timeout=2m
kubectl -n walk exec app -- sh -c 'env | grep -E "^(LEVEL|POD_|MEMORY_|CFG_)" | sort'
kubectl -n walk exec app -- ls /etc/config /etc/secret
kubectl -n walk exec app -- cat /etc/secret/token; echo
kubectl -n walk exec app -- cat /etc/podinfo/labels; echo
```

Each key of a ConfigMap or Secret becomes one file, and the Secret's value arrives decoded. Now change the
ConfigMap. Regenerating it with `--dry-run` and replacing it is the quickest way to change several keys:

```bash
kubectl -n walk create configmap app --from-literal=LEVEL=debug --from-literal=COLOR=blue --dry-run=client -o yaml |
  kubectl replace -f -
kubectl -n walk exec app -- printenv LEVEL                 # still info: environment variables never change
for i in $(seq 1 24); do
  kubectl -n walk exec app -- cat /etc/config/LEVEL | grep -q debug && break; sleep 5
done
kubectl -n walk exec app -- cat /etc/config/LEVEL; echo    # debug, within about a minute
```

The file changed and the variable did not. An app that reads its configuration once at start needs a restart to see
a change: `kubectl rollout restart deployment/<name>`. Two exceptions to the live update: a volume mounted with
`subPath` never updates, and a ConfigMap marked `immutable: true` cannot be changed at all (delete and recreate it).

The downward API volume follows the Pod too:

```bash
kubectl -n walk label pod app team=green --overwrite
for i in $(seq 1 24); do
  kubectl -n walk exec app -- cat /etc/podinfo/labels | grep -q green && break; sleep 5
done
kubectl -n walk exec app -- cat /etc/podinfo/labels; echo
```

A missing ConfigMap or key stops the container from starting (`CreateContainerConfigError`), unless the reference
says `optional: true`.

| You need | Use |
|---|---|
| One key as a variable, under your own name | `env[].valueFrom.configMapKeyRef` or `secretKeyRef` |
| Every key as variables | `envFrom` with `configMapRef` or `secretRef`, optionally with a `prefix` |
| Keys as files that follow changes | A `configMap` or `secret` volume (optionally `items` to choose keys and file names) |
| The Pod's name, namespace, IP, labels or limits | The downward API: `fieldRef`, `resourceFieldRef`, or a `downwardAPI` volume |

Check yourself:

1. You changed a ConfigMap, and the app still uses the old value. Why, and what do you do?
2. How do you put every key of a Secret into the environment, each name starting with `DB_`?
3. Which field gives a container its own Pod's IP address?
4. What happens to a Pod that refers to a ConfigMap that does not exist?

Then practise: `./lab begin ckad-05` (configuration and SecurityContext).

Clean up: `kubectl delete namespace walk`
