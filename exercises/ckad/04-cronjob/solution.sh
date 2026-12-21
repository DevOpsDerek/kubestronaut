# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: batch/v1
kind: CronJob
metadata: { name: report, namespace: ckad-04 }
spec:
  schedule: "*/15 * * * *"
  concurrencyPolicy: Forbid
  jobTemplate:
    spec:
      backoffLimit: 2
      template:
        spec:
          restartPolicy: Never
          containers: [{ name: report, image: "busybox:1.37", command: [echo, done] }]
YAML
kubectl -n ckad-04 create job report-now --from=cronjob/report
kubectl -n ckad-04 wait --for=condition=Complete job/report-now --timeout=120s
