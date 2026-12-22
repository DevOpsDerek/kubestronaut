# 2. Watch a Pod's life

Exam domain: Kubernetes Fundamentals (Pods, probes, restarts).

```bash
kubectl create namespace walk
kubectl -n walk run crash --image=busybox:1.37 --restart=Always -- sh -c 'echo starting; sleep 5; exit 1'
kubectl -n walk get pod crash -w        # wait about a minute, then press Ctrl+C
kubectl -n walk describe pod crash | sed -n '/State:/,/Restart Count/p'
kubectl -n walk logs crash               # the latest run, whether it is running or has just failed
kubectl -n walk get events --sort-by=.lastTimestamp | tail
```

You will see the status move between `Running` and `Error`, with `CrashLoopBackOff` now and then, while the restart
count climbs. `CrashLoopBackOff` is the kubelet waiting before the next restart, and the wait doubles each time
(10 seconds, 20, 40 and so on, up to five minutes). Once the container is running again, `kubectl logs` shows the new
run, and `kubectl logs --previous` shows the one that crashed.

Now a Pod whose image does not exist:

```bash
kubectl -n walk run missing --image=busybox:does-not-exist
kubectl -n walk get pod missing -w      # ErrImagePull, then ImagePullBackOff
kubectl -n walk describe pod missing | tail -n 5
```

Check yourself:

1. What is the difference between the Pod's phase and the reason shown in the `STATUS` column?
2. The container has been restarted and is running again. Which command shows the output of the run that crashed?
3. Why would `restartPolicy: Never` change what you see?

Clean up: `kubectl delete namespace walk`
