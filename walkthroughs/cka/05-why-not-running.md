# 5. Why is my Pod not running?

Exam domain: Troubleshooting (applications and containers).

Once a Pod is scheduled, the kubelet has to pull the image, build the container's configuration and start the
process, which then has to stay up. Each step fails with its own reason. Make one Pod for each:

```bash
kubectl create namespace walk
kubectl -n walk run bad-image --image=busybox:1.37-typo -- sleep 3600
kubectl -n walk run no-config --image=busybox:1.37 \
  --overrides='{"spec":{"containers":[{"name":"no-config","image":"busybox:1.37","command":["sleep","3600"],"env":[{"name":"MODE","valueFrom":{"configMapKeyRef":{"name":"app-config","key":"mode"}}}]}]}}'
kubectl -n walk run bad-command --image=busybox:1.37 --command -- /bin/start-server
kubectl -n walk run crashes --image=busybox:1.37 -- sh -c 'echo cannot reach the database; exit 3'
kubectl -n walk run oom --image=busybox:1.37 \
  --overrides='{"spec":{"containers":[{"name":"oom","image":"busybox:1.37","command":["sh","-c","head -c 200m /dev/zero | tail"],"resources":{"limits":{"memory":"32Mi"}}}]}}'
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: crashed-once }
spec:
  containers:
  - name: app
    image: busybox:1.37
    command: [sh, -c, 'if [ -e /state/x ]; then echo "second start: running"; sleep 3600; else touch /state/x; echo "first start: cannot reach the database"; exit 3; fi']
    volumeMounts: [{ name: state, mountPath: /state }]
  volumes: [{ name: state, emptyDir: {} }]
YAML
sleep 30
kubectl -n walk get pods
```

The `STATUS` column shows the reason for the container that is failing, not the Pod's phase:

| Status | Stage that failed | Where the detail is |
|---|---|---|
| `ErrImagePull`, then `ImagePullBackOff` | Pulling the image: wrong name or tag, private registry, no network | Events in `kubectl describe pod` |
| `CreateContainerConfigError` | Building the container: a missing ConfigMap, Secret or key | Events, and the waiting message |
| `RunContainerError` (`StartError`, exit 128) | Starting the process: the command does not exist | `describe`, "Last State" |
| `Error` or `CrashLoopBackOff` | The process started and exited | `kubectl logs` and the exit code |
| `OOMKilled` (exit 137) | The process used more memory than its limit | "Last State", and the memory limit |

`CrashLoopBackOff` is the kubelet waiting before it restarts the container again. The wait doubles after each
failure, from 10 seconds up to five minutes, which is why a broken Pod can look idle for a while after a fix.

Read the detail for each:

```bash
kubectl -n walk describe pod bad-image | tail -n 5
kubectl -n walk get pod no-config -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'
kubectl -n walk describe pod bad-command | grep -A4 'Last State'
kubectl -n walk logs crashes
kubectl -n walk get pod crashes oom \
  -o custom-columns=POD:.metadata.name,REASON:.status.containerStatuses[0].lastState.terminated.reason,EXIT:.status.containerStatuses[0].lastState.terminated.exitCode
```

`crashes` is not running, so `kubectl logs` shows the run that just failed. `crashed-once` failed once and is now
running again, so `kubectl logs` shows the new run and you need `--previous` for the one that crashed:

```bash
kubectl -n walk get pod crashed-once                 # RESTARTS 1, Running
kubectl -n walk logs crashed-once
kubectl -n walk logs crashed-once --previous
```

Exit codes worth knowing: 1 or another small number is the application's own error, 126 and 127 mean a command that
cannot be run or is not found, 137 is SIGKILL (often the OOM killer), and 143 is SIGTERM, the normal way a container
is asked to stop.

The events across the whole namespace, oldest first, give the same story in one place:

```bash
kubectl -n walk get events --sort-by=.lastTimestamp | tail -n 15
```

Fix two of them. The missing ConfigMap only has to exist, and the kubelet retries by itself. A Pod's command cannot
be changed, so the bad command means a new Pod:

```bash
kubectl -n walk create configmap app-config --from-literal=mode=fast
kubectl -n walk run fixed-command --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/no-config pod/fixed-command --timeout=2m
kubectl -n walk get pods no-config fixed-command
```

In the exam the broken thing is usually a Deployment, not a bare Pod. Then you fix the Deployment with
`kubectl edit deployment` or `kubectl set image`, and it replaces the Pods for you.

Check yourself:

1. A container's last state is `Terminated`, reason `Error`, exit code 1. Which command shows you why?
2. What is the difference between `CreateContainerConfigError` and `CrashLoopBackOff`?
3. A Pod is `OOMKilled`. What two things could you change?
4. When do you need `kubectl logs --previous`, and when is plain `kubectl logs` enough?

Then practise: `./lab begin cka-03` (a broken application) and `cka-18` (find why Pods will not start).

Clean up: `kubectl delete namespace walk`
