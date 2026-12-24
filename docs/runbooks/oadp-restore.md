# Restore a namespace with OADP

1. List the available backups:
   ```bash
   oc get backups.velero.io -n openshift-adp
   ```
2. Create a Restore for the namespace you need:
   ```yaml
   apiVersion: velero.io/v1
   kind: Restore
   metadata:
     name: restore-team-payments
     namespace: openshift-adp
   spec:
     backupName: <backup-name>
     includedNamespaces:
       - team-payments
     restorePVs: true
   ```
3. Follow the progress:
   ```bash
   oc get restore restore-team-payments -n openshift-adp -o jsonpath='{.status.phase}'
   ```
4. Check the workloads, then let Argo CD resync the namespace configuration.
