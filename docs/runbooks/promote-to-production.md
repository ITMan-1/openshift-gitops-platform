# Promote a change to production

1. Confirm the change has been synced and healthy in **staging** for at least one business day.
2. Check that the last OADP backup and the last etcd backup succeeded.
3. In the Argo CD console, open each `prod-*` application that is *OutOfSync* and review the diff.
4. Sync in the order of the sync waves (lowest first).
5. Watch the platform alerts and the health of the synced applications for 30 minutes.
6. If something goes wrong: `git revert` the change, merge, and sync again.
