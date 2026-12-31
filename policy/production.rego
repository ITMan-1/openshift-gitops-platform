# ADR 0004: nothing reaches production without a person syncing it.
package production

import rego.v1

apps := [d.contents | some d in input; d.contents.kind == "Application"]

deny contains msg if {
	some app in apps
	"automated" in object.keys(object.get(app.spec, "syncPolicy", {}))
	msg := sprintf("Application %q has automated sync: production is synced by hand (ADR 0004)", [app.metadata.name])
}
