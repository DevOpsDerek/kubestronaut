# AKS cluster

Terraform for a small AKS cluster in your own subscription. Use it through `./lab`, which also installs the
network plugin; `terraform apply` alone leaves the nodes `NotReady`.

```bash
az login
az account set --subscription "<name or id>"   # if you have more than one
./lab up aks                                   # prints the subscription and the plan, then asks
./lab down aks                                 # asks, deletes, and confirms that it is all gone
```

## What it creates

| Resource | Setting |
|---|---|
| Resource group `rg-kubestronaut` | Holds the cluster |
| AKS cluster `kubestronaut` | Free tier, Kubernetes 1.37, public API server |
| Node pool | 2 x `Standard_B2s_v2` (2 vCPU, 8 GiB), 64 GB disks |
| Resource group `rg-kubestronaut-nodes` | Created by AKS for nodes, load balancer, IPs and volumes |
| Budget alert | Only if you set `TF_VAR_budget_email` |

Your account needs permission to create resource groups and clusters, for example the Contributor role.

## Cost

The cluster runs in **UK South** (London) by default. The two nodes were £0.072 an hour each there when this was
written (December 2026). With the load balancer, public IPs and disks, expect **roughly £0.18 an hour**, or about £4 a
day if you leave it on. This
is an estimate; check the [pricing calculator](https://azure.microsoft.com/pricing/calculator/).

- **`./lab down aks` is the only way to stop all charges.** Make it a habit at the end of each session;
  the cluster holds nothing worth keeping.
- `./lab stop aks` ends the charge for nodes but still bills disks, public IPs and the load balancer.
- `./lab status` tells you whether the cluster still exists.
- For a safety net, set `TF_VAR_budget_email` in `lab.env`. Azure then emails you at 50% and 90% of
  `TF_VAR_budget_amount` (default 25 a month). It only warns; it does not switch anything off.

## Deploying from GitHub

The [aks workflow](../.github/workflows/aks.yaml) creates or deletes the cluster from the Actions tab, so you can do
it from a phone or tablet. It signs in with a short-lived token (OpenID Connect), so no password is stored.

**Set it up once**, after pushing the repo to GitHub:

```bash
az login && gh auth login
./scripts/setup-github.sh        # explains what it will create, then asks
```

It creates a storage account for the Terraform state and an identity that only workflows on this repo's `main` branch
can use. Add the `TF_STATE_ACCOUNT` line it prints to your `lab.env`, so that your computer and GitHub manage the same
cluster. If you already have a cluster, delete it first.

**Then:**

```bash
gh workflow run aks -f action=plan     # or up, or down; or use the Actions tab
./lab connect                          # use the cluster from this computer once it is up
```

**Delete it automatically every night** at 23:00 UTC, in case you forget:

```bash
gh variable set AKS_NIGHTLY_DOWN --body true
```

GitHub may delay scheduled runs, and disables them in public repos after 60 days without activity, so treat this as a
safety net.

**Security:** the identity has Contributor rights on the whole subscription, because it must create resource groups.
Anyone who can push to `main` can use it. Keep the repo private or protect `main`, or use a separate subscription for
the lab.

**To undo it:** `az group delete -n rg-kubestronaut-ci`, then delete the identity's leftover role assignment under the
subscription's Access control page.

## Settings

Set these in `lab.env`, or see [variables.tf](variables.tf).

| Setting | Default | Notes |
|---|---|---|
| `TF_VAR_location` | `uksouth` | London. `ukwest` (Cardiff) is the other UK region |
| `TF_VAR_node_count` | `2` | |
| `TF_VAR_vm_size` | `Standard_B2s_v2` | At least 2 vCPU and 4 GiB |
| `TF_VAR_api_authorized_ip_ranges` | `[]` | Limits who can reach the API server |
| `TF_VAR_budget_email` | empty | Turns on the budget alert |
| `TF_STATE_ACCOUNT` | empty | Shared state; see [Deploying from GitHub](#deploying-from-github) |
| `ARM_SUBSCRIPTION_ID` | current `az` account | |

## Security

- The API server is reachable from the internet and protected by the credentials in `.kube/aks.yaml`, which
  give full admin access. Treat that file like a password. To restrict access to your address, set
  `TF_VAR_api_authorized_ip_ranges='["<your ip>/32"]'`.
- `terraform.tfstate` contains the same credentials. Both files are gitignored.
- This is a learning cluster: no private endpoint, no Entra ID integration, no backups. Do not run anything
  real on it.

## Why Cilium is installed separately

AKS offers a managed Cilium, but it hides or charges extra for much of what CKNE and CKS cover. This cluster
uses AKS's "bring your own CNI" mode instead and installs the open-source version, the same as locally.
Microsoft supports the cluster but not the CNI in this mode.

## Exercises that do not run here

Azure runs the control plane, so exercises on etcd, API server flags, the scheduler and the kubelet need the
local cluster, as do those for CoreDNS, egress gateways and Multus. `./lab list` shows each one's targets.

## Troubleshooting

**Quota errors.** New subscriptions have low limits. Check with
`az vm list-usage --location uksouth -o table`, then choose another size or region, or request more quota.

**`MissingSubscriptionRegistration`.** Run `az provider register -n Microsoft.ContainerService` and wait a few
minutes.

**Nodes stay `NotReady`.** Cilium did not install. Run `./lab up aks` again; it continues where it stopped.

**`SubscriptionDoesNotSupportZone`.** Azure tried an availability zone that your subscription is not enabled for. This
happened in `eastus2`, which has a fourth zone. Use another region, such as the default `uksouth`. If a failed attempt
leaves a cluster behind that Terraform does not know about, delete it with
`az aks delete -g rg-kubestronaut -n kubestronaut`, then run `./lab down aks`.

**The version is not available.** `az aks get-versions --location <region> -o table`, then set `K8S_MINOR`.

**The Terraform state is lost.** Delete the resource group by hand, which removes everything in it:
`az group delete -n rg-kubestronaut`.
