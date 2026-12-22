# shellcheck shell=bash
eq "completions, parallelism, backoffLimit" "6 3 2" kubectl -n ckad-10 get job report -o jsonpath='{.spec.completions} {.spec.parallelism} {.spec.backoffLimit}'
eq "deadline and clean-up" "120 300" kubectl -n ckad-10 get job report -o jsonpath='{.spec.activeDeadlineSeconds} {.spec.ttlSecondsAfterFinished}'
eq "the image and command" "busybox:1.37" kubectl -n ckad-10 get job report -o jsonpath='{.spec.template.spec.containers[0].image}'
eq "it completed 6 times" 6 kubectl -n ckad-10 get job report -o jsonpath='{.status.succeeded}'
ok "the Pods printed the report" sh -c "kubectl -n ckad-10 logs job/report | grep -q 'report done'"
finish
