#!/usr/bin/env bash
# Fetches the two dataset files from the canonical site. A file replaces the copy here only after it passes the checks
# below, so a failed or partial download never reaches the repository.
set -euo pipefail

BASE="https://aicoursecheck.com/data"
UA="ai-certifications-dataset-sync/1.0 (+https://github.com/jakeboland/ai-certifications-dataset)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for f in credentials.json changes.json; do
  curl --fail --silent --show-error --location --retry 3 --retry-delay 5 --max-time 60 \
    --user-agent "$UA" --output "$TMP/$f" "$BASE/$f"
  sleep 2
done

python3 - "$TMP" <<'PY'
import json, sys
tmp = sys.argv[1]
for name, key in (("credentials.json", "records"), ("changes.json", "changes")):
    d = json.load(open(f"{tmp}/{name}", encoding="utf-8"))
    rows = d[key]
    assert isinstance(d["schema_version"], int), f"{name}: no schema_version"
    assert isinstance(rows, list) and rows, f"{name}: {key} is empty"
    assert d["count"] == len(rows), f"{name}: count does not match {key}"
PY

mv "$TMP/credentials.json" credentials.json
mv "$TMP/changes.json" changes.json
