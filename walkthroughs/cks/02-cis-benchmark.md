# 2. Read a CIS benchmark report and fix a finding

Exam domain: Cluster Setup (use the CIS benchmark to review the security configuration of Kubernetes components).

**Local cluster only** for the control plane checks: on AKS you cannot reach the control plane nodes (see the end).

The CIS Kubernetes Benchmark is a list of settings, each with a number such as `1.2.15`, an audit command and a
remediation. `kube-bench` runs the audits for you. In the exam it is usually installed on the node already; here it
runs as a Job on the control plane node, reading the host's files through read-only `hostPath` mounts.

```bash
kubectl create namespace walk
cat > kube-bench.yaml <<'YAML'
apiVersion: batch/v1
kind: Job
metadata: { name: kube-bench }
spec:
  backoffLimit: 0
  template:
    spec:
      hostPID: true                       # to see the control plane processes and their flags
      restartPolicy: Never
      nodeSelector: { node-role.kubernetes.io/control-plane: "" }
      tolerations: [{ key: node-role.kubernetes.io/control-plane, operator: Exists, effect: NoSchedule }]
      containers:
      - name: bench
        image: docker.io/aquasec/kube-bench:v0.17.0
        command: [kube-bench, run, --targets, master]
        volumeMounts:
        - { name: etc-kubernetes, mountPath: /etc/kubernetes, readOnly: true }
        - { name: var-lib-etcd, mountPath: /var/lib/etcd, readOnly: true }
        - { name: var-lib-kubelet, mountPath: /var/lib/kubelet, readOnly: true }
        - { name: etc-systemd, mountPath: /etc/systemd, readOnly: true }
        - { name: usr-bin, mountPath: /usr/local/mount-from-host/bin, readOnly: true }
      volumes:
      - { name: etc-kubernetes, hostPath: { path: /etc/kubernetes } }
      - { name: var-lib-etcd, hostPath: { path: /var/lib/etcd } }
      - { name: var-lib-kubelet, hostPath: { path: /var/lib/kubelet } }
      - { name: etc-systemd, hostPath: { path: /etc/systemd } }
      - { name: usr-bin, hostPath: { path: /usr/bin } }
YAML
kubectl -n walk apply -f kube-bench.yaml
kubectl -n walk wait --for=condition=Complete job/kube-bench --timeout=5m
```

## Read the report

The report has three parts: one line per check, then `== Remediations ==` with a fix for each failed or warned
check, then `== Summary ==`.

```bash
kubectl -n walk logs job/kube-bench > report.txt
sed -n '/^== Summary master/,/INFO/p' report.txt
grep '^\[FAIL\]' report.txt
```

Every check has a number. To read one remediation, search for its number at the start of a line in the remediation
section:

```bash
sed -n '/^== Remediations/,$p' report.txt | grep -A3 '^1.4.1 '
```

## Fix one finding

`1.4.1` wants the scheduler to run with `--profiling=false`, so that it does not serve Go profiling data on its port.
The scheduler is a static Pod, so the fix is an edit of its manifest on the control plane node. Take the backup
**outside** `/etc/kubernetes/manifests`: the kubelet runs every file in that directory, backups included.

```bash
# on the node: ./lab node kubestronaut-control-plane
cp /etc/kubernetes/manifests/kube-scheduler.yaml /root/kube-scheduler.yaml.before-walk
grep -n -A2 '    - kube-scheduler$' /etc/kubernetes/manifests/kube-scheduler.yaml
sed -i 's|^    - kube-scheduler$|&\n    - --profiling=false|' /etc/kubernetes/manifests/kube-scheduler.yaml
grep -n -A3 '    - kube-scheduler$' /etc/kubernetes/manifests/kube-scheduler.yaml
```

In the exam you would make the same edit with `vi`. The kubelet notices the change and restarts the scheduler. Wait
until the new Pod runs with the flag:

```bash
until kubectl -n kube-system get pod -l component=kube-scheduler \
    -o jsonpath='{.items[0].spec.containers[0].command}' 2>/dev/null | grep -q profiling=false; do sleep 2; done
kubectl -n kube-system wait --for=condition=Ready pod -l component=kube-scheduler --timeout=2m
```

If the Pod does not come back, the YAML is broken: read the kubelet's log on the node
(`journalctl -u kubelet | tail`) or the container's log (`crictl ps -a --name kube-scheduler`, then `crictl logs`).

Run only the checks you changed, to prove the fix. `--check` takes a list of check numbers:

```bash
sed -e 's/{ name: kube-bench }/{ name: kube-bench-again }/' \
    -e 's/--targets, master\]/--targets, master, --check, "1.3.2,1.4.1"]/' kube-bench.yaml | kubectl -n walk apply -f -
kubectl -n walk wait --for=condition=Complete job/kube-bench-again --timeout=5m
kubectl -n walk logs job/kube-bench-again | grep -E '^\[(PASS|FAIL)\]'
```

`1.4.1` now passes and `1.3.2` (the same flag on the controller manager) still fails. `1.2.15` is the same flag on
the API server.

## Not every FAIL is a mistake

A benchmark is a starting point. Read the remediation, then decide:

| Check | Why it fails here | Usual decision |
| --- | --- | --- |
| `1.2.15`, `1.3.2`, `1.4.1` profiling | kubeadm leaves profiling on | turn it off (`--profiling=false`) |
| `1.2.16` to `1.2.19` audit log | kubeadm sets no audit policy | turn audit logging on: walkthrough 9 and lab `cks-03` |
| `1.1.12` etcd directory owner | kubeadm runs etcd as root; there is no `etcd` user | accepted on kubeadm clusters |
| `1.2.5` kubelet certificate authority | kubelet serving certificates are self-signed | needs signed kubelet serving certificates first |

In the exam, the task tells you which checks to fix. Fix exactly those, and check that the component came back.

## On AKS

Microsoft runs the control plane, so only the node checks apply, with the AKS benchmark:

```text
kube-bench run --targets node --benchmark aks-1.8     # on a node: kubectl debug node/<name> -it --image=...
```

Check yourself:

1. Why must the backup of a static Pod manifest not stay in `/etc/kubernetes/manifests`?
2. How do you re-run only checks `1.2.15` and `1.2.16`?
3. The scheduler did not come back after your edit. Where do you look first?
4. Which part of a CIS benchmark can you not check on AKS, and why?

Then practise: `./lab begin cks-20` (fix eight control plane failures with kube-bench on the node), `./lab begin cks-11`
(kubelet hardening) and `./lab begin cks-03` (audit logging), all local only.

Clean up: put the original scheduler manifest back, so you can repeat this walkthrough (on a real cluster you would
keep the fix).

```bash
# on the node: ./lab node kubestronaut-control-plane
mv /root/kube-scheduler.yaml.before-walk /etc/kubernetes/manifests/kube-scheduler.yaml
```

```bash
until ! kubectl -n kube-system get pod -l component=kube-scheduler \
    -o jsonpath='{.items[0].spec.containers[0].command}' 2>/dev/null | grep -q profiling=false; do sleep 2; done
kubectl -n kube-system wait --for=condition=Ready pod -l component=kube-scheduler --timeout=2m
kubectl delete namespace walk
```
