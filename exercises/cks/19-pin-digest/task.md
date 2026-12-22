title: Pin images by digest
domain: Supply Chain Security
minutes: 6
targets: local aks
namespace: cks-19
---
# Pin images by digest

Deployment `frontend` in namespace `cks-19` refers to its images by tag, and a tag can be moved to different
content. Change **every** container and init container to refer to the **exact image it is running now**, by
digest (`name@sha256:...`).

Hint: the digest of a running image is in the Pod's `status.containerStatuses[].imageID` (and
`initContainerStatuses`).
