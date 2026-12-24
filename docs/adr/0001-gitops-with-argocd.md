# ADR 0001: OpenShift GitOps (Argo CD) as the only delivery path

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
Changes made with `oc apply`, the web console or scripts are invisible, hard to review and easy to forget. After an incident, the real configuration of a cluster drifts from any documentation.

## Decision
All platform and tenant configuration is delivered by Red Hat OpenShift GitOps from this repository. Manual changes are reverted by self-heal. The Argo CD application controller gets the rights it needs to manage cluster configuration through `bootstrap/argocd-rbac`.

## Consequences
- Every change is reviewed and traceable to a commit.
- A cluster can be rebuilt from Git.
- The Argo CD controller is powerful: restrict who can change this repository and who can sync in production. In a hardened setup, replace `cluster-admin` with a dedicated cluster role listing only the resource types in `platform/`.
