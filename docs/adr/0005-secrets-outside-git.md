# ADR 0005: Secrets stay outside Git

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
Identity providers, backups and integrations need credentials. Committing them, even encrypted with a shared key, makes rotation and access control hard.

## Decision
Manifests only reference Secrets by name (`ldap-bind-password`, `htpasswd-break-glass`, `cloud-credentials`). The Secrets themselves are created by a secret manager such as External Secrets Operator with Vault or a cloud secret store.

## Consequences
- The repository can be public or widely shared.
- Secret rotation does not require a commit.
- The secret manager becomes a platform dependency and must be installed before the components that need it.
