# shellcheck shell=bash
# On the node: write the profile. Allow by default, and return an error for the two calls.
on_node "$WORKER_NODE" mkdir -p /var/lib/kubelet/seccomp/profiles
on_node "$WORKER_NODE" tee /var/lib/kubelet/seccomp/profiles/no-mkdir.json >/dev/null <<'JSON'
{
  "defaultAction": "SCMP_ACT_ALLOW",
  "syscalls": [
    { "names": ["mkdir", "mkdirat"], "action": "SCMP_ACT_ERRNO" }
  ]
}
JSON

# The securityContext is immutable, so delete and recreate the Pod with the profile.
kubectl -n cks-10 delete pod app --now
on_node "$WORKER_NODE" cat /root/cks-10/app.yaml |
  sed 's|^      command:|      securityContext:\n        seccompProfile: { type: Localhost, localhostProfile: profiles/no-mkdir.json }\n&|' |
  kubectl apply -f -
kubectl -n cks-10 wait --for=condition=Ready pod/app --timeout=120s
