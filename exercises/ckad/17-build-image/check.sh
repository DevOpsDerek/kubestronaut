# shellcheck shell=bash
eq "greeter uses lab/greeter:v1" lab/greeter:v1 kubectl -n ckad-17 get deploy greeter -o jsonpath='{.spec.template.spec.containers[0].image}'
eq "it never pulls" Never kubectl -n ckad-17 get deploy greeter -o jsonpath='{.spec.template.spec.containers[0].imagePullPolicy}'
eq "it is ready" 1 kubectl -n ckad-17 get deploy greeter -o jsonpath='{.status.readyReplicas}'
ok "it prints its greeting" sh -c "kubectl -n ckad-17 logs deploy/greeter | grep -q 'hello from greeter'"
finish
