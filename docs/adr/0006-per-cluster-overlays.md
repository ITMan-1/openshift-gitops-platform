# ADR 0006: Per-cluster values live in overlays, only where they must differ

- **Status:** Accepted
- **Date:** 2026-12-31

## Context
The three environments read the same `platform/` folders. That is the point: staging is only a useful rehearsal if it runs the configuration production will get. One value cannot be shared, though: the backup location. Velero imports every backup it finds in its location, so with the same bucket and prefix one cluster would list, restore and expire the backups of another.

## Decision
A platform component gets a `base/` and `overlays/<env>/` only when a value must differ per cluster. Today that is `platform/oadp`, where each overlay sets the prefix of the backup location. The other components stay single folders shared by every environment.

## Consequences
- A difference between environments is always a small, reviewable patch in an overlay.
- `make paths` fails if an environment points at the overlay of another one.
- A component that later needs a per-cluster value (for example monitoring storage) is moved to the same layout in one pull request.
