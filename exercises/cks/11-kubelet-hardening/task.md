title: Harden a kubelet
domain: Cluster Setup
minutes: 12
targets: local
namespace: cks-11
disruptive: yes
---
# Harden a kubelet

A benchmark scan found that the kubelet on node `kubestronaut-worker` is unsafe
(`./lab node kubestronaut-worker` opens a shell there):

- anonymous requests to its API are accepted,
- it authorises every request without asking the API server,
- it serves an unauthenticated read-only port.

Fix all three in the kubelet's configuration file, so that anonymous requests to port 10250 are rejected,
authorisation is done by the API server, and port 10255 is closed. The node must be `Ready` afterwards.

A backup of the original file is at `/var/lib/kubelet/config.yaml.cks11`. Do not just copy it back:
practise finding the settings.
