# Security policy

## Reporting a vulnerability

Please **do not open a public issue** for a security problem. Use GitHub's private reporting instead:
**Security** tab, then **Report a vulnerability** (or [this link](../../security/advisories/new)). You will get
a reply within a week.

Examples of what to report:

- a script that could leak credentials, kubeconfigs or Terraform state
- a GitHub Actions workflow that untrusted pull requests could use to reach secrets or Azure
- a default that exposes a lab cluster to the network when it should not

## Scope

The lab clusters are deliberately weakened during some exercises, such as kubelet, API server and RBAC labs.
That is intended, provided `./lab reset <id>` restores the cluster and the local cluster is not reachable from
other machines. Run the labs only on clusters you own.

## Supported versions

Only the latest commit on `main` is supported.
