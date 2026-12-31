# Tenant guardrails, checked on the rendered output of tenants/overlays/<env>.
# Each rule names the decision it protects (docs/adr).
package tenants

import rego.v1

docs := [d.contents | some d in input]

namespaces := [d | some d in docs; d.kind == "Namespace"]

in_namespace(kind, ns) := [d |
	some d in docs
	d.kind == kind
	d.metadata.namespace == ns
]

# The tenants folder creates namespaces and their guardrails, nothing else.
allowed_kinds := {"Namespace", "ResourceQuota", "LimitRange", "NetworkPolicy", "RoleBinding"}

deny contains msg if {
	some d in docs
	not d.kind in allowed_kinds
	msg := sprintf("%s %q: tenants may only contain %v", [d.kind, d.metadata.name, allowed_kinds])
}

# The ACS policies in platform/security select tenants by namespace name.
deny contains msg if {
	some ns in namespaces
	not startswith(ns.metadata.name, "team-")
	msg := sprintf("namespace %q: tenant namespaces are named team-*", [ns.metadata.name])
}

# Tenant label: used by policies and reports. Backup label: selected by the OADP schedule.
required_labels := {
	"platform.example.com/tenant": "true",
	"platform.example.com/backup": "true",
}

deny contains msg if {
	some ns in namespaces
	some key, value in required_labels
	object.get(object.get(ns.metadata, "labels", {}), key, "") != value
	msg := sprintf("namespace %q: label %s must be %q", [ns.metadata.name, key, value])
}

# Every tenant has a quota and default limits.
deny contains msg if {
	some ns in namespaces
	some kind in {"ResourceQuota", "LimitRange"}
	count(in_namespace(kind, ns.metadata.name)) == 0
	msg := sprintf("namespace %q has no %s", [ns.metadata.name, kind])
}

deny contains msg if {
	some d in docs
	d.kind == "ResourceQuota"
	some key in {"requests.cpu", "requests.memory", "limits.cpu", "limits.memory"}
	not d.spec.hard[key]
	msg := sprintf("ResourceQuota in %q does not limit %s", [d.metadata.namespace, key])
}

# Tenants do not get public load balancers: traffic enters through the router.
deny contains msg if {
	some d in docs
	d.kind == "ResourceQuota"
	object.get(d.spec.hard, "services.loadbalancers", "") != "0"
	msg := sprintf("ResourceQuota in %q must set services.loadbalancers to \"0\"", [d.metadata.namespace])
}

# ADR 0003: ingress is denied by default in every tenant namespace.
is_default_deny_ingress(policy) if {
	policy.spec.podSelector == {}
	"Ingress" in policy.spec.policyTypes
	count(object.get(policy.spec, "ingress", [])) == 0
}

deny contains msg if {
	some ns in namespaces
	count([p | some p in in_namespace("NetworkPolicy", ns.metadata.name); is_default_deny_ingress(p)]) == 0
	msg := sprintf("namespace %q has no default-deny ingress NetworkPolicy (ADR 0003)", [ns.metadata.name])
}

# A policy that allows ingress from every namespace cancels the default deny.
deny contains msg if {
	some d in docs
	d.kind == "NetworkPolicy"
	some rule in object.get(d.spec, "ingress", [])
	some peer in object.get(rule, "from", [])
	peer.namespaceSelector == {}
	msg := sprintf("NetworkPolicy %s/%s allows ingress from every namespace (ADR 0003)", [d.metadata.namespace, d.metadata.name])
}

deny contains msg if {
	some d in docs
	d.kind == "NetworkPolicy"
	some rule in object.get(d.spec, "ingress", [])
	not rule.from
	msg := sprintf("NetworkPolicy %s/%s has an ingress rule without \"from\": it allows every source (ADR 0003)", [d.metadata.namespace, d.metadata.name])
}

# Access is given to groups, with the built-in project roles only.
allowed_roles := {"admin", "edit", "view"}

deny contains msg if {
	some d in docs
	d.kind == "RoleBinding"
	not d.roleRef.name in allowed_roles
	msg := sprintf("RoleBinding %s/%s grants %q: tenants get %v only", [d.metadata.namespace, d.metadata.name, d.roleRef.name, allowed_roles])
}

deny contains msg if {
	some d in docs
	d.kind == "RoleBinding"
	some subject in d.subjects
	subject.kind != "Group"
	msg := sprintf("RoleBinding %s/%s binds a %s: bind groups, not users or service accounts", [d.metadata.namespace, d.metadata.name, subject.kind])
}
