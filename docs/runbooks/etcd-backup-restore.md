# Back up and restore etcd

## Back up
Run on one control plane node, from a debug shell:

```bash
oc debug node/<control-plane-node>
chroot /host
/usr/local/bin/cluster-backup.sh /home/core/assets/backup
```

Copy the snapshot and the static pod resources out of the cluster, to storage that does not depend on the cluster.

## Restore
Restoring etcd is a disaster-recovery procedure that stops the control plane. Follow the official *Restoring to a previous cluster state* procedure for your OpenShift version, step by step, and practise it on a test cluster first.

After a restore, Argo CD resyncs the platform configuration from Git.
