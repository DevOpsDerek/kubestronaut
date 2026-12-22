# shellcheck shell=bash
# kubectl create job has no flags for counts and limits: start from --dry-run=client -o yaml, then add them.
kubectl apply -f - <<'YAML'
apiVersion: batch/v1
kind: Job
metadata: { name: report, namespace: ckad-10 }
spec:
  completions: 6
  parallelism: 3
  backoffLimit: 2
  activeDeadlineSeconds: 120
  ttlSecondsAfterFinished: 300
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: report
          image: busybox:1.37
          command: [sh, -c, 'echo report done; sleep 2']
YAML
kubectl -n ckad-10 wait --for=condition=Complete job/report --timeout=120s
