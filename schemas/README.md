# Schemas of the OpenShift types

`kubeconform` checks every resource of this repository against a schema. Kubernetes types come from its default catalog, Argo CD and Velero types from the community CRD catalog. The types below are in neither, so their schemas are generated from the upstream CRDs and kept here. Without them these resources would not be checked at all.

| Type | Used in | Generated from |
|---|---|---|
| `OAuth` (config.openshift.io/v1) | `platform/oauth` | openshift/api |
| `Group` (user.openshift.io/v1) | `platform/rbac` | openshift/api (OpenAPI definition) |
| `AlertingRule` (monitoring.openshift.io/v1) | `platform/monitoring` | openshift/api |
| `ClusterLogForwarder` (observability.openshift.io/v1) | `platform/logging` | openshift/cluster-logging-operator |
| `DataProtectionApplication` (oadp.openshift.io/v1alpha1) | `platform/oadp` | openshift/oadp-operator |
| `SecurityPolicy` (config.stackrox.io/v1alpha1) | `platform/security` | stackrox/stackrox |

The branch of each source is recorded in [`VERSIONS`](VERSIONS). Set them to the versions your clusters run.

## Update

```bash
LOGGING_REF=release-6.3 make schemas   # or edit the defaults in hack/update-schemas.sh
git diff --stat schemas/
make validate
```

Do not edit the JSON files by hand: the next run of `make schemas` overwrites them.
