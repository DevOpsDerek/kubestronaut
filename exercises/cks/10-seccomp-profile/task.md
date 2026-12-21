title: Custom seccomp profile
domain: System Hardening
minutes: 12
targets: local
namespace: cks-10
---
# Custom seccomp profile

Pod `app` in namespace `cks-10` runs on node `kubestronaut-worker`. Its manifest is saved at
`/root/cks-10/app.yaml` on that node (`./lab node kubestronaut-worker` opens a shell there).

1. On `kubestronaut-worker`, create the seccomp profile `/var/lib/kubelet/seccomp/profiles/no-mkdir.json`.
   It must allow all system calls except `mkdir` and `mkdirat`, which must fail with an error.
2. Recreate Pod `app` so that its container uses this profile. Keep the name, namespace, image and node.

The container must still be able to create files in `/tmp`, but not folders.

Hint: the Pod's `securityContext` cannot be changed in place. `localhostProfile` is relative to
`/var/lib/kubelet/seccomp`.
