#!/usr/bin/env bash
# Regenerate schemas/ from the upstream CRDs of the products this repository configures.
# Bump a version below, run `make schemas`, review the diff, commit.
#
# Why vendored: the public CRD catalog has no schema for these OpenShift types, so
# kubeconform used to skip them. With the schemas in Git, every resource is checked
# and the check needs no network.
set -euo pipefail

OPENSHIFT_API_REF="${OPENSHIFT_API_REF:-release-4.22}"   # OAuth, Group, AlertingRule
LOGGING_REF="${LOGGING_REF:-release-6.3}"               # ClusterLogForwarder
OADP_REF="${OADP_REF:-oadp-1.5}"                        # DataProtectionApplication
ACS_REF="${ACS_REF:-release-4.9}"                       # SecurityPolicy

cd "$(dirname "$0")/.."
OUT="schemas"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fetch() { # <owner/repo> <ref> <path>
  local dest
  dest="$WORK/$(basename "$3")"
  curl -fsSL --retry 3 -o "$dest" "https://raw.githubusercontent.com/$1/$2/$3"
  echo "$dest"
}

rm -rf "${OUT:?}"/*/
echo "Generating $OUT/"
python3 hack/crd2schema.py crd "$(fetch openshift/api "$OPENSHIFT_API_REF" \
  config/v1/zz_generated.crd-manifests/0000_10_config-operator_01_oauths.crd.yaml)" "$OUT"
python3 hack/crd2schema.py crd "$(fetch openshift/api "$OPENSHIFT_API_REF" \
  monitoring/v1/zz_generated.crd-manifests/0000_50_monitoring_01_alertingrules.crd.yaml)" "$OUT"
python3 hack/crd2schema.py def "$(fetch openshift/api "$OPENSHIFT_API_REF" openapi/openapi.json)" \
  com.github.openshift.api.user.v1.Group user.openshift.io Group v1 "$OUT"
python3 hack/crd2schema.py crd "$(fetch openshift/cluster-logging-operator "$LOGGING_REF" \
  config/crd/bases/observability.openshift.io_clusterlogforwarders.yaml)" "$OUT"
python3 hack/crd2schema.py crd "$(fetch openshift/oadp-operator "$OADP_REF" \
  config/crd/bases/oadp.openshift.io_dataprotectionapplications.yaml)" "$OUT"
python3 hack/crd2schema.py crd "$(fetch stackrox/stackrox "$ACS_REF" \
  config-controller/config/crd/bases/config.stackrox.io_securitypolicies.yaml)" "$OUT"

cat > "$OUT/VERSIONS" <<VERSIONS
# Written by hack/update-schemas.sh. Do not edit by hand.
openshift/api                      $OPENSHIFT_API_REF
openshift/cluster-logging-operator $LOGGING_REF
openshift/oadp-operator            $OADP_REF
stackrox/stackrox                  $ACS_REF
VERSIONS
echo "Done."
