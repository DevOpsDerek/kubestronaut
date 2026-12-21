#!/usr/bin/env bash
# One-time setup so that the 'aks' GitHub Actions workflow can manage the cluster.
# Creates, in your Azure subscription: a resource group, a storage account for Terraform state, and a
# managed identity that only this repo's main branch can use. Safe to run again. No passwords are stored.
set -euo pipefail

for t in az gh; do command -v "$t" >/dev/null || { echo "error: '$t' is not installed" >&2; exit 1; }; done
LOCATION=${LOCATION:-uksouth}
RG=rg-kubestronaut-ci
IDENTITY=kubestronaut-github

REPO=$(gh repo view --json nameWithOwner -q .nameWithOwner)
SUB=$(az account show --query id -o tsv)
TENANT=$(az account show --query tenantId -o tsv)
ME=$(az ad signed-in-user show --query id -o tsv)
# Storage account names are global, so derive a stable one.
ACCOUNT="kubestro$(printf '%s' "$SUB$REPO" | openssl dgst -sha256 | sed 's/.* //' | cut -c1-14)"

cat <<TXT
GitHub repo:         $REPO ($(gh repo view --json visibility -q .visibility))
Azure subscription:  $(az account show --query name -o tsv)

This will:
  - create resource group $RG with storage account $ACCOUNT and identity $IDENTITY
  - let workflows on the repo's main branch act as that identity
  - give that identity CONTRIBUTOR on the whole subscription (it has to create resource groups)
  - save the IDs in the repo's Actions secrets and variables

Anyone who can push to main in $REPO will then be able to create resources you pay for.
TXT
read -r -p "Continue? [y/N] " reply
[[ $reply == [yY] ]] || exit 1

for p in Microsoft.Storage Microsoft.ManagedIdentity Microsoft.ContainerService Microsoft.Consumption; do
  az provider register -n "$p" --wait
done
az group create -n "$RG" -l "$LOCATION" -o none
az storage account create -g "$RG" -n "$ACCOUNT" -l "$LOCATION" --sku Standard_LRS --min-tls-version TLS1_2 \
  --allow-blob-public-access false --allow-shared-key-access false -o none
az storage account blob-service-properties update -g "$RG" -n "$ACCOUNT" --enable-versioning true -o none
az storage container-rm create -g "$RG" --storage-account "$ACCOUNT" -n tfstate -o none

az identity create -g "$RG" -n "$IDENTITY" -l "$LOCATION" -o none
CLIENT=$(az identity show -g "$RG" -n "$IDENTITY" --query clientId -o tsv)
PRINCIPAL=$(az identity show -g "$RG" -n "$IDENTITY" --query principalId -o tsv)
az identity federated-credential create -g "$RG" --identity-name "$IDENTITY" -n github-main \
  --issuer https://token.actions.githubusercontent.com --audiences api://AzureADTokenExchange \
  --subject "repo:$REPO:ref:refs/heads/main" -o none

STORAGE_ID=$(az storage account show -g "$RG" -n "$ACCOUNT" --query id -o tsv)
az role assignment create --assignee-object-id "$PRINCIPAL" --assignee-principal-type ServicePrincipal \
  --role Contributor --scope "/subscriptions/$SUB" -o none
az role assignment create --assignee-object-id "$PRINCIPAL" --assignee-principal-type ServicePrincipal \
  --role "Storage Blob Data Contributor" --scope "$STORAGE_ID" -o none
az role assignment create --assignee-object-id "$ME" --assignee-principal-type User \
  --role "Storage Blob Data Contributor" --scope "$STORAGE_ID" -o none

gh secret set AZURE_CLIENT_ID --body "$CLIENT"
gh secret set AZURE_TENANT_ID --body "$TENANT"
gh secret set AZURE_SUBSCRIPTION_ID --body "$SUB"
gh variable set TF_STATE_ACCOUNT --body "$ACCOUNT"
gh variable set AKS_LOCATION --body "$LOCATION"

cat <<TXT

Done. To manage the same cluster from this machine, add this to lab.env:
  TF_STATE_ACCOUNT=$ACCOUNT

New permissions can take a few minutes to work. Then try the 'plan' action:
  gh workflow run aks -f action=plan
To delete the cluster every night at 23:00 UTC in case you forget:
  gh variable set AKS_NIGHTLY_DOWN --body true
TXT
