# ADR 0003: Default-deny network policies for every tenant

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
By default, every pod in OpenShift can receive traffic from every other namespace. One compromised workload can reach all others.

## Decision
The `tenant-guardrails` Kustomize component adds a default-deny ingress policy to every tenant namespace, then allows traffic from the same namespace, the OpenShift router and cluster monitoring.

## Consequences
- Tenants are isolated from each other without extra work.
- Cross-namespace traffic must be requested and added as an explicit policy, which is reviewed like any other change.
