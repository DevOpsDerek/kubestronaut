# shellcheck shell=bash
ip=$(kubectl -n ckne-06 get cm external -o jsonpath='{.data.ip}')
gw=$(kubectl get node "$CLUSTER-worker2" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}')
seen() { kubectl -n ckne-06 exec client -- curl -s -m 5 "http://$ip:8080/clientip" | sed 's/:[0-9]*$//'; }
eq "client is not on the gateway node" kubestronaut-worker kubectl -n ckne-06 get pod client -o jsonpath='{.spec.nodeName}'
eq "server sees the gateway node's address" "$gw" seen
finish
