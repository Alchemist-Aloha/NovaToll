#!/usr/bin/env bash
# Prints the docs/CHANGELOG.md section for a tag, e.g. tool/release_notes.sh v0.4.0
# Fails when the section is missing or empty, so a release cannot ship without it.
set -euo pipefail
version="${1#v}"
notes="$(awk -v heading="## [$version]" '
  /^## / || /^\[[^]]+\]: / { found = index($0, heading) == 1; next }
  found
' "$(dirname "$0")/../docs/CHANGELOG.md")"
if [[ -z "${notes//[[:space:]]/}" ]]; then
  echo "docs/CHANGELOG.md has no entries for $version" >&2
  exit 1
fi
printf '%s\n' "$notes"
