<p align="center">
  <img src="docs/diagrams/platform-architecture.png" alt="OpenShift GitOps platform reference architecture" width="100%">
</p>

<h1 align="center">OpenShift GitOps Platform</h1>

<p align="center">
  <b>A production-style reference for running Red Hat OpenShift platforms entirely from Git.</b><br>
  Platform configuration, multi-tenant guardrails and day-2 operations, delivered by OpenShift GitOps (Argo CD).
</p>

<p align="center">
  <a href="https://github.com/ITMan-1/openshift-gitops-platform/actions/workflows/validate.yml"><img src="https://github.com/ITMan-1/openshift-gitops-platform/actions/workflows/validate.yml/badge.svg" alt="validate"></a>
  <img src="https://img.shields.io/badge/OpenShift-4.x-EE0000?logo=redhatopenshift&logoColor=white" alt="OpenShift 4.x">
  <img src="https://img.shields.io/badge/Argo%20CD-OpenShift%20GitOps-EF7B4D?logo=argo&logoColor=white" alt="Argo CD">
  <img src="https://img.shields.io/badge/Kustomize-v5-326CE5" alt="Kustomize">
  <img src="https://img.shields.io/badge/license-MIT-18181b" alt="MIT">
</p>

<p align="center">
  <a href="docs/OpenShift_GitOps_Platform_Reference_Architecture.pdf"><b>📄 Reference architecture (PDF)</b></a> ·
  <a href="docs/architecture.md">Architecture</a> ·
  <a href="docs/adr">Decisions</a> ·
  <a href="docs/runbooks">Runbooks</a>
</p>

---

## Why this repository

Most OpenShift clusters drift: someone runs `oc apply` during an incident, a namespace is created by hand, a quota is forgotten. After a few months nobody knows the real state of production.

This repository shows the approach I use as a platform architect: **Git is the only way to change a cluster**. Every change is reviewed, validated by CI and synced by Argo CD, and any manual drift is reverted automatically.

## What it covers

| Area | What is in Git | Where |
|---|---|---|
| **Bootstrap** | OpenShift GitOps operator, Argo CD RBAC, one root app per environment | [`bootstrap/`](bootstrap) |
| **Environments** | dev, staging and prod as *app of apps* with sync waves | [`clusters/`](clusters) |
| **Identity** | LDAP and break-glass HTPasswd identity providers | [`platform/oauth`](platform/oauth) |
| **Access** | Groups, cluster roles, self-provisioning disabled | [`platform/rbac`](platform/rbac) |
| **Observability** | Persistent Prometheus, user workload monitoring, golden-signal alerts as supported `AlertingRule` objects, log forwarding to Loki | [`platform/monitoring`](platform/monitoring) · [`platform/logging`](platform/logging) |
| **Backup** | OADP (Velero) with nightly schedules for labelled namespaces, one backup location per cluster | [`platform/oadp`](platform/oadp) |
| **Security** | Red Hat Advanced Cluster Security policies as code | [`platform/security`](platform/security) |
| **Tenants** | Namespaces with quota, limits, default-deny network policies and team RBAC | [`tenants/`](tenants) |
| **Quality** | Every resource checked against its schema, the design decisions enforced as policy tests, application paths and links checked, on every pull request | [`Makefile`](Makefile) · [`policy/`](policy) · [`.github/workflows`](.github/workflows) |

## Repository layout

```text
.
├── bootstrap/                 # applied once by hand, then Git takes over
│   ├── openshift-gitops-operator/
│   ├── argocd-rbac/
│   └── root-app-{dev,staging,prod}.yaml
├── clusters/                  # one folder per environment (app of apps)
│   ├── dev/  staging/  prod/
├── platform/                  # cluster-scoped configuration
│   ├── oauth/  rbac/  monitoring/  logging/  security/
│   └── oadp/base/  oadp/overlays/{dev,staging,prod}/   # one backup location per cluster
├── tenants/
│   ├── components/tenant-guardrails/   # quota, limits, network policies
│   ├── teams/team-payments/  team-web/
│   └── overlays/{dev,staging,prod}/    # per-environment sizing
├── policy/                    # the design decisions as tests (Rego, run by conftest)
├── schemas/                   # schemas of the OpenShift types, generated from the upstream CRDs
├── hack/                      # schema generator, path and link checks
└── docs/
    ├── architecture.md
    ├── adr/                   # architecture decision records
    ├── runbooks/              # day-2 procedures
    └── OpenShift_GitOps_Platform_Reference_Architecture.pdf
```

## How a change reaches production

<p align="center"><img src="docs/diagrams/change-flow.png" alt="Change flow from pull request to production" width="100%"></p>

1. An engineer opens a pull request.
2. CI lints the YAML, renders every kustomization, checks every resource against its schema and tests the result against the design decisions.
3. A platform owner reviews and merges.
4. Argo CD syncs **dev** and **staging** automatically and self-heals any drift.
5. **Production** has no automated sync: the diff is reviewed in Argo CD and synced in a change window, after a backup. Rollback is a `git revert`.

## Multi-tenancy by default

<p align="center"><img src="docs/diagrams/tenant-guardrails.png" alt="Tenant guardrails" width="100%"></p>

A new team is a folder in [`tenants/teams/`](tenants/teams): a namespace, two role bindings and one line that pulls in the [`tenant-guardrails`](tenants/components/tenant-guardrails) component. Every tenant gets the same quota, limits and default-deny network policies, sized per environment by the overlays.

## Quick start

> Use a lab or test cluster. Read [`docs/architecture.md`](docs/architecture.md) before pointing this at a real cluster.

```bash
# 1. Fork the repository and replace the repoURL in bootstrap/, clusters/ and policy/clusters.rego with your fork.

# 2. Install OpenShift GitOps (the Subscription uses Manual approval: approve the InstallPlan)
oc apply -k bootstrap/openshift-gitops-operator
oc get installplan -n openshift-gitops-operator

# 3. Let Argo CD manage cluster configuration
oc apply -k bootstrap/argocd-rbac

# 4. Create the root application for this cluster
oc apply -f bootstrap/root-app-dev.yaml

# 5. Watch everything sync in the Argo CD console
oc get applications -n openshift-gitops
```

Secrets (LDAP bind password, HTPasswd file, S3 credentials) are **never stored in Git**. Create them with your secret manager, for example External Secrets Operator, Sealed Secrets or HashiCorp Vault.

## Validate locally

```bash
make            # everything below, as in CI
make lint       # yamllint
make validate   # kustomize build + kubeconform -strict: every resource, nothing skipped
make policy     # the design decisions as tests (conftest)
make paths      # every Argo CD application points at a folder that exists
make links      # every relative link in the documentation resolves
```

You need `yamllint`, `kustomize`, `kubeconform`, `conftest` and Python 3 with PyYAML. The versions CI uses are pinned in [`.github/workflows/validate.yml`](.github/workflows/validate.yml).

| Check | A mistake it stops |
|---|---|
| Strict schemas, including the OpenShift types in [`schemas/`](schemas) | A misspelled field in an `OAuth`, `ClusterLogForwarder`, `DataProtectionApplication` or ACS policy, which a cluster would silently ignore or reject at sync time |
| [`policy/tenants.rego`](policy/tenants.rego) | A tenant without quota, limits or default-deny ingress, a binding to `cluster-admin` or to a single user |
| [`policy/production.rego`](policy/production.rego) | Automated sync switched on in production |
| [`hack/check-app-paths.py`](hack/check-app-paths.py) | An application that points at a missing folder, or production reading the overlay of another environment |

## Design decisions

| # | Decision |
|---|---|
| [0001](docs/adr/0001-gitops-with-argocd.md) | OpenShift GitOps (Argo CD) as the only delivery path |
| [0002](docs/adr/0002-app-of-apps-per-environment.md) | One app of apps per environment, ordered by sync waves |
| [0003](docs/adr/0003-default-deny-network-policies.md) | Default-deny network policies for every tenant |
| [0004](docs/adr/0004-no-auto-sync-in-production.md) | No automated sync in production |
| [0005](docs/adr/0005-secrets-outside-git.md) | Secrets stay outside Git |
| [0006](docs/adr/0006-per-cluster-overlays.md) | Per-cluster values live in overlays, only where they must differ |
| [0007](docs/adr/0007-decisions-enforced-by-tests.md) | The design decisions are enforced by tests |

## About the author

**Ismail Ait Zaid**, Red Hat Certified Architect (RHCA) and Cloud & Platform Architect. I design, automate and secure OpenShift and Kubernetes platforms for large organizations, and I train the teams who run them.

[Website](https://www.ismailaitzaid.com/en/) · [LinkedIn](https://www.linkedin.com/in/ismail-ait-zaid) · [EX280 exam guide](https://www.ismailaitzaid.com/en/blog/ex280-openshift-exam-guide) · [OpenShift upgrade guide](https://www.ismailaitzaid.com/en/blog/openshift-upgrade-4-22-to-openshift-5)

This is an independent reference written from scratch. It contains no client code or client data, and it is not affiliated with or endorsed by Red Hat. Example values (domains, buckets, groups) must be replaced with your own.
