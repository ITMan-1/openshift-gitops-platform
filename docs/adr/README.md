# Architecture decision records

Short records of the important choices in this platform: the context, the decision and its consequences.

| # | Decision |
|---|---|
| [0001](0001-gitops-with-argocd.md) | OpenShift GitOps (Argo CD) as the only delivery path |
| [0002](0002-app-of-apps-per-environment.md) | One app of apps per environment |
| [0003](0003-default-deny-network-policies.md) | Default-deny network policies for every tenant |
| [0004](0004-no-auto-sync-in-production.md) | No automated sync in production |
| [0005](0005-secrets-outside-git.md) | Secrets stay outside Git |
| [0006](0006-per-cluster-overlays.md) | Per-cluster values live in overlays, only where they must differ |
| [0007](0007-decisions-enforced-by-tests.md) | The design decisions are enforced by tests |
