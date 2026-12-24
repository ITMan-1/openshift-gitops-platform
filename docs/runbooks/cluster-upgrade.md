# Upgrade the cluster

Detailed guide: [Updating OpenShift step by step](https://www.ismailaitzaid.com/en/blog/openshift-upgrade-4-22-to-openshift-5).

## Before
- [ ] Read the release notes and the update path for your channel (`oc adm upgrade`)
- [ ] All cluster operators are `Available=True`, `Degraded=False` (`oc get co`)
- [ ] No pending certificate signing requests (`oc get csr`)
- [ ] Recent etcd backup ([runbook](etcd-backup-restore.md)) and OADP backups
- [ ] Operators installed through OLM support the target version
- [ ] PodDisruptionBudgets allow nodes to drain

## During
- Start the update in a change window and follow `oc adm upgrade` and `oc get co`.
- Pause worker MachineConfigPools if you want to update control plane and workers separately.

## After
- [ ] All cluster operators healthy, all nodes `Ready`
- [ ] Argo CD applications `Synced` and `Healthy`
- [ ] Platform alerts quiet for 30 minutes
