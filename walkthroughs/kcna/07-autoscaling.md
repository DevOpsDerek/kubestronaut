# 7. Autoscaling and metrics

Exam domain: Cloud Native Architecture (autoscaling), Observability.

Needs metrics-server. The local cluster has it; on AKS it is part of the managed add-ons.

```bash
kubectl top nodes
kubectl create namespace walk
kubectl -n walk create deployment busy --image=registry.k8s.io/hpa-example
kubectl -n walk set resources deployment busy --requests=cpu=100m
kubectl -n walk expose deployment busy --port=80
kubectl -n walk autoscale deployment busy --cpu-percent=50 --min=1 --max=5
kubectl -n walk get hpa
```

Create load in a second terminal:

```bash
kubectl -n walk run load --image=busybox:1.37 -- sh -c 'while true; do wget -qO- http://busy >/dev/null; done'
```

Then watch for a few minutes:

```bash
kubectl -n walk get hpa busy -w
kubectl -n walk top pods
```

Stop the load with `kubectl -n walk delete pod load` and see the replicas fall again after the scale-down delay (about
five minutes).

Check yourself:

1. Why did the Deployment need a CPU request for the HPA to work?
2. What would add nodes if the new replicas did not fit? (The cluster autoscaler.)
3. Which tool would scale on queue length, down to zero? (KEDA.)

Clean up: `kubectl delete namespace walk`
