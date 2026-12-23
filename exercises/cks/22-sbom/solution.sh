# shellcheck shell=bash
# An SBOM of each Deployment's image, made on the node. SBOM formats list packages only, so trivy does not need to
# download its vulnerability database.
image() { kubectl -n cks-22 get deploy "$1" -o jsonpath='{.spec.template.spec.containers[0].image}'; }
on_node "$CP_NODE" mkdir -p /opt/sbom /tmp/cks22
for d in web cache queue; do
  on_node "$CP_NODE" trivy image --quiet --format spdx-json --output "/tmp/cks22/$d.spdx.json" "$(image "$d")"
done
# Every package has a purl, which holds its name and version: pkg:apk/alpine/libcrypto3@3.3.1-r3?arch=...
file=$(on_node "$CP_NODE" grep -l 'libcrypto3@3.3.1-r3' /tmp/cks22/web.spdx.json /tmp/cks22/cache.spdx.json \
  /tmp/cks22/queue.spdx.json)
banned=$(basename "$file" .spdx.json)
echo "libcrypto3 3.3.1-r3 is in the image of $banned"
on_node "$CP_NODE" cp "$file" /opt/sbom/banned.spdx.json
kubectl -n cks-22 scale deploy "$banned" --replicas=0
on_node "$CP_NODE" trivy image --quiet --format cyclonedx --output /opt/sbom/web.cdx.json "$(image web)"
