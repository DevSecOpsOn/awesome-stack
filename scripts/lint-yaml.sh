#!/usr/bin/env bash
# Lint the YAML files this repository owns: stack entrypoints at the repo root
# and GitHub configuration. Vendored reference configs under */configs/ are
# upstream files and are intentionally excluded.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

files=()
while IFS= read -r file; do
  files+=("$file")
done < <(
  {
    find . -maxdepth 2 -type f \( -name '*.yml' -o -name '*.yaml' \) -not -path './.git/*'
    find .github -type f \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null || true
  } | sort -u
)

printf 'linting %d YAML file(s)\n' "${#files[@]}"
exec yamllint --strict -c .yamllint.yml "${files[@]}"
