title: Find the busiest and the failing Pod with the CLI
domain: Application Observability and Maintenance
minutes: 6
targets: local aks
namespace: ckad-18
---
# Find the busiest and the failing Pod with the CLI

Several apps run in namespace `ckad-18`. Using only `kubectl`, write:

1. the name of the Pod that uses the most **memory** to `work/ckad-18/top-memory.txt`
2. the name of the Pod that has **restarted** the most to `work/ckad-18/most-restarts.txt`
3. the error line that Pod printed just before its last crash to `work/ckad-18/error.txt`

Each file holds only the answer: a Pod name such as `web-6d4cf56db6-abcde`, or the one log line.

Useful: `kubectl top`, `--sort-by`, `kubectl logs` and its `--previous` flag. Check which of the two shows the crash.
