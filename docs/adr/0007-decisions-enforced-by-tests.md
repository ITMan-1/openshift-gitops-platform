# ADR 0007: The design decisions are enforced by tests

- **Status:** Accepted
- **Date:** 2026-12-31

## Context
A decision record that nothing checks is forgotten in the next urgent pull request. Schema validation was also weaker than it looked: the public CRD catalog has no schema for `OAuth`, `Group`, `ClusterLogForwarder`, `DataProtectionApplication` or the ACS `SecurityPolicy`, so those resources were skipped, and a misspelled field in any of them would have reached a cluster.

## Decision
- The schemas of those OpenShift types are generated from the upstream CRDs by `hack/update-schemas.sh` and kept in `schemas/`. Validation is strict and a resource without a schema is an error.
- The decisions are written as policy rules in `policy/` and run on what each environment renders: tenants always get quota, limits and default-deny ingress (ADR 0003), production applications never sync automatically (ADR 0004), every application has a sync wave (ADR 0002) and reads this repository (ADR 0001).
- Each rule has unit tests with a failing example, so a rule cannot silently stop working.

## Consequences
- A pull request that weakens a guardrail fails with the name of the decision it breaks.
- Changing a decision means changing its rule in the same pull request, which makes the change visible to the reviewer.
- The schemas must be regenerated when a product is upgraded (`make schemas`). The versions in use are listed in `schemas/VERSIONS`.
