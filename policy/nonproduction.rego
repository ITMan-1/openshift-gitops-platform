# dev and staging follow Git on their own and revert manual changes.
package nonproduction

import rego.v1

apps := [d.contents | some d in input; d.contents.kind == "Application"]

deny contains msg if {
	some app in apps
	some setting in {"prune", "selfHeal"}
	object.get(object.get(object.get(app.spec, "syncPolicy", {}), "automated", {}), setting, false) != true
	msg := sprintf("Application %q must set syncPolicy.automated.%s to true", [app.metadata.name, setting])
}
