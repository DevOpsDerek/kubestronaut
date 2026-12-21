# shellcheck shell=bash
# Two list items under 'from' mean OR. One item with both selectors means AND.
# (A podSelector alone would do here as well: it already means "in this namespace".)
kubectl -n ckne-13 patch netpol api --type=json -p '[{"op":"replace","path":"/spec/ingress/0/from","value":[
  {"namespaceSelector":{"matchLabels":{"kubernetes.io/metadata.name":"ckne-13"}},
   "podSelector":{"matchLabels":{"app":"client"}}}]}]'
sleep 4
