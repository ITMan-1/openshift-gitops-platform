# Every check that CI runs. `make` runs them all; see the README for the tools needed.
KUSTOMIZATIONS := $(shell find bootstrap clusters platform tenants/overlays -name kustomization.yaml -exec dirname {} \; | sort)

# Schemas, in this order: Kubernetes, the OpenShift types vendored in schemas/
# (see hack/update-schemas.sh), then the community CRD catalog (Argo CD, Velero).
SCHEMAS := -schema-location default \
	-schema-location 'schemas/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json' \
	-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'
KUBECONFORM := kubeconform -strict -summary $(SCHEMAS)
CONFTEST := conftest test --policy policy --combine --no-color

.PHONY: all lint validate policy paths links schemas
all: lint validate policy paths links

lint:
	yamllint -s .

# Render every kustomization and check every resource against its schema.
# Strict: an unknown field is an error, and so is a resource without a schema.
validate:
	@set -e; for d in $(KUSTOMIZATIONS); do \
	  echo "==> $$d"; \
	  kustomize build $$d | $(KUBECONFORM) -; \
	done
	@echo "==> bootstrap/root-app-*.yaml"
	@$(KUBECONFORM) bootstrap/root-app-*.yaml

# The design decisions in docs/adr, as tests: first the unit tests of the rules,
# then the rules on what each environment really renders.
policy:
	conftest verify --policy policy --no-color
	@set -e; for env in dev staging prod; do \
	  echo "==> tenants/overlays/$$env"; \
	  kustomize build tenants/overlays/$$env | $(CONFTEST) --namespace tenants -; \
	done
	@set -e; for env in dev staging; do \
	  echo "==> clusters/$$env"; \
	  kustomize build clusters/$$env | $(CONFTEST) --namespace clusters --namespace nonproduction -; \
	done
	@echo "==> clusters/prod"
	@kustomize build clusters/prod | $(CONFTEST) --namespace clusters --namespace production -
	@echo "==> bootstrap/root-app-*.yaml"
	@$(CONFTEST) --namespace production bootstrap/root-app-prod.yaml
	@$(CONFTEST) --namespace nonproduction bootstrap/root-app-dev.yaml bootstrap/root-app-staging.yaml

# Every Argo CD application points at a folder that exists.
paths:
	python3 hack/check-app-paths.py

# Every relative link and image in the documentation resolves.
links:
	python3 hack/check-links.py

# Regenerate schemas/ from the upstream CRDs (needs network).
schemas:
	hack/update-schemas.sh
