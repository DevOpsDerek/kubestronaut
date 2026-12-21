# 2. Watch a Pod's life

Exam domain: Kubernetes Fundamentals (Pods, probes, restarts).

```bash
kubectl create namespace walk
kubectl -n walk run crash --image=busybox:1.37 --restart=Always -- sh -c 'echo starting; sleep 5; exit 1'
kubectl -n walk get pod crash -w        # wait about a minute, then press Ctrl+C
kubectl -n walk describe pod crash | sed -n '/State:/,/Restart Count/p'
kubectl -n walk logs crash --previous
kubectl -n walk get events --sort-by=.lastTimestamp | tail
```

You will see the status cycle through `Running`, `Error` and `CrashLoopBackOff`, while the restart count climbs. The
delay between restarts doubles each time, up to five minutes.

Now a Pod whose image does not exist:

```bash
kubectl -n walk run missing --image=busybox:does-not-exist
kubectl -n walk get pod missing -w      # ErrImagePull, then ImagePullBackOff
kubectl -n walk describe pod missing | tail -n 5
```

Check yourself:

1. What is the difference between the Pod's phase and the reason shown in the `STATUS` column?
2. Which command shows output from the instance that crashed?
3. Why would `restartPolicy: Never` change what you see?

Clean up: `kubectl delete namespace walk`
