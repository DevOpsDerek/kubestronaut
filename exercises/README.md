# Exercises

One folder per exam, one folder per exercise. Run them with `./lab`:

```bash
./lab list                 # everything, with your progress
./lab begin ckne-05        # also accepts ckne/05-l7-policy
./lab check ckne-05
./lab solution ckne-05
./lab reset ckne-05
```

## How to get the most from them

1. **Start the clock** when you run `begin`, and use only the
   [Kubernetes documentation](https://kubernetes.io/docs/), as in the exam.
2. Run `check` as often as you like. Each line names one requirement, so a `FAIL` tells you what is missing.
3. Read the solution even when you pass. It often shows a quicker way, and explains the cause of each fault.
4. Come back a week later and do it again from memory.

Each exercise uses its own namespace, such as `ckne-05`, so several can be open at once. Those marked
`disruptive` break or reconfigure shared parts of the cluster; do them one at a time, and `reset` before
starting another. `cka-20`, `cka-21` and `cka-22` are marked that way because they share the kubeadm
practice nodes (`./lab kubeadm`), which each one replaces.

## Adding your own

A good time to add one is after a course module or a mistake you want to remember. Create
`exercises/<exam>/<number>-<name>/` with:

| File | Purpose |
|---|---|
| `task.md` | Metadata, a line with `---`, then the task |
| `setup.sh` | Creates the starting situation |
| `check.sh` | Grades the result; must end with `finish` |
| `solution.sh` | A script that solves it |
| `reset.sh` | Optional. Undoes anything outside the namespace |

The metadata at the top of `task.md`:

```text
title: Fix a broken application
domain: Troubleshooting
minutes: 10
targets: local aks
namespace: cka-03
needs: cilium        (optional: only run where Cilium is installed)
disruptive: yes      (optional: changes shared parts of the cluster)
```

In `check.sh`, use these helpers from [scripts/lib.sh](../scripts/lib.sh):

```bash
ok "Service answers"        kubectl get --raw /api/v1/namespaces/cka-03/services/web:80/proxy/
no "intruder is blocked"    kubectl -n cks-02 exec intruder -- /agnhost connect api:80 --timeout=3s
eq "two replicas" 2         kubectl -n cka-03 get deploy web -o jsonpath='{.status.readyReplicas}'
finish
```

Check behaviour where you can, not the exact YAML.

Then prove that it works:

```bash
./lab test cka-03
```

This runs the setup, confirms that the check **fails**, applies the solution, confirms that the check
**passes**, and resets. `./lab test` alone does that for every exercise. Independent exercises run two at a
time; set `TEST_JOBS` to change that. It resets the exercises it tests, so finish any you have open first.
