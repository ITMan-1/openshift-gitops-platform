package clusters_test

import rego.v1

import data.clusters
import data.nonproduction
import data.production

app := {"kind": "Application", "metadata": {"name": "dev-platform-rbac", "annotations": {"argocd.argoproj.io/sync-wave": "1"}}, "spec": {
	"project": "platform",
	"source": {"repoURL": "https://github.com/ITMan-1/openshift-gitops-platform.git", "path": "platform/rbac"},
	"destination": {"server": "https://kubernetes.default.svc"},
	"syncPolicy": {"automated": {"prune": true, "selfHeal": true}},
}}

wrap(document) := [{"path": "test", "contents": document}]

change(path, value) := json.patch(app, [{"op": "replace", "path": path, "value": value}])

test_good_application_passes if {
	count(clusters.deny) == 0 with input as wrap(app)
	count(nonproduction.deny) == 0 with input as wrap(app)
}

test_other_kinds_are_ignored if count(clusters.deny) == 0 with input as wrap({"kind": "AppProject", "metadata": {"name": "platform"}})

test_default_project if count(clusters.deny) == 1 with input as wrap(change("/spec/project", "default"))

test_foreign_repository if count(clusters.deny) == 1 with input as wrap(change("/spec/source/repoURL", "https://example.com/other.git"))

test_no_sync_wave if count(clusters.deny) == 1 with input as wrap(json.remove(app, ["/metadata/annotations"]))

test_remote_cluster if count(clusters.deny) == 1 with input as wrap(change("/spec/destination/server", "https://api.other:6443"))

test_nonproduction_without_self_heal if count(nonproduction.deny) == 1 with input as wrap(change("/spec/syncPolicy/automated/selfHeal", false))

test_nonproduction_without_automation if count(nonproduction.deny) == 2 with input as wrap(json.remove(app, ["/spec/syncPolicy"]))

test_production_rejects_automated_sync if count(production.deny) == 1 with input as wrap(app)

test_production_rejects_empty_automated_block if count(production.deny) == 1 with input as wrap(change("/spec/syncPolicy", {"automated": {}}))

test_production_accepts_manual_sync if {
	count(production.deny) == 0 with input as wrap(json.remove(app, ["/spec/syncPolicy"]))
	count(production.deny) == 0 with input as wrap(change("/spec/syncPolicy", {"syncOptions": ["ServerSideApply=true"]}))
}
