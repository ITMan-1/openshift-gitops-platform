# Architecture

![Platform architecture](diagrams/platform-architecture.png)

## Goals

- **One source of truth.** The state of every cluster can be read in Git.
- **Safe by default.** New tenants start with quotas, limits and default-deny networking.
- **Reviewable changes.** Every change goes through a pull request and CI.
- **Recoverable.** Configuration is rebuilt from Git; workloads and volumes are restored with OADP.

## Components

| Layer | Component | Role |
|---|---|---|
| Delivery | Red Hat OpenShift GitOps (Argo CD) | Syncs Git to the clusters, detects and reverts drift |
| Identity | OAuth with LDAP, HTPasswd break-glass | Authentication; groups drive authorization |
| Access | RBAC (groups, cluster roles, role bindings) | Least privilege for platform and tenant teams |
| Observability | Cluster monitoring, user workload monitoring, Loki | Metrics, alerts and logs for platform and tenants |
| Backup | OADP (Velero) with Kopia | Namespace and volume backups to S3-compatible storage |
| Security | Red Hat Advanced Cluster Security | Deploy-time and runtime policies as code |
| Tenancy | Kustomize component `tenant-guardrails` | Quota, LimitRange, NetworkPolicies per namespace |

## Environments

| | dev | staging | prod |
|---|---|---|---|
| Sync | automated, prune, self-heal | automated, prune, self-heal | **manual**, reviewed |
| Tenant quota (requests CPU / memory) | 2 / 4Gi | 4 / 8Gi | 8 / 16Gi |
| Purpose | fast feedback | production-like tests | business workloads |

## Sync order

Argo CD sync waves apply the platform in a safe order:

| Wave | What |
|---|---|
| 0 | AppProject `platform` |
| 1 | OAuth and RBAC |
| 2 | Monitoring |
| 3 | Logging, OADP, ACS policies (their operators must be installed first) |
| 4 | Tenants |

## Security model

- Projects can only be created through Git: the `self-provisioner` binding is emptied.
- Teams get `edit` (developers) or `admin` (leads) in their own namespaces only.
- Ingress is denied by default; the router and monitoring are allowed explicitly.
- ACS blocks `:latest` images and privileged containers in tenant namespaces.
- Secrets are created by a secret manager, never committed (see [ADR 0005](adr/0005-secrets-outside-git.md)).

## What you must adapt

- `repoURL` in `bootstrap/` and `clusters/` (your fork).
- LDAP URL, bind DN and CA in `platform/oauth`.
- Bucket, region and credentials in `platform/oadp`.
- Storage sizes in `platform/monitoring`.
- Group names in `platform/rbac` and `tenants/teams`.
- Install the OpenShift Logging, Loki, OADP and ACS operators before their waves sync.
