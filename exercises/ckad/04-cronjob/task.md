title: Jobs and CronJobs
domain: Application Design and Build
minutes: 8
targets: local aks
namespace: ckad-04
---
# Jobs and CronJobs

In namespace `ckad-04`:

1. Create a CronJob `report` (busybox) that runs `echo done` every 15 minutes. Runs must never overlap,
   and a failed run may be retried at most 2 times.
2. Start one run by hand, as a Job named `report-now`, created from the CronJob.
