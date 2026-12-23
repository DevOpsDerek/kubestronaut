# kubectl command guide

What each common `kubectl` command does, when to reach for it, and the traps. Written for Kubernetes 1.37 and the
hands-on exams (CKA, CKAD, CKS, CKNE), where speed with `kubectl` decides how many tasks you finish.

Run any command with `-h` for its flags and examples: `kubectl create deployment -h`. That help is always
available in the exam, even when the docs site is slow.

**Contents**

1. [Set up your shell](#1-set-up-your-shell)
2. [Contexts and namespaces](#2-contexts-and-namespaces)
3. [Find out what exists](#3-find-out-what-exists)
4. [Shape the output](#4-shape-the-output)
5. [Create things quickly](#5-create-things-quickly)
6. [Generate YAML instead of writing it](#6-generate-yaml-instead-of-writing-it)
7. [Apply, change and delete](#7-apply-change-and-delete)
8. [Deployments and rollouts](#8-deployments-and-rollouts)
9. [Debug Pods and apps](#9-debug-pods-and-apps)
10. [Nodes and cluster maintenance](#10-nodes-and-cluster-maintenance)
11. [Access control](#11-access-control)
12. [Wait, compare and script](#12-wait-compare-and-script)
13. [Exam habits](#13-exam-habits)

---

## 1. Set up your shell

The exam terminal already has `k` as an alias for `kubectl`, with completion, and so does `./lab shell`. Elsewhere:

```bash
alias k=kubectl
source <(kubectl completion bash)        # zsh: source <(kubectl completion zsh)
complete -o default -F __start_kubectl k # make completion work for the alias too (bash)
export do="--dry-run=client -o yaml"     # k run web --image=nginx $do > pod.yaml
export now="--grace-period=0 --force"    # k delete pod web $now
```

| Command | What it does |
|---|---|
| `kubectl version` | Client and server versions. A big gap (more than one minor version) causes odd errors. |
| `kubectl cluster-info` | The API server's address, and CoreDNS. A quick "is the cluster there?" check. |
| `kubectl completion bash` | Prints the completion script. Tab completes resource kinds, names, flags and namespaces. |

## 2. Contexts and namespaces

A **context** is a named combination of cluster, user and default namespace, stored in your kubeconfig
(`~/.kube/config`, or the file in `$KUBECONFIG`). Every exam task begins with a command to switch context:
**always run it**, or you will do the work on the wrong cluster and score nothing.

| Command | What it does |
|---|---|
| `kubectl config get-contexts` | Lists contexts; `*` marks the current one. |
| `kubectl config current-context` | Prints only the current context's name. |
| `kubectl config use-context NAME` | Switches context. |
| `kubectl config set-context --current --namespace=NS` | Changes the default namespace of the current context, so you can leave out `-n NS`. |
| `kubectl config view --minify` | Shows only the current context's cluster, user and namespace. Add `--raw` to see embedded certificates. |
| `kubectl config set-cluster`, `set-credentials`, `set-context` | Build a kubeconfig piece by piece. Add `--kubeconfig FILE` to write a new file, and `--embed-certs` to put certificate data inside it. See exercise `cka-14`. |
| `kubectl ... -n NS` / `-A` | Run one command in namespace NS, or across all namespaces (`--all-namespaces`). |

## 3. Find out what exists

| Command | What it does |
|---|---|
| `kubectl get pods` | Lists Pods in the current namespace. Works for every kind: `get deploy,svc,cm`. |
| `kubectl get all` | Pods, Services, Deployments, ReplicaSets, StatefulSets, DaemonSets, Jobs and CronJobs. **Not** ConfigMaps, Secrets, Ingresses, PVCs or policies, despite the name. |
| `kubectl get pod web -o yaml` | The full object as stored, including `status`. The fastest way to see every field that is set. |
| `kubectl describe pod web` | A readable summary plus **Events** at the bottom: scheduling failures, image pull errors, probe failures, OOM kills. First stop when something will not start. |
| `kubectl explain pod.spec.containers.securityContext` | Documentation for any field, straight from the API server. Add `--recursive` to list every field under it. Use this when you forget a field name, rather than searching the docs. |
| `kubectl api-resources` | Every kind the cluster knows, with short names (`po`, `svc`, `deploy`, `netpol`), API group and whether it is namespaced. Add `--namespaced=false` for cluster-scoped kinds, or `--api-group=X` to filter. |
| `kubectl api-versions` | Every group/version the API serves. Useful when an old manifest uses a version that has been removed (`ckad-09`). |
| `kubectl get events --sort-by=.lastTimestamp` | Recent events in the namespace, oldest first. Add `-A` for the whole cluster, or `--field-selector type=Warning` for problems only. |
| `kubectl events --for pod/web` | The newer events command; `--for` limits it to one object, and `--watch` streams new ones. |
| `kubectl get --raw /readyz?verbose` | Calls an API path directly. Good for health checks (`/livez`, `/readyz`) and raw metrics (`/metrics`). |

## 4. Shape the output

These flags work with `get` (and many work with other commands).

| Flag | What it does |
|---|---|
| `-o wide` | Extra columns: the Pod's IP and node, a Service's selector, a node's internal IP. |
| `-o yaml` / `-o json` | The full object. Pipe JSON to `jq` for anything complicated. |
| `-o name` | Just `kind/name`, one per line. Handy in loops: `for p in $(k get pods -o name); do ...; done`. |
| `-o jsonpath='{.spec.nodeName}'` | Prints selected fields. `{.items[*].metadata.name}` for lists; `{range .items[*]}{.metadata.name}{"\t"}{.status.phase}{"\n"}{end}` for one line per item; `{.items[?(@.status.phase=="Running")].metadata.name}` to filter. |
| `-o custom-columns=NAME:.metadata.name,NODE:.spec.nodeName` | Your own table. Often asked for when a task says "write the names and nodes to a file". |
| `--sort-by=.metadata.creationTimestamp` | Sorts by any field. `--sort-by=.status.containerStatuses[0].restartCount` finds the Pod that restarts most. |
| `-l app=web` / `-l 'tier in (a,b)'` / `-l '!canary'` | Filter by label (`--selector`). |
| `--field-selector status.phase=Running` | Filter by a few built-in fields, such as `spec.nodeName`, `metadata.name` and `status.phase`. |
| `--show-labels` | Adds a LABELS column. Use it to check that a Service's selector matches its Pods. |
| `-L app,tier` | Adds a column for each named label. |
| `-w` | Watch: keeps printing changes until you press Ctrl+C. |
| `--no-headers` | Drops the header row, for counting with `wc -l`. |

Example: write the names of all Pods on node `worker1` to a file.

```bash
k get pods -A --field-selector spec.nodeName=worker1 -o custom-columns=NS:.metadata.namespace,NAME:.metadata.name --no-headers > /opt/pods.txt
```

### JSONPath traps

Three of these fail silently: the command prints nothing and exits 0, so check the output before you write it to a
file.

| Trap | What happens | Do this instead |
|---|---|---|
| A label or annotation key with dots: `{.metadata.labels.kubernetes.io/hostname}` | Prints nothing | Escape the dots: `{.metadata.labels.kubernetes\.io/hostname}` |
| `{.items[0].metadata.name}` on `k get node NAME` | Prints nothing: one object has no `items` | `{.metadata.name}` for one object; `.items[...]` only for lists |
| A misspelt field such as `{.spec.nodename}` | Prints nothing | `--allow-missing-template-keys=false` turns it into an error; `k explain` gives the right spelling |
| Two conditions: `[?(@.type=="Ready" && @.status=="True")]` | Error: `&&` is not supported | One condition per filter, or use `jq` |
| A regex: `[?(@.metadata.name=~/^web/)]` | Error: no regex | `jq -r '.items[] \| select(.metadata.name \| test("^web")) \| .metadata.name'`, or `grep` the output |
| Counting: `{.items.length}` | Prints nothing | `--no-headers`, piped into `wc -l`, or `jq '.items \| length'` |
| `{.items[*].metadata.name}` | All names on one line, separated by spaces | `{range .items[*]}{.metadata.name}{"\n"}{end}` for one per line |

`-o jsonpath-as-json='{.items[*].metadata.name}'` prints the same selection as a JSON array. `--sort-by` takes
the same paths, with or without braces: `--sort-by=.status.containerStatuses[0].restartCount`.

## 5. Create things quickly

Imperative commands create an object in one line. They are much faster than writing YAML and cannot have
indentation mistakes. For anything they cannot express, generate YAML with them and edit it (next section).

| Command | What it does |
|---|---|
| `kubectl run web --image=nginx` | Creates a **Pod**, not a Deployment. Add `--port=80`, `--labels=app=web,tier=fe`, `--env=KEY=v`, `--restart=Never`. |
| `kubectl run tmp --rm -it --image=busybox:1.37 --restart=Never -- sh` | A throwaway Pod with a shell, deleted when you exit. The standard way to test DNS and connectivity from inside the cluster. |
| `kubectl run web --image=busybox -- sleep 3600` | Everything after `--` becomes the container's **args**. Add `--command` to make it the **command** (the entrypoint) instead. |
| `kubectl create deployment web --image=nginx --replicas=3 --port=80` | A Deployment, with labels `app=web`. |
| `kubectl expose deployment web --port=80 --target-port=8080` | A Service that selects the Deployment's Pods. Add `--type=NodePort` or `LoadBalancer`, and `--name=X`. Works on Pods, ReplicaSets and Services too. |
| `kubectl create service nodeport web --tcp=80:8080 --node-port=30080` | A Service by type, with a fixed node port. It selects `app=web`, the Service's name: check that matches your Pods. |
| `kubectl create configmap app --from-literal=MODE=fast --from-file=app.properties` | A ConfigMap from values or files. `--from-file=key=path` sets the key name; `--from-env-file` reads `KEY=value` lines. |
| `kubectl create secret generic db --from-literal=password=s3cret` | An Opaque Secret. The values are only base64-encoded, not encrypted. |
| `kubectl create secret tls web-tls --cert=tls.crt --key=tls.key` | A `kubernetes.io/tls` Secret, for Ingress and Gateway TLS. |
| `kubectl create secret docker-registry regcred --docker-server=... --docker-username=... --docker-password=...` | Credentials for pulling private images, referenced by `imagePullSecrets`. |
| `kubectl create job once --image=busybox -- echo hi` | A Job. `--from=cronjob/backup` starts a Job now from a CronJob's template: a quick way to test a CronJob. |
| `kubectl create cronjob backup --image=busybox --schedule="*/5 * * * *" -- echo hi` | A CronJob. Quote the schedule. |
| `kubectl create serviceaccount app` | A ServiceAccount. |
| `kubectl create token app --duration=1h --audience=vault` | A short-lived token for a ServiceAccount, printed to the screen (nothing is stored). |
| `kubectl create role pod-reader --verb=get,list,watch --resource=pods` | A namespaced Role. `--resource=deployments.apps` for kinds in a group; `--resource-name=x` to limit it to named objects. |
| `kubectl create clusterrole node-reader --verb=get,list --resource=nodes` | A cluster-wide role. |
| `kubectl create rolebinding jane-read --role=pod-reader --user=jane` | Grants a Role in one namespace. Also `--group=G`, `--serviceaccount=NS:NAME`, or `--clusterrole=view` to grant a ClusterRole only in this namespace. |
| `kubectl create clusterrolebinding ...` | Grants a ClusterRole across the whole cluster. Think twice: this is the broadest grant there is. |
| `kubectl create ingress shop --class=traefik --rule="shop.lab/api*=api:80"` | An Ingress. A trailing `*` means a Prefix path; without it the path is Exact. Add `,tls=secret` to the rule for TLS. |
| `kubectl create namespace dev` | A namespace (`ns`). |
| `kubectl create quota q --hard=pods=10,requests.cpu=2` | A ResourceQuota. |
| `kubectl create poddisruptionbudget web --selector=app=web --min-available=2` | A PodDisruptionBudget (`pdb`). It limits voluntary evictions, such as those made by `drain`. |
| `kubectl create priorityclass high --value=1000` | A PriorityClass. |
| `kubectl autoscale deployment web --min=2 --max=10 --cpu-percent=70` | A HorizontalPodAutoscaler. It needs metrics-server, and Pods with CPU requests. |

## 6. Generate YAML instead of writing it

`--dry-run=client -o yaml` prints what a command would create, without creating it. Save it, edit it, apply it.
This is the single biggest time saver in the hands-on exams.

```bash
k run web --image=nginx --dry-run=client -o yaml > web.yaml     # then add volumes, probes, securityContext...
k create deploy web --image=nginx --dry-run=client -o yaml > d.yaml
k get deploy web -o yaml > backup.yaml                            # before risky edits, keep a copy
```

| Flag | What it does |
|---|---|
| `--dry-run=client` | Builds the object locally. Nothing is sent to the cluster. |
| `--dry-run=server` | Sends it to the API server, which runs validation and admission (Pod Security, quotas, webhooks) but does not store it. Use it to see whether something **would** be accepted. |

Find a field's exact name and nesting with `kubectl explain`, not by guessing.

## 7. Apply, change and delete

| Command | What it does |
|---|---|
| `kubectl apply -f file.yaml` | Creates or updates objects to match the file. Re-running it is safe. `-f dir/` applies every file in a folder; `-f URL` works too. |
| `kubectl apply -k dir/` | Builds a Kustomize folder (its `kustomization.yaml`) and applies the result. `kubectl kustomize dir/` prints what it would apply. See the [Kustomize guide](kustomize.md). |
| `kubectl create -f file.yaml` | Creates only. Fails if the object already exists. |
| `kubectl replace -f file.yaml` | Replaces the whole object with the file. `--force` deletes it and creates it again: needed for fields that cannot be changed in place, such as most of a Pod's spec. |
| `kubectl edit deploy web` | Opens the live object in your editor (`$KUBE_EDITOR` or `$EDITOR`). Changes apply when you save. If the change is rejected, kubectl saves your edit to a file under `/tmp` and prints the path: `kubectl replace --force -f` that file. |
| `kubectl patch deploy web -p '{"spec":{"replicas":3}}'` | Changes some fields without opening an editor. Default type is a strategic merge (lists of containers merge by name); `--type=json -p '[{"op":"remove","path":"/spec/x"}]'` for precise operations; `--type=merge` for a plain JSON merge. |
| `kubectl set image deploy/web web=nginx:1.27` | Changes a container's image (`container=image`). Starts a rollout. |
| `kubectl set env deploy/web MODE=fast` | Adds or changes environment variables. `--from=configmap/app` imports a whole ConfigMap; `KEY-` removes one; `--list` shows them. |
| `kubectl set resources deploy/web --requests=cpu=100m,memory=64Mi --limits=memory=128Mi` | Sets requests and limits. `-c NAME` for one container. |
| `kubectl set serviceaccount deploy/web app` | Changes the Pod template's ServiceAccount. |
| `kubectl set selector svc/web app=web` | Replaces a Service's selector. |
| `kubectl scale deploy web --replicas=5` | Changes the replica count. Works for StatefulSets and ReplicaSets too. |
| `kubectl label pod web tier=fe` | Adds a label. `--overwrite` to change one; `tier-` removes it. |
| `kubectl annotate deploy web note="hi"` | The same for annotations. |
| `kubectl taint nodes n1 key=value:NoSchedule` | Adds a taint (see section 10). |
| `kubectl delete pod web` | Deletes. `-l app=web` for everything with a label; `--all` for every object of that kind in the namespace. |
| `kubectl delete pod web --grace-period=0 --force` | Deletes at once without waiting for the container to stop. Saves 30 seconds a time in the exam. The container may still run briefly on the node. |
| `kubectl delete -f file.yaml` | Deletes whatever the file describes. |

## 8. Deployments and rollouts

| Command | What it does |
|---|---|
| `kubectl rollout status deploy/web` | Waits until the rollout finishes, or reports that it is stuck. Add `--timeout=2m`. |
| `kubectl rollout history deploy/web` | Lists revisions. `--revision=3` shows that revision's Pod template. The CHANGE-CAUSE column comes from the `kubernetes.io/change-cause` annotation, which you can set with `kubectl annotate`. |
| `kubectl rollout undo deploy/web` | Goes back to the previous revision. `--to-revision=2` for a specific one. |
| `kubectl rollout restart deploy/web` | Replaces every Pod with the same spec. Use it to pick up a changed ConfigMap or Secret that is used through environment variables. |
| `kubectl rollout pause` / `resume deploy/web` | Stops changes rolling out while you make several edits, then releases them as one rollout. |

These also work for DaemonSets and StatefulSets.

## 9. Debug Pods and apps

| Command | What it does |
|---|---|
| `kubectl logs web` | The container's output. `-c NAME` picks a container in a multi-container Pod; `--all-containers`; `-f` follows; `--tail=50`; `--since=10m`. |
| `kubectl logs web --previous` | Output of the **last crashed** container. This is where the reason for a CrashLoopBackOff usually is. |
| `kubectl logs deploy/web` | Logs from one Pod of the Deployment. `-l app=web --prefix` for all of them, labelled. |
| `kubectl exec web -- ls /etc/config` | Runs a command in a running container. `-it ... -- sh` for an interactive shell; `-c NAME` for a container. Many minimal images have no shell: use `kubectl debug` instead. |
| `kubectl debug web -it --image=busybox:1.37 --target=web` | Adds a temporary (ephemeral) debug container to a running Pod. With `--target` it shares that container's processes, so you can see them with `ps`. |
| `kubectl debug web -it --copy-to=web-debug --container=web -- sh` | Makes a copy of the Pod with a changed command, so you can look inside something that crashes on start. |
| `kubectl debug node/n1 -it --image=busybox:1.37` | Starts a Pod on that node with the node's file system at `/host`. A way onto a node without SSH; `chroot /host` to use the node's tools. |
| `kubectl port-forward svc/web 8080:80` | Tunnels local port 8080 to the Service (it picks one Pod) through the API server. Also `pod/NAME`. Good for testing from your laptop. |
| `kubectl cp web:/var/log/app.log ./app.log` | Copies files out of or into a container. Needs `tar` inside the image. `-c` for the container. |
| `kubectl top pods --sort-by=memory` / `top nodes` | Current CPU and memory use. Needs metrics-server. `--containers` splits a Pod by container. |
| `kubectl attach web -it` | Connects to the main process's terminal (rarely needed; `exec` is usually what you want). |

A quick Service check:

```bash
k get endpointslices -l kubernetes.io/service-name=web   # no endpoints means the selector or readiness is wrong
k run tmp --rm -it --image=busybox:1.37 --restart=Never -- wget -qO- -T 3 http://web.NS
```

## 10. Nodes and cluster maintenance

| Command | What it does |
|---|---|
| `kubectl get nodes -o wide` | Nodes with their IPs, OS, kernel and container runtime. |
| `kubectl describe node n1` | Conditions (MemoryPressure, DiskPressure, Ready), taints, capacity and what is allocated, and the Pods running there. |
| `kubectl cordon n1` | Marks the node unschedulable. Pods already on it keep running. |
| `kubectl drain n1 --ignore-daemonsets --delete-emptydir-data` | Cordons the node, then evicts its Pods while respecting PodDisruptionBudgets. `--force` also deletes Pods without a controller (they are gone for good). Use before maintenance or an upgrade (`cka-16`). |
| `kubectl uncordon n1` | Makes the node schedulable again. |
| `kubectl taint nodes n1 dedicated=gpu:NoSchedule` | Keeps Pods off the node unless they tolerate the taint. Effects: `NoSchedule`, `PreferNoSchedule`, `NoExecute` (also evicts running Pods). Add `-` at the end to remove it. |
| `kubectl label node n1 disk=ssd` | Labels used by `nodeSelector` and node affinity. |
| `kubectl get pods -A --field-selector spec.nodeName=n1` | Everything running on one node. |
| `kubectl certificate approve NAME` / `deny NAME` | Approves or denies a CertificateSigningRequest (`kubectl get csr`). |

Control plane components on kubeadm clusters are static Pods: change them by editing
`/etc/kubernetes/manifests/*.yaml` on the node, not with `kubectl edit`. The kubelet restarts them by itself.

## 11. Access control

| Command | What it does |
|---|---|
| `kubectl auth can-i create deployments -n dev` | Asks whether **you** may do something: prints yes or no. |
| `kubectl auth can-i list secrets --as=jane -n dev` | Asks for another user, by impersonating them (you need permission to impersonate). `--as-group=G` adds a group. |
| `kubectl auth can-i get pods --as=system:serviceaccount:dev:app` | The same for a ServiceAccount: its user name is `system:serviceaccount:NAMESPACE:NAME`. |
| `kubectl auth can-i --list -n dev` | Everything you (or `--as` someone) can do in a namespace. |
| `kubectl auth whoami` | Who the API server thinks you are, and your groups. |
| `kubectl auth reconcile -f rbac.yaml` | Creates or updates RBAC objects, adding missing rules without removing others. |
| `kubectl get rolebindings,clusterrolebindings -A -o wide` | Every binding, with the role and subjects. The place to start when looking for excessive access. |

## 12. Wait, compare and script

| Command | What it does |
|---|---|
| `kubectl wait --for=condition=Ready pod/web --timeout=60s` | Blocks until a condition is true. Also `--for=condition=Available deploy/web`, `--for=condition=Complete job/x`, `--for=delete pod/web`, or `--for=jsonpath='{.status.phase}'=Running`. |
| `kubectl diff -f file.yaml` | Shows what `apply` would change, without changing anything. |
| `kubectl get pods -o json \| jq '...'` | Anything jsonpath cannot do (counting, complex filters) is easy in `jq`. |
| `kubectl proxy` | Serves the API on `localhost:8001` with your credentials, for `curl`. Never bind it to `0.0.0.0`. See [the API without kubectl](api-access.md). |
| `kubectl plugin list` | Lists plugins (`kubectl-*` programs on your PATH). |

## 13. Exam habits

- **Switch context first**, every task. Read the namespace the task names, and use `-n` or set it on the context.
- **Imperative first, YAML second**: `create`/`run` with `--dry-run=client -o yaml`, then edit.
- **Check your work** before moving on: `get`, `describe`, a test Pod. Many lost points are typos that one `get`
  would have caught.
- **Back up before editing** control plane manifests: copy them **outside** `/etc/kubernetes/manifests`, or the
  kubelet will try to run the backup as well.
- **Delete fast**: `--grace-period=0 --force`.
- **Use `kubectl explain`** for field names, and `-h` for command examples, before opening a browser tab.
- **Do not wait on slow things**: start a rollout, move to the next task, and come back to check.

Practise all of this in the lab: run each command here at least once, then build speed with the exercises
(`./lab list`) and timed mocks (`./lab mock cka`).
