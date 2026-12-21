title: Pods with two network interfaces
domain: Core Infrastructure and CNI
minutes: 15
targets: local
namespace: ckne-07
disruptive: yes
---
# Pods with two network interfaces

Multus is installed (the setup did that), so a Pod can have extra interfaces. In namespace `ckne-07`:

1. Create a NetworkAttachmentDefinition `storage-net` using the `bridge` plugin with bridge `br-storage` and
   `host-local` IPAM on `192.168.50.0/24`.
2. Create Pods `a` and `b` on node `kubestronaut-worker`, each with a second interface on that network.
   Use an image with `ping` and `ip`, such as `busybox:1.37`, running `sleep infinity`.
3. Check that they can ping each other over `net1`.
