# 3. Jobs and CronJobs

Exam domain: Application Design and Build (workload resources).

A Job runs Pods until a number of them succeed. A CronJob creates Jobs on a schedule. Start with the simplest Job:

```bash
kubectl create namespace walk
kubectl -n walk create job hello --image=busybox:1.37 -- sh -c 'echo working; sleep 2; echo done'
kubectl -n walk wait --for=condition=Complete job/hello --timeout=1m
kubectl -n walk get job hello                    # COMPLETIONS 1/1
kubectl -n walk logs job/hello
```

The Job keeps its finished Pod so that you can read its logs. `ttlSecondsAfterFinished` deletes the Job and its Pods
some time after it finishes.

**Many Pods.** `completions` is how many successes the Job needs, and `parallelism` how many Pods run at once. In
`Indexed` mode each Pod gets its own number, in `JOB_COMPLETION_INDEX`:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: batch/v1
kind: Job
metadata: { name: batch }
spec:
  completions: 6
  parallelism: 2
  completionMode: Indexed
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: worker
        image: busybox:1.37
        command: [sh, -c, 'echo "processing item $JOB_COMPLETION_INDEX"; sleep 6']
YAML
sleep 3
kubectl -n walk get pods -l job-name=batch      # two at a time
kubectl -n walk wait --for=condition=Complete job/batch --timeout=2m
kubectl -n walk logs -l job-name=batch --prefix | sort -t' ' -k4
```

**Failure.** `backoffLimit` is how many retries a Job gets, with a growing delay between them, and
`activeDeadlineSeconds` caps the whole Job's run time, however many retries are left:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: batch/v1
kind: Job
metadata: { name: flaky }
spec:
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers: [{ name: worker, image: busybox:1.37, command: [sh, -c, 'echo trying; exit 1'] }]
---
apiVersion: batch/v1
kind: Job
metadata: { name: slow }
spec:
  activeDeadlineSeconds: 10
  template:
    spec:
      restartPolicy: Never
      containers: [{ name: worker, image: busybox:1.37, command: [sleep, "60"] }]
YAML
sleep 45
kubectl -n walk get jobs flaky slow
kubectl -n walk get pods -l job-name=flaky        # the first try and two retries
for j in flaky slow; do
  echo "$j: $(kubectl -n walk get job $j -o jsonpath='{.status.conditions[?(@.type=="Failed")].reason}')"
done
```

With `restartPolicy: Never`, every retry is a new Pod, which keeps each failed attempt's logs. With `OnFailure`, the
same Pod restarts its container instead. A Job's Pods cannot use `Always`.

**CronJobs.** The schedule has five fields: minute, hour, day of the month, month, day of the week. `*/15 * * * *` is
every 15 minutes, `0 2 * * 1-5` is 02:00 on weekdays.

```bash
kubectl -n walk create cronjob report --image=busybox:1.37 --schedule='*/15 * * * *' -- sh -c 'date; echo report done'
kubectl -n walk patch cronjob report -p '{"spec":{"concurrencyPolicy":"Forbid","successfulJobsHistoryLimit":2,"failedJobsHistoryLimit":1}}'
kubectl -n walk create job report-now --from=cronjob/report
kubectl -n walk wait --for=condition=Complete job/report-now --timeout=1m
kubectl -n walk logs job/report-now
kubectl -n walk get cronjob report
```

`--from=cronjob/report` runs the CronJob's Job template once, now, which is also how you test a CronJob without
waiting. The settings you will be asked for:

| Field | Meaning |
|---|---|
| `concurrencyPolicy` | `Allow` (default), `Forbid` (skip a run while the last is still going) or `Replace` (stop the last one) |
| `successfulJobsHistoryLimit`, `failedJobsHistoryLimit` | How many finished Jobs to keep (3 and 1 by default) |
| `startingDeadlineSeconds` | How late a missed run may still start |
| `suspend: true` | Pause the schedule without deleting anything |
| `timeZone` | For example `Europe/London`; the controller's time zone otherwise |

Check yourself:

1. A Job must succeed 10 times, with no more than 3 Pods at once. Which two fields?
2. What is the difference between `backoffLimit` and `activeDeadlineSeconds`?
3. How do you run a CronJob once, now, to check that it works?
4. A run should be skipped if the previous one is still running. Which setting?

Then practise: `./lab begin ckad-04` (Jobs and CronJobs) and `ckad-10` (a batch Job with retries and a deadline).

Clean up: `kubectl delete namespace walk`
