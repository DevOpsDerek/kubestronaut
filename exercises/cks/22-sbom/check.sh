# shellcheck shell=bash
ready() { kubectl -n cks-22 get deploy "$1" -o jsonpath='{.status.readyReplicas}'; }
eq "cache, whose image has libcrypto3 3.3.1-r3, is scaled to 0" "0" \
  kubectl -n cks-22 get deploy cache -o jsonpath='{.spec.replicas}'
eq "web is still running" "1" ready web
eq "queue is still running" "1" ready queue
# Each SBOM's format, and the version of libcrypto3 it lists, which shows which image it describes. bom lists the
# packages of every platform in the image, so the same version can appear several times.
sbom() { on_node "$CP_NODE" cat "/opt/sbom/$1"; }
spdx() { sbom banned.spdx.json | jq -r '[.spdxVersion[0:4]] + ([.packages[] | select(.name == "libcrypto3") | .versionInfo] | unique) | join(" ")'; }
cyclonedx() { sbom web.cdx.json | jq -r '[.bomFormat] + ([.components[] | select(.name == "libcrypto3") | .version] | unique) | join(" ")'; }
eq "/opt/sbom/banned.spdx.json is an SPDX JSON SBOM of cache's image" "SPDX 3.3.1-r3" spdx
eq "/opt/sbom/web.cdx.json is a CycloneDX SBOM of web's image" "CycloneDX 3.1.6-r2" cyclonedx
finish
