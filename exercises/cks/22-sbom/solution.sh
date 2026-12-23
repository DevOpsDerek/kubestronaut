# shellcheck shell=bash
image() { kubectl -n cks-22 get deploy "$1" -o jsonpath='{.spec.template.spec.containers[0].image}'; }
# On the node, an SBOM of each Deployment's image. SBOM formats list packages only, so trivy does not download its
# vulnerability database.
on_node "$CP_NODE" mkdir -p /opt/sbom /tmp/cks22
for d in web cache queue; do
  on_node "$CP_NODE" trivy image --quiet --format spdx-json --output "/tmp/cks22/$d.spdx.json" "$(image "$d")"
done
# Every package has a purl, which holds its name and version: pkg:apk/alpine/libcrypto3@3.3.1-r3?arch=...
file=$(on_node "$CP_NODE" grep -l 'libcrypto3@3.3.1-r3' /tmp/cks22/web.spdx.json /tmp/cks22/cache.spdx.json \
  /tmp/cks22/queue.spdx.json)
banned=$(basename "$file" .spdx.json)
echo "libcrypto3 3.3.1-r3 is in the image of $banned"
kubectl -n cks-22 scale deploy "$banned" --replicas=0
# The SPDX file could be a copy of trivy's. Here bom makes it: SPDX 2.3 JSON, with the packages of every platform
# in the image, so its query prints the same line once per platform.
on_node "$CP_NODE" bom generate --log-level warning --image "$(image "$banned")" --output /opt/sbom/banned.spdx.json
on_node "$CP_NODE" bom document query /opt/sbom/banned.spdx.json 'name:^libcrypto3$' --fields name,version | sort -u
# CycloneDX needs trivy: bom writes only SPDX.
on_node "$CP_NODE" trivy image --quiet --format cyclonedx --output /opt/sbom/web.cdx.json "$(image web)"
