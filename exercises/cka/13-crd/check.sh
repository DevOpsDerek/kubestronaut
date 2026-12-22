# shellcheck shell=bash
eq "the Widget CRD is established" True kubectl get crd widgets.lab.example.com -o jsonpath='{.status.conditions[?(@.type=="Established")].status}'
eq "widget blue has size 3 and colour blue" "3 blue" kubectl -n cka-13 get widget blue -o jsonpath='{.spec.size} {.spec.colour}'
eq "the short name was found" gdg kubectl -n cka-13 get cm answer -o jsonpath='{.data.short}'
finish
