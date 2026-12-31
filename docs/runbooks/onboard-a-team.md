# Onboard a new team

1. Copy `tenants/teams/team-web` to `tenants/teams/<team-name>`.
2. Update the namespace name, description and the group names in `rolebindings.yaml`. The namespace name starts with `team-`: the security policies select tenants by that name.
3. Add `- ../../teams/<team-name>` to the three overlays in `tenants/overlays/`.
4. Open a pull request. CI renders the new namespace and tests that it has its quota, limits and default-deny network policy (`make policy` runs the same tests on your machine).
5. After merge, Argo CD creates the namespace in dev and staging. Sync prod during the next change window.
6. Ask the identity team to create the `<team-name>-developers` and `<team-name>-leads` groups (or sync them from LDAP).

Checklist for the team:
- [ ] Images use a version tag or a digest, never `:latest`
- [ ] Services that must be reachable from another namespace are documented, so a network policy can be added
- [ ] Persistent data is in namespaces labelled for backup
