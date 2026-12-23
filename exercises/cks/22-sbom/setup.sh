# shellcheck shell=bash
new_ns cks-22
# Trivy on the control plane node, as in the exam: copied out of its image.
if ! on_node "$CP_NODE" test -x /usr/local/bin/trivy; then
  dir=$(mktemp -d)
  c=$(docker create "$TRIVY_IMAGE")
  docker cp -q "$c:/usr/local/bin/trivy" "$dir/"
  docker rm -f "$c" >/dev/null
  docker cp -q "$dir/trivy" "$CP_NODE:/usr/local/bin/"
  rm -rf "$dir"
fi
# Images from three projects, pinned by digest so that the packages inside them never change. Their tags give no
# clue to which one has the banned package.
deploy() { kubectl -n cks-22 create deployment "$1" --image="$2" --dry-run=client -o yaml | kubectl apply -f - >/dev/null; }
deploy web "nginx:1.27.0-alpine@sha256:208b70eefac13ee9be00e486f79c695b15cef861c680527171a27d253d834be9"
deploy cache "memcached:1.6.29-alpine@sha256:462ae4a35c26d8b66490856514c751651e63bdfd965742bbbe188fae79b32408"
deploy queue "redis:7.2.5-alpine@sha256:6aaf3f5e6bc8a592fbfe2cccf19eb36d27c39d12dab4f4b01556b7449e7b1f44"
kubectl -n cks-22 wait --for=condition=Available deploy --all --timeout=180s >/dev/null
