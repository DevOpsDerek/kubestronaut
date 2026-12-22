# shellcheck shell=bash
new_ns cks-15
# Every app runs the same kind of wrapper, so only the running process names tell them apart.
for app in web:httpd-worker cache:cache-sync reports:xmrig sync:rsync-agent; do
  name=${app%%:*} proc=${app##*:}
  script=$(printf '#!/bin/sh\nwhile :; do sleep 5; done\n' | base64 | tr -d '\n')
  bin=$(printf '%s' "$proc" | base64 | tr -d '\n')
  kubectl -n cks-15 create deployment "$name" --image=busybox:1.37 -- sh -c \
    "p=/tmp/\$(echo $bin | base64 -d); echo $script | base64 -d > \$p; chmod +x \$p; exec \$p" >/dev/null
done
kubectl -n cks-15 wait --for=condition=Available deploy --all --timeout=120s
