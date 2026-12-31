# ADR 0002: One app of apps per environment

- **Status:** Accepted
- **Date:** 2026-12-24

## Context
Each cluster needs the same platform components, applied in a safe order, with environment-specific values.

## Decision
Each environment has a folder in `clusters/` with one Argo CD Application per component. A single root application points to that folder. Sync waves order the components (identity before monitoring, operators before their configuration, platform before tenants).

## Consequences
- Adding a component to an environment is one file.
- The order is explicit and visible in Git.
- Environment differences are limited to the `clusters/<env>` folder, the tenant overlays and the overlays of the few platform components whose values must differ per cluster ([ADR 0006](0006-per-cluster-overlays.md)).
