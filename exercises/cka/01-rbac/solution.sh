# shellcheck shell=bash
kubectl -n cka-01 create serviceaccount deployer
kubectl -n cka-01 create role deployer --verb=get,list,create,update --resource=deployments.apps
kubectl -n cka-01 create rolebinding deployer --role=deployer --serviceaccount=cka-01:deployer
