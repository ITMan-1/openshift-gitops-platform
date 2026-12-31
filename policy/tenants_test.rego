package tenants_test

import rego.v1

import data.tenants

ns(name) := {"apiVersion": "v1", "kind": "Namespace", "metadata": {
	"name": name,
	"labels": {"platform.example.com/tenant": "true", "platform.example.com/backup": "true"},
}}

quota(namespace) := {"kind": "ResourceQuota", "metadata": {"name": "tenant-quota", "namespace": namespace}, "spec": {"hard": {
	"requests.cpu": "2", "requests.memory": "4Gi", "limits.cpu": "4", "limits.memory": "8Gi",
	"services.loadbalancers": "0",
}}}

limits(namespace) := {"kind": "LimitRange", "metadata": {"name": "tenant-defaults", "namespace": namespace}, "spec": {}}

deny_all(namespace) := {"kind": "NetworkPolicy", "metadata": {"name": "default-deny-ingress", "namespace": namespace}, "spec": {
	"podSelector": {},
	"policyTypes": ["Ingress"],
}}

binding(namespace, role, kind) := {"kind": "RoleBinding", "metadata": {"name": "b", "namespace": namespace}, "roleRef": {"name": role}, "subjects": [{"kind": kind, "name": "x"}]}

good := [ns("team-a"), quota("team-a"), limits("team-a"), deny_all("team-a"), binding("team-a", "edit", "Group")]

wrap(documents) := [{"path": "test", "contents": d} | some d in documents]

messages(documents) := found if {
	found := tenants.deny with input as wrap(documents)
}

# exactly one message, and it contains `text`
only(documents, text) if {
	found := messages(documents)
	count(found) == 1
	some msg in found
	contains(msg, text)
}

test_good_tenant_passes if count(messages(good)) == 0

test_wrong_name if only([ns("payments"), quota("payments"), limits("payments"), deny_all("payments")], "named team-*")

test_missing_backup_label if {
	bad := json.remove(ns("team-a"), ["/metadata/labels/platform.example.com~1backup"])
	only([bad, quota("team-a"), limits("team-a"), deny_all("team-a")], "platform.example.com/backup")
}

test_no_labels_at_all if {
	bad := json.remove(ns("team-a"), ["/metadata/labels"])
	count(messages([bad, quota("team-a"), limits("team-a"), deny_all("team-a")])) == 2
}

test_missing_quota if only([ns("team-a"), limits("team-a"), deny_all("team-a")], "no ResourceQuota")

test_missing_limitrange if only([ns("team-a"), quota("team-a"), deny_all("team-a")], "no LimitRange")

test_quota_of_another_namespace_does_not_count if only([ns("team-a"), quota("team-b"), limits("team-a"), deny_all("team-a")], "no ResourceQuota")

test_quota_without_memory_limit if {
	bad := json.remove(quota("team-a"), ["/spec/hard/limits.memory"])
	only([ns("team-a"), bad, limits("team-a"), deny_all("team-a")], "does not limit limits.memory")
}

test_quota_allows_load_balancers if {
	bad := json.patch(quota("team-a"), [{"op": "replace", "path": "/spec/hard/services.loadbalancers", "value": "2"}])
	only([ns("team-a"), bad, limits("team-a"), deny_all("team-a")], "services.loadbalancers")
}

test_missing_default_deny if only([ns("team-a"), quota("team-a"), limits("team-a")], "no default-deny ingress")

test_deny_policy_with_a_rule_is_not_a_default_deny if {
	bad := json.patch(deny_all("team-a"), [{"op": "add", "path": "/spec/ingress", "value": [{"from": [{"podSelector": {}}]}]}])
	only([ns("team-a"), quota("team-a"), limits("team-a"), bad], "no default-deny ingress")
}

test_allow_from_every_namespace if {
	open := {"kind": "NetworkPolicy", "metadata": {"name": "open", "namespace": "team-a"}, "spec": {"podSelector": {}, "ingress": [{"from": [{"namespaceSelector": {}}]}]}}
	only(array.concat(good, [open]), "from every namespace")
}

test_allow_from_everywhere if {
	open := {"kind": "NetworkPolicy", "metadata": {"name": "open", "namespace": "team-a"}, "spec": {"podSelector": {}, "ingress": [{"ports": [{"port": 8080}]}]}}
	only(array.concat(good, [open]), "allows every source")
}

test_cluster_admin_binding if only(array.concat(good, [binding("team-a", "cluster-admin", "Group")]), "cluster-admin")

test_binding_to_a_user if only(array.concat(good, [binding("team-a", "edit", "User")]), "binds a User")

test_foreign_kind if only(array.concat(good, [{"kind": "ClusterRoleBinding", "metadata": {"name": "x"}}]), "tenants may only contain")
