# ADR 0004: No automated sync in production

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
Automated sync is ideal for dev and staging, but a bad merge would reach production within minutes.

## Decision
Applications in `clusters/prod` have no automated sync policy. A platform owner reviews the diff in Argo CD and syncs during a change window, after checking that the latest backup succeeded.

## Consequences
- Production changes are deliberate and timed.
- Drift is still visible as *OutOfSync* in Argo CD, and must be resolved by syncing or reverting in Git.
