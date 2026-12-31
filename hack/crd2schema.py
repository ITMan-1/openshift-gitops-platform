#!/usr/bin/env python3
"""Turn Kubernetes CRDs (or one OpenAPI v2 definition) into JSON Schemas for kubeconform.

    crd2schema.py crd  <crd.yaml> <out-dir>
    crd2schema.py def  <openapi.json> <definition> <group> <kind> <version> <out-dir>

Files are written as <out-dir>/<group>/<kind>_<version>.json, the layout that the
Makefile passes to kubeconform. Objects that list their properties are closed with
"additionalProperties": false, so that `kubeconform -strict` rejects unknown fields.
No "$schema" is written: CRDs use OpenAPI v3 keywords (boolean exclusiveMinimum),
which kubeconform reads correctly with its default draft.
"""
import json
import os
import sys

import yaml


def close(node):
    """Close objects, and translate the Kubernetes-only keywords JSON Schema does not know."""
    if isinstance(node, list):
        return [close(n) for n in node]
    if not isinstance(node, dict):
        return node
    node = {k: close(v) for k, v in node.items()}
    if node.pop("x-kubernetes-int-or-string", False):
        node.pop("type", None)
        node.setdefault("anyOf", [{"type": "integer"}, {"type": "string"}])
    preserve = node.pop("x-kubernetes-preserve-unknown-fields", False)
    for key in [k for k in node if k.startswith("x-kubernetes-")]:
        node.pop(key)
    if "properties" in node and "additionalProperties" not in node and not preserve:
        node["additionalProperties"] = False
    return node


def metadata():
    return {"type": "object"}


def write(schema, group, kind, version, out_dir):
    schema.setdefault("properties", {})
    schema["properties"]["apiVersion"] = {"type": "string", "enum": [f"{group}/{version}"]}
    schema["properties"]["kind"] = {"type": "string", "enum": [kind]}
    schema["properties"]["metadata"] = metadata()
    path = os.path.join(out_dir, group, f"{kind.lower()}_{version}.json")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(schema, handle, indent=1, sort_keys=True)
        handle.write("\n")
    print(f"  {path}")


def from_crd(crd_file, out_dir):
    with open(crd_file, encoding="utf-8") as handle:
        for crd in yaml.safe_load_all(handle):
            if not crd or crd.get("kind") != "CustomResourceDefinition":
                continue
            group, kind = crd["spec"]["group"], crd["spec"]["names"]["kind"]
            for version in crd["spec"]["versions"]:
                schema = close(version["schema"]["openAPIV3Schema"])
                write(schema, group, kind, version["name"], out_dir)


def resolve(node, definitions):
    """Inline $ref, except object metadata, which the API server owns."""
    if isinstance(node, list):
        return [resolve(n, definitions) for n in node]
    if not isinstance(node, dict):
        return node
    if "$ref" in node:
        name = node["$ref"].split("/")[-1]
        if name.endswith("ObjectMeta") or name.endswith("ListMeta"):
            return metadata()
        return resolve(definitions[name], definitions)
    return {k: resolve(v, definitions) for k, v in node.items()}


def from_definition(openapi_file, name, group, kind, version, out_dir):
    with open(openapi_file, encoding="utf-8") as handle:
        definitions = json.load(handle)["definitions"]
    write(close(resolve(definitions[name], definitions)), group, kind, version, out_dir)


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "crd":
        from_crd(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 8 and sys.argv[1] == "def":
        from_definition(*sys.argv[2:])
    else:
        sys.exit(__doc__)
