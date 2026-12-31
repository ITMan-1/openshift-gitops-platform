# Rules for the Argo CD applications of every environment (clusters/<env>).
package clusters

import rego.v1

apps := [d.contents | some d in input; d.contents.kind == "Application"]

repo := "https://github.com/ITMan-1/openshift-gitops-platform.git"

# Platform applications belong to the platform project, never to "default".
deny contains msg if {
	some app in apps
	app.spec.project != "platform"
	msg := sprintf("Application %q uses project %q instead of \"platform\"", [app.metadata.name, app.spec.project])
}

# ADR 0001: this repository is the only source. Change `repo` when you fork.
deny contains msg if {
	some app in apps
	app.spec.source.repoURL != repo
	msg := sprintf("Application %q reads %q: the only source is %s (ADR 0001)", [app.metadata.name, app.spec.source.repoURL, repo])
}

# ADR 0002: the order is explicit. An application without a wave syncs first.
deny contains msg if {
	some app in apps
	not object.get(app.metadata, "annotations", {})["argocd.argoproj.io/sync-wave"]
	msg := sprintf("Application %q has no sync wave (ADR 0002)", [app.metadata.name])
}

# The applications configure the cluster that runs Argo CD.
deny contains msg if {
	some app in apps
	app.spec.destination.server != "https://kubernetes.default.svc"
	msg := sprintf("Application %q targets %q", [app.metadata.name, app.spec.destination.server])
}
