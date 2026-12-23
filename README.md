# Kubestronaut lab

[![ci](https://github.com/DevOpsDerek/kubestronaut/actions/workflows/ci.yaml/badge.svg)](https://github.com/DevOpsDerek/kubestronaut/actions/workflows/ci.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A place to practise for the Kubestronaut exams on a real Kubernetes cluster, either on your own machine
(free) or on Azure Kubernetes Service (paid by the hour). Both run the same components, so you can switch
between them, delete the cluster when you finish, and recreate it with one command.

| Exam | Format | What this repo gives you |
|---|---|---|
| [KCNA](https://www.cncf.io/certification/kcna/) | Multiple choice | 500-question quiz with timed exam mode, flashcards, 11 guided walkthroughs, study map |
| [KCSA](https://www.cncf.io/certification/kcsa/) | Multiple choice | 500-question quiz with timed exam mode, flashcards, 11 guided walkthroughs, study map |
| [CKAD](https://www.cncf.io/certification/ckad/) | Hands-on | 19 graded exercises, 12 guided walkthroughs, mock exam, 500-question quiz, flashcards, study map |
| [CKA](https://www.cncf.io/certification/cka/) | Hands-on | 22 graded exercises, 13 guided walkthroughs, mock exam, 500-question quiz, flashcards, study map |
| [CKS](https://www.cncf.io/certification/cks/) | Hands-on | 22 graded exercises, 11 guided walkthroughs, mock exam, 500-question quiz, flashcards, study map |
| [CKNE](https://training.linuxfoundation.org/certification/certified-kubernetes-network-engineer-ckne/) | Hands-on | 22 graded exercises, 9 guided walkthroughs, mock exam, 500-question quiz, flashcards, study map |

> **CKNE becomes a requirement for Kubestronaut status on 15 February 2027**
> ([Linux Foundation](https://training.linuxfoundation.org/resources/kubestronaut-program/)).
> Start with [the shortest route](docs/study-plan.md) and [what to expect in each exam](docs/common-tasks.md).

## Contents

- [Quick start](#quick-start)
- [Local or AKS?](#local-or-aks)
- [Prerequisites](#prerequisites)
- [Everyday use](#everyday-use)
- [Practising](#practising)
- [What is in the cluster](#what-is-in-the-cluster)
- [Configuration](#configuration)
- [GitHub automation](#github-automation)
- [Troubleshooting](#troubleshooting)
- [Repository layout](#repository-layout)

## Quick start

```bash
./lab doctor            # check the prerequisites below, and how to fix what is missing
./lab up local          # create the cluster (about 3 minutes)
./lab list              # see the exercises
./lab begin cka-01      # set one up and read the task
./lab shell             # open a shell where kubectl points at the lab
# ...solve it...
./lab check cka-01      # grade it (leave the shell first, or use a second terminal)
./lab down local        # delete the cluster
```

For Azure, log in first and replace `local` with `aks`:

```bash
az login
./lab up aks            # shows the plan and asks before creating anything
./lab down aks          # delete everything, so that you stop paying
```

## Local or AKS?

Start with **local**. It is free, and it is the only target where you control the control plane, which CKA
and CKS test heavily.

| | Local ([kind](https://kind.sigs.k8s.io/)) | AKS |
|---|---|---|
| Cost | Free | Roughly £0.18 an hour in London with the defaults ([details](aks/README.md#cost)) |
| Exercises | All 85 | 61 |
| etcd, API server flags, static Pods, kubelet repair | Yes | No, Azure runs the control plane |
| Build, join and upgrade a cluster with kubeadm, and make its control plane highly available | Yes, on the kubeadm practice nodes | No |
| BGP with a router outside the cluster | Yes, with `./lab router` | No |
| Real cloud load balancers and disks | No | Yes |
| Good for | Everything, especially CKA, CKS and CKNE | Seeing how managed Kubernetes behaves |

Both can exist at once. `./lab use local` and `./lab use aks` switch between them.

More detail: [local/README.md](local/README.md) and [aks/README.md](aks/README.md).

## Prerequisites

| Tool | Needed for | Install on macOS |
|---|---|---|
| Bash 4.4 or newer | both | `brew install bash` (macOS comes with 3.2; the lab finds Homebrew's Bash by itself) |
| Docker, with 8 GB of memory or more | local | [Docker Desktop](https://docs.docker.com/desktop/) |
| kind 0.33 or newer | local | `brew install kind` |
| kubectl, helm, jq | both | `brew install kubectl helm jq` |
| Azure CLI | AKS | `brew install azure-cli` |
| Terraform 1.5 or newer | AKS | `brew install hashicorp/tap/terraform` |

`openssl` and `curl` are also used and come with macOS. On Linux, use your package manager; current
distributions have a new enough Bash. Then run `./lab doctor`, which checks all of this, Docker's memory and the
ports the lab needs, and says how to fix anything missing.

## Everyday use

| Command | What it does |
|---|---|
| `./lab up [target]` | Create the cluster and select it. Safe to repeat |
| `./lab down [target]` | Delete the cluster |
| `./lab stop [target]` | Pause it and keep its state |
| `./lab start [target]` | Resume it |
| `./lab status` | Show both targets, including whether AKS is costing money |
| `./lab doctor` | Check the tools, Docker's memory and the ports the lab needs, and say how to fix what is missing |
| `./lab use <target>` | Select which cluster the other commands act on |
| `./lab plan` | Show what `up aks` would create, without creating it |
| `./lab connect` | Use an AKS cluster that GitHub Actions created |
| `./lab shell` | A shell with `kubectl` and `helm` pointed at the lab. As in the exam, `k` is an alias for `kubectl`, with completion (zsh and bash) |
| `./lab node [name]` | A root shell on a local node, like `ssh` in the exam |
| `./lab addon <name>` | Install an optional component |
| `./lab kubeadm <command>` | Bare nodes on which you build, join and upgrade a cluster with kubeadm yourself, with one control plane node or three behind a load balancer (local Docker; see `./lab kubeadm help`) |
| `./lab router <command>` | A BGP router beside the local cluster, for announcing Pod and Service addresses (see `./lab router help`) |

**Your own kubeconfig is safe.** The lab keeps its credentials in `.kube/` inside this folder and never
reads or changes `~/.kube/config`. That also means plain `kubectl` in a normal terminal does not see the
lab; use `./lab shell`.

## Practising

### Exercises

Each exercise sets up a situation, gives you a task, and grades the result by testing the cluster rather
than comparing YAML, so any correct solution passes.

```bash
./lab list cks          # exercises for one exam; [x] marks the ones you have passed
./lab begin cks-02      # set up and print the task
./lab check cks-02      # grade it, as often as you like
./lab solution cks-02   # stuck? the solution explains the reasoning
./lab reset cks-02      # clean up, or start again with 'begin'
```

The minutes shown are a target to aim for once you know the topic. How the exercises work, and how to add
your own: [exercises/README.md](exercises/README.md).

### Timed mock exams

```bash
./lab mock cka          # two hours, random tasks weighted like the exam, scored at the end
```

Also for `ckad`, `cks` and `ckne`. How it works and what the score does and does not mean:
[mock/README.md](mock/README.md).

### A daily routine

```bash
./lab today             # 20 questions on your weak spots, 10 flashcards, then the next walkthrough and exercise
./lab today kcsa        # switch your focus exam (remembered)
./lab progress          # trend, weakest domains and a "ready to book" signal for every exam
```

### Quizzes, flashcards and walkthroughs

```bash
./lab quiz kcna         # 10 random questions, with an explanation after each (any of the six exams)
./lab quiz kcna weak    # the questions you missed, then your weakest domains
./lab quiz kcna exam    # 60 questions in 90 minutes, weighted like the exam (KCNA and KCSA)
./lab cards kcna        # spaced-repetition flashcards
./lab walk kcna         # the next guided walkthrough: see a concept working on the cluster
```

Details: [quiz/README.md](quiz/README.md), [cards/README.md](cards/README.md) and
[walkthroughs/README.md](walkthroughs/README.md).

### Studying alongside courses

- [docs/curriculum.md](docs/curriculum.md) lists every official competency with the exercise that covers it,
  and says plainly where this repo has **no** coverage and what to use instead.
- [docs/study-plan.md](docs/study-plan.md) is the shortest route: which order, and what to skip.
- [docs/common-tasks.md](docs/common-tasks.md) lists the kinds of task to expect in each exam, by priority, with
  target times.
- [docs/cheatsheets/](docs/cheatsheets/README.md) has one revision sheet per exam.
- [docs/cncf-projects.md](docs/cncf-projects.md) says what every graduated and incubating CNCF project does, for the
  KCNA and KCSA questions about the ecosystem.
- [docs/commands/](docs/commands/README.md) explains the commands you type in the exams: `kubectl`, `crictl`,
  `etcdctl`, `helm`, `kubeadm`, `openssl`, Linux and networking tools, and more.
- [docs/resources.md](docs/resources.md) lists other free material, with notes on what to trust.
- [notes/](notes/README.md) is for your own course tracker and notes.

## What is in the cluster

| Component | Purpose | Local | AKS |
|---|---|---|---|
| Kubernetes 1.37 | Matches the version of the CKA, CKAD and CKS curricula | kind | AKS Free tier |
| [Cilium](https://cilium.io) with Hubble | Networking, network policy, encryption, flow logs | Replaces kube-proxy | Beside kube-proxy |
| Gateway API and [Traefik](https://traefik.io) | Ingress and Gateway API traffic | `localhost:9080` and `:9443` | Azure load balancer |
| metrics-server | `kubectl top`, autoscaling | Installed | Built in |

Optional components, installed with `./lab addon <name>`: `cert-manager`, `istio`, `kyverno`, `falco`, `trivy`,
`monitoring` (Prometheus and Grafana), `hubble-ui` and `multus`. See [addons/README.md](addons/README.md).

All versions are pinned in [versions.env](versions.env).

## Configuration

The defaults need no configuration. To change something, copy the example and edit it:

```bash
cp lab.env.example lab.env      # gitignored
```

It covers the Kubernetes version, number of nodes, local ports, local CNI, Azure region, VM size, and an
optional Azure budget alert. Changes apply the next time you run `./lab up`; for the local cluster, run
`./lab down local` first.

## GitHub automation

| File | What it does |
|---|---|
| [ci.yaml](.github/workflows/ci.yaml) | On each push and pull request: lints everything, builds a local cluster and tests five exercises. On pull requests it also runs a sample of walkthroughs plus the walkthroughs and exercises the change touches. Every Monday, or when started from the Actions tab, it tests every walkthrough and every exercise. Exercises run in five groups at once, each on its own runner and cluster |
| [aks.yaml](.github/workflows/aks.yaml) | Creates or deletes the AKS cluster from the Actions tab. Needs a [one-time setup](aks/README.md#deploying-from-github) |
| [dependabot.yml](.github/dependabot.yml) | Weekly pull requests for GitHub Actions and Terraform updates |

Dependabot cannot read `versions.env`, so bump Kubernetes and chart versions by hand and run `./lab test`.

### Repository rules

`main` is protected by a ruleset (**Settings > Rules**): every change arrives as a pull request, is
squash-merged, needs the `lint`, `local` and `walkthroughs` CI checks to pass on an up-to-date branch, and needs
one approving review from a code owner (the approval is reset when new commits are pushed). Nobody can force-push
to `main` or delete it.

Repository admins may merge a pull request without the approval (tick "Merge without waiting for
requirements"), which a sole maintainer needs because GitHub does not let you approve your own pull request.
Admins cannot push to `main` directly either. Pull requests from first-time outside contributors wait for a
maintainer's approval before CI runs. Secret scanning with push protection, Dependabot alerts and private
vulnerability reporting are switched on.

If you fork this repo to study, the rules do not follow you: your fork is yours to use as you like.

## Troubleshooting

**Start with `./lab doctor`.** It checks every prerequisite and says how to fix what is missing.

**`the lab needs Bash 4.4 or newer`.** macOS comes with Bash 3.2. Install a newer one with `brew install bash`;
the lab then finds it by itself. (Before this check existed, Bash 3.2 failed with `syntax error near unexpected
token`.)

**`the local cluster is not responding`, or TLS handshake timeouts.** Usually Docker is short of memory.
Check with `docker stats`. Stop other kind clusters, or raise the limit in Docker Desktop under
Settings > Resources. The lab itself needs about 2 GB when idle.

**`kubectl` shows a different cluster.** Run it inside `./lab shell`.

**A port is already in use.** Set `HTTP_PORT` and `HTTPS_PORT` in `lab.env`.

**An exercise is in a strange state.** `./lab reset <id>`. If that does not help, recreate the cluster with
`./lab down local && ./lab up local`; nothing of value is kept in it.

**AKS problems.** See [aks/README.md](aks/README.md#troubleshooting).

## Repository layout

```text
lab                 the command-line tool; everything starts here
versions.env        pinned versions
lab.env.example     optional settings
local/              kind cluster
aks/                Terraform for AKS
addons/             cluster components
exercises/          graded exercises, one folder per exam
mock/               blueprints for the hands-on mock exams
quiz/               multiple-choice questions, 500 per exam
cards/              flashcards
walkthroughs/       guided tours of concepts on the cluster
docs/               study plan, common tasks, curriculum map, cheat sheets, command guides, CNCF projects
notes/              your notes and course tracker
scripts/            the code behind ./lab, and the GitHub setup
.github/            CI, the AKS workflow, Dependabot, templates and CODEOWNERS
```

`.kube/` (credentials), `.state/` (your progress), `work/` and `lab.env` stay on your machine and are not
committed. The Terraform state in `aks/terraform.tfstate` is also local: **do not delete it while the AKS
cluster exists**, because `./lab down aks` needs it.

## A note on exam rules

The exercises and questions here are original. Everyone who takes a CNCF exam agrees not to share its
content, so please do not add real exam questions, or paid course material, to this repo.

## Contributing

Corrections, questions, labs and walkthroughs are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) first:
changes go in through pull requests, CI must pass, and a maintainer must approve. Report security problems
privately: see [SECURITY.md](SECURITY.md).

## Licence and trademarks

The code and content are under the [MIT licence](LICENSE). This is an independent study project, not affiliated
with or endorsed by the Cloud Native Computing Foundation or the Linux Foundation. Kubestronaut, KCNA, KCSA, CKA,
CKAD, CKS and CKNE are their trademarks, used here only to name the exams.
