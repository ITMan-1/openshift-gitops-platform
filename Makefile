# Render every kustomization and validate the output against Kubernetes schemas.
# CRDs (Argo CD, OpenShift, OADP, ACS...) are checked with the community CRD catalog.
KUSTOMIZATIONS := $(shell find bootstrap clusters platform tenants/overlays -name kustomization.yaml -exec dirname {} \;)
SCHEMAS := -schema-location default \
	-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'

.PHONY: validate lint
validate:
	@set -e; for d in $(KUSTOMIZATIONS); do \
	  echo "==> $$d"; \
	  kustomize build $$d | kubeconform -summary -ignore-missing-schemas $(SCHEMAS) -; \
	done

lint:
	yamllint -s .
