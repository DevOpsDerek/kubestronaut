# 9. Turn on audit logging and read it

Exam domain: Monitoring, Logging and Runtime Security (audit logs to monitor access).

**Local cluster only.** This restarts the API server twice; kubectl stops answering for up to a minute each time.

The API server can record every request it handles: who, what, when, from where, and whether it was allowed. Nothing
is recorded until you give it a **policy** and a **log path**.

```bash
kubectl create namespace walk
```

## The policy

Each request is compared with the rules **in order, and the first matching rule wins**. Put the specific rules first
and the catch-all last.

| Level | What is recorded |
| --- | --- |
| `None` | nothing |
| `Metadata` | user, verb, resource, namespace, name, time, source IP, response code |
| `Request` | metadata and the request body |
| `RequestResponse` | metadata, request body and response body |

```bash
# on the node: ./lab node kubestronaut-control-plane
mkdir -p /etc/kubernetes/audit /var/log/kubernetes/audit
cat > /etc/kubernetes/audit/policy.yaml <<'YAML'
apiVersion: audit.k8s.io/v1
kind: Policy
omitStages: [RequestReceived]          # one event per request, not two
rules:
# 1. Noise: health checks and leader-election leases
- level: None
  nonResourceURLs: ["/healthz*", "/livez*", "/readyz*"]
- level: None
  resources: [{ group: coordination.k8s.io, resources: [leases] }]
# 2. Secrets: who and when, never the contents
- level: Metadata
  resources: [{ group: "", resources: [secrets] }]
# 3. Pod changes in namespace walk: everything
- level: RequestResponse
  namespaces: [walk]
  verbs: [create, patch, update, delete]
  resources: [{ group: "", resources: [pods] }]
# 4. Everything else
- level: Metadata
YAML
cp /etc/kubernetes/manifests/kube-apiserver.yaml /root/kube-apiserver.yaml.before-walk
```

Rule 2 comes before any rule that could log request bodies: a Secret logged at `Request` level puts its value in the log
file. The backup goes **outside** the manifests directory.

## Point the API server at it

The API server runs in a container, so it needs three changes in `/etc/kubernetes/manifests/kube-apiserver.yaml`: the
flags, and a volume and mount for the policy and for the log directory. In the exam you add these lines with `vi`:

```text
    - --audit-policy-file=/etc/kubernetes/audit/policy.yaml     # under "command:"
    - --audit-log-path=/var/log/kubernetes/audit/audit.log
    - --audit-log-maxage=7                                       # days to keep old files
    - --audit-log-maxbackup=2                                    # old files to keep
    - --audit-log-maxsize=50                                     # MB before a new file starts

    volumeMounts:
    - { name: audit-policy, mountPath: /etc/kubernetes/audit, readOnly: true }
    - { name: audit-log, mountPath: /var/log/kubernetes/audit }

  volumes:
  - { name: audit-policy, hostPath: { path: /etc/kubernetes/audit, type: DirectoryOrCreate } }
  - { name: audit-log, hostPath: { path: /var/log/kubernetes/audit, type: DirectoryOrCreate } }
```

Here `sed` makes the same edit, so the walkthrough can be repeated exactly:

```bash
# on the node: ./lab node kubestronaut-control-plane
f=/etc/kubernetes/manifests/kube-apiserver.yaml
sed -e 's|^    - kube-apiserver$|&\n    - --audit-policy-file=/etc/kubernetes/audit/policy.yaml\n    - --audit-log-path=/var/log/kubernetes/audit/audit.log\n    - --audit-log-maxage=7\n    - --audit-log-maxbackup=2\n    - --audit-log-maxsize=50|' \
    -e 's|^    volumeMounts:$|&\n    - { name: audit-policy, mountPath: /etc/kubernetes/audit, readOnly: true }\n    - { name: audit-log, mountPath: /var/log/kubernetes/audit }|' \
    -e 's|^  volumes:$|&\n  - { name: audit-policy, hostPath: { path: /etc/kubernetes/audit, type: DirectoryOrCreate } }\n  - { name: audit-log, hostPath: { path: /var/log/kubernetes/audit, type: DirectoryOrCreate } }|' \
    /root/kube-apiserver.yaml.before-walk > /tmp/kube-apiserver.yaml
grep -n audit /tmp/kube-apiserver.yaml
cp /tmp/kube-apiserver.yaml "$f"
```

Writing the new file elsewhere and copying it in place means the kubelet never sees a half-written manifest. Now wait
for the new API server:

```bash
until kubectl -n kube-system get pod -l component=kube-apiserver --request-timeout=3s \
    -o jsonpath='{.items[0].spec.containers[0].command}' 2>/dev/null | grep -q audit-policy-file; do sleep 3; done
until kubectl get --raw /readyz --request-timeout=3s >/dev/null 2>&1; do sleep 3; done
kubectl get --raw /readyz; echo
```

If it never comes back: on the node, `crictl ps -a --name kube-apiserver` and `crictl logs <id>` show why (a YAML
error, a wrong path, a missing mount), and `journalctl -u kubelet | tail` shows manifest errors. Fix the file, or copy
the backup back.

## Make something worth recording

```bash
kubectl -n walk create secret generic db --from-literal=password=hunter2
kubectl -n walk get secret db -o name
kubectl -n walk run web --image=nginx:1.27
kubectl -n walk delete pod web --wait=false
kubectl -n walk get secrets --as=mallory || true
sleep 5
```

## Read it

One JSON object per line, so `jq` with `select` is the tool:

```bash
# on the node: ./lab node kubestronaut-control-plane
cd /var/log/kubernetes/audit
ls -l
echo "--- who touched Secrets in walk"
jq -c 'select(.objectRef.resource == "secrets" and .objectRef.namespace == "walk")
  | {verb, user: .user.username, name: .objectRef.name, code: .responseStatus.code, level}' audit.log
echo "--- is the password in the log? (count of matching lines)"
grep -c hunter2 audit.log
echo "--- Pod creation in walk carries the whole request"
jq -r 'select(.objectRef.resource == "pods" and .objectRef.namespace == "walk" and .verb == "create")
  | "\(.user.username) created \(.objectRef.name) with image \(.requestObject.spec.containers[0].image)"' audit.log
echo "--- who deleted Pods in walk, from where, when"
jq -r 'select(.verb == "delete" and .objectRef.resource == "pods" and .objectRef.namespace == "walk")
  | [.requestReceivedTimestamp, .user.username, .sourceIPs[0], .objectRef.name] | @tsv' audit.log
echo "--- refused requests"
jq -c 'select(.annotations."authorization.k8s.io/decision" == "forbid" and .objectRef.namespace == "walk")
  | {user: .user.username, as: .impersonatedUser.username, verb, resource: .objectRef.resource}' audit.log
```

The refused `list` was made with `--as=mallory`: the log keeps both the real user (`user`) and the identity they
borrowed (`impersonatedUser`), so impersonation cannot hide who did it. Once the Pod has stopped, a second `delete`
appears, by `system:node:<node>`: the kubelet removing the Pod object.

| Question | `jq` filter |
| --- | --- |
| everything one user did | `select(.user.username == "jane")` |
| everything done to one object | `select(.objectRef.name == "db" and .objectRef.resource == "secrets")` |
| requests that failed | `select(.responseStatus.code >= 400)` |
| one line per event | `[.requestReceivedTimestamp, .verb, .objectRef.resource, .user.username] \| @tsv` |

On AKS the control plane writes audit logs for you: turn on the `kube-audit` (or `kube-audit-admin`) category in the
cluster's diagnostic settings and query them in Log Analytics.

Check yourself:

1. Your policy starts with `- level: Metadata` and has a `RequestResponse` rule for Pods below it. What gets logged for
   Pods, and why?
2. Why must a rule for Secrets never use `Request` or `RequestResponse`?
3. Which three things in the API server manifest does audit logging need?
4. Write a `jq` filter for every `delete` that got a `403`.

Then practise: `./lab begin cks-03` (audit logging, local only) and `./lab begin cks-16` (investigate an audit log).

Clean up: put the original API server manifest back, wait for it, and remove the audit files.

```bash
# on the node: ./lab node kubestronaut-control-plane
cp /root/kube-apiserver.yaml.before-walk /etc/kubernetes/manifests/kube-apiserver.yaml
rm /root/kube-apiserver.yaml.before-walk /tmp/kube-apiserver.yaml
```

```bash
until ! kubectl -n kube-system get pod -l component=kube-apiserver --request-timeout=3s \
    -o jsonpath='{.items[0].spec.containers[0].command}' 2>/dev/null | grep -q audit-policy-file; do sleep 3; done
until kubectl get --raw /readyz --request-timeout=3s >/dev/null 2>&1; do sleep 3; done
kubectl delete namespace walk
```

```bash
# on the node: ./lab node kubestronaut-control-plane
rm -rf /etc/kubernetes/audit /var/log/kubernetes/audit
```
