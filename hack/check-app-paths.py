#!/usr/bin/env python3
"""Check that every Argo CD Application points at a folder that exists in this repository.

Kustomize and kubeconform cannot see this mistake: an Application with a wrong
path is valid YAML and only fails once Argo CD tries to sync it. Also checks that
an environment never reads the overlay of another one (clusters/prod pointing at
overlays/dev is an easy copy and paste error).
"""
import glob
import os
import re
import sys

import yaml

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
errors, checked = [], 0

for file in sorted(glob.glob(os.path.join(ROOT, "bootstrap", "root-app-*.yaml"))
                   + glob.glob(os.path.join(ROOT, "clusters", "*", "*.yaml"))):
    name = os.path.relpath(file, ROOT)
    with open(file, encoding="utf-8") as handle:
        for doc in yaml.safe_load_all(handle):
            if not doc or doc.get("kind") != "Application":
                continue
            checked += 1
            path = doc["spec"]["source"]["path"]
            if not os.path.isfile(os.path.join(ROOT, path, "kustomization.yaml")):
                errors.append(f"{name}: path {path!r} has no kustomization.yaml")
            env = re.search(r"root-app-(\w+)\.yaml$|clusters/(\w+)/", name.replace(os.sep, "/"))
            env = env.group(1) or env.group(2)
            overlay = re.search(r"/overlays/([^/]+)", path)
            if overlay and overlay.group(1) != env:
                errors.append(f"{name}: the {env} environment reads the {overlay.group(1)} overlay ({path})")
            if name.startswith("bootstrap") and path != f"clusters/{env}":
                errors.append(f"{name}: the root application of {env} must read clusters/{env}, not {path}")

for error in errors:
    print(f"ERROR {error}")
print(f"{checked} applications checked, {len(errors)} problem(s)")
sys.exit(1 if errors else 0)
