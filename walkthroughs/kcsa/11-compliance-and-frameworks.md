# 11. Compliance: benchmarks, frameworks and threat models

Exam domain: Compliance and Security Frameworks, Kubernetes Threat Model (STRIDE).

Compliance means showing, with evidence, that a system follows an agreed set of rules. The rules come at three
levels:

- **Benchmarks** list exact settings that a tool can test, such as "the kubelet config file has mode 600".
- **Guides and frameworks** describe risks and good practice, and leave the exact settings to you.
- **Regulations and standards** (PCI DSS, SOC 2, ISO/IEC 27001) say what an auditor must see: controls that exist,
  work, and leave evidence. They do not name Kubernetes settings; benchmarks and guides are how you meet them.

This walkthrough runs a benchmark on a worker node, judges its findings, and then places the frameworks the exam names.
It changes nothing on the node.

## Run the CIS benchmark on a worker

`kube-bench` runs the checks of the CIS Kubernetes Benchmark. Here it runs as a Job on `kubestronaut-worker`, reading
the node's files through read-only mounts. The `node` target holds the worker checks, numbered 4.x:

```bash
kubectl create namespace walk
kubectl -n walk apply -f - <<'YAML'
apiVersion: batch/v1
kind: Job
metadata: { name: kube-bench }
spec:
  backoffLimit: 0
  template:
    spec:
      hostPID: true                       # to see the kubelet process and its flags
      restartPolicy: Never
      nodeSelector: { kubernetes.io/hostname: kubestronaut-worker }
      containers:
      - name: bench
        image: docker.io/aquasec/kube-bench:v0.17.0
        command: [kube-bench, run, --targets, node]
        volumeMounts:
        - { name: etc-kubernetes, mountPath: /etc/kubernetes, readOnly: true }
        - { name: var-lib-kubelet, mountPath: /var/lib/kubelet, readOnly: true }
        - { name: etc-systemd, mountPath: /etc/systemd, readOnly: true }
        - { name: usr-bin, mountPath: /usr/local/mount-from-host/bin, readOnly: true }
      volumes:
      - { name: etc-kubernetes, hostPath: { path: /etc/kubernetes } }
      - { name: var-lib-kubelet, hostPath: { path: /var/lib/kubelet } }
      - { name: etc-systemd, hostPath: { path: /etc/systemd } }
      - { name: usr-bin, hostPath: { path: /usr/bin } }
YAML
kubectl -n walk wait --for=condition=Complete job/kube-bench --timeout=5m
kubectl -n walk logs job/kube-bench > report.txt
sed -n '/^== Summary node/,$p' report.txt
grep -E '^\[(FAIL|WARN)\]' report.txt
```

`(Automated)` checks have a test that gives PASS or FAIL. `(Manual)` checks become WARN: a person has to decide.

## Judge each finding

A report is not a to-do list. Each finding needs a verdict: fix it, or record why it does not apply.

The two file permission failures are real. Look at the files:

```bash
# on the node: ./lab node kubestronaut-worker
stat -c '%a %U:%G %n' /etc/systemd/system/kubelet.service.d/10-kubeadm.conf /var/lib/kubelet/config.yaml
```

Both are 644, readable by every user on the node, and the remediation is `chmod 600`. CKS walkthrough 2 fixes a finding
like this and runs the check again.

`4.3.1` wants kube-proxy's metrics bound to localhost. But is there a kube-proxy?

```bash
kubectl -n kube-system get daemonset kube-proxy
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg status | grep KubeProxyReplacement
```

There is not: Cilium does its job. The check fails because it found nothing to test, so the right action is a
recorded exception, not a change.

| Finding | Verdict | Action |
| --- | --- | --- |
| 4.1.1 kubelet service file 644 | real | `chmod 600` on every node, then check again |
| 4.1.9 kubelet config file 644 | real | `chmod 600 /var/lib/kubelet/config.yaml` |
| 4.3.1 kube-proxy metrics address | does not apply | record an exception: kube-proxy replaced by Cilium |
| 4.2.13 no Pod PID limit (WARN) | decide | set `podPidsLimit` to stop fork bombs, after testing your workloads |
| 4.2.14 seccomp default off (WARN) | decide | `seccompDefault: true` gives RuntimeDefault to every container that does not choose a profile |

For evidence, `kube-bench run --json` writes the same results in a form you can store and compare over time. On AKS,
use `--benchmark aks-1.8`: Azure runs the control plane, so the AKS benchmark checks only the nodes and policies you
control.

## Frameworks to know by name

| Framework | From | What it gives you |
| --- | --- | --- |
| CIS Kubernetes Benchmark | Center for Internet Security | numbered settings with an audit and a fix for each; kube-bench automates it; separate versions for AKS, EKS and GKE |
| Kubernetes Hardening Guide | NSA and CISA | guidance: scan images, run as non-root, isolate with NetworkPolicy, strong authentication, audit logging, keep up to date |
| SP 800-190 Application Container Security Guide | NIST | risks and countermeasures for images, registries, orchestrators, containers and host OSes |
| Cybersecurity Framework (CSF) | NIST | outcomes grouped as Govern, Identify, Protect, Detect, Respond, Recover |
| ATT&CK for Containers, Threat Matrix for Kubernetes | MITRE, Microsoft | the tactics and techniques attackers use, to check your detections against |
| SLSA | OpenSSF | levels of software supply chain integrity: where and how an artifact was built (provenance) |
| Cloud Native Security Whitepaper | CNCF TAG Security | security across the lifecycle: develop, distribute, deploy, runtime |

## Threat modelling with STRIDE

A threat model asks what can go wrong before an attacker shows you. STRIDE is a checklist of six threat types. For
Kubernetes:

| Threat | Kubernetes example | Controls (walkthrough) |
| --- | --- | --- |
| **S**poofing | a stolen ServiceAccount token used from outside | short-lived bound tokens, no automount (4) |
| **T**ampering | someone changes a Deployment's image, or an image in the registry | RBAC (3), image digests and signatures, admission policy (10) |
| **R**epudiation | "I never deleted that Secret", and nothing proves otherwise | API server audit logging (CKS 9) |
| **I**nformation disclosure | Secrets read from etcd or through a broad Role | encryption at rest (6), least-privilege RBAC (3) |
| **D**enial of service | one namespace takes all CPU, memory or PIDs | ResourceQuota, LimitRange, PID limits |
| **E**levation of privilege | a privileged Pod with a hostPath mount takes over its node | Pod Security Standards (1), security context (5) |

## Keep it continuous

A benchmark run once is a snapshot. Compliance stays true when it is built into how the cluster runs:

- **Prevent** with admission: Pod Security and policies stop non-compliant objects before they are stored.
- **Detect** on a schedule: kube-bench as a CronJob, the Trivy Operator (`./lab addon trivy`) writing compliance
  reports for CIS, NSA and Pod Security, and Falco (`./lab addon falco`) watching at runtime.
- **Keep evidence**: audit logs, Git history of every manifest (KCNA walkthrough 11) and stored scan results.

Check yourself:

1. kube-bench reports a FAIL for a component your cluster does not run. What do you do with that finding?
2. What is the difference between the CIS Benchmark and a standard such as PCI DSS?
3. Which STRIDE threat does an API server without an audit log leave you open to?
4. Which framework would you use to describe how trustworthy your image builds are?

Clean up:

```bash
kubectl delete namespace walk
rm -f report.txt
```
