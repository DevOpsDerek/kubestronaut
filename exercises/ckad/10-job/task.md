title: Run a batch Job with retries and a deadline
domain: Application Design and Build
minutes: 5
targets: local aks
namespace: ckad-10
---
# Run a batch Job with retries and a deadline

In namespace `ckad-10`, create a Job `report` that:

- runs image `busybox:1.37` with command `sh -c 'echo report done; sleep 2'`
- must complete **6** times successfully, running at most **3** Pods at a time
- gives up after **2** failed retries, or after **120** seconds in total
- deletes itself **300** seconds after it finishes

Wait for it to complete.
