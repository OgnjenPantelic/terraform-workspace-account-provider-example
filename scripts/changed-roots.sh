#!/usr/bin/env bash
# Works out which Terraform roots are affected by the files changed between two git refs.
#
#   scripts/changed-roots.sh <base-ref> <head-ref>
#
# Prints (GitHub Actions output format):
#   account=true|false
#   workspaces=["dev","prod"]     # JSON list of envs
#   catalogs=["dev"]
#   roots=["account","workspaces/dev","workspaces/prod","catalogs/dev"]   # all, in apply order
#
# Rules: a change in a root folder affects that root; a change in modules/<x> affects every
# root that uses it; a change to CI files (once copied from ci-examples/) or scripts affects everything.
set -euo pipefail

ENVS=(dev test prod)
base="${1:-}"
head="${2:-HEAD}"

# First push to a branch / unknown base: treat everything as changed.
if [[ -z "$base" || "$base" =~ ^0+$ ]] || ! files=$(git diff --name-only "$base" "$head" 2>/dev/null); then
  files=$(git ls-files)
fi

account=false
ws=""
cat=""
add() { # add <var-name> <env>: appends to a space-separated list, keeps order, no duplicates
  local current="${!1}"
  [[ " $current " == *" $2 "* ]] || printf -v "$1" '%s' "${current:+$current }$2"
}

while IFS= read -r f; do
  [[ -z "$f" ]] && continue
  case "$f" in
    account/*) account=true ;;
    workspaces/*/*) add ws "$(cut -d/ -f2 <<<"$f")" ;;
    catalogs/*/*) add cat "$(cut -d/ -f2 <<<"$f")" ;;
    modules/workspace-config/*) for e in "${ENVS[@]}"; do add ws "$e"; done ;;
    modules/catalog/*) for e in "${ENVS[@]}"; do add cat "$e"; done ;;
    backend.hcl | scripts/* | .github/workflows/* | azure-pipelines.yml | pipelines/*)
      account=true
      for e in "${ENVS[@]}"; do add ws "$e"; add cat "$e"; done
      ;;
  esac
done <<<"$files"

to_json() { # to_json item... -> ["a","b"]
  local out="" i
  for i in "$@"; do out+="\"$i\","; done
  echo "[${out%,}]"
}

echo "account=$account"
# shellcheck disable=SC2086 # word splitting is intended
echo "workspaces=$(to_json $ws)"
# shellcheck disable=SC2086
echo "catalogs=$(to_json $cat)"

roots=""
[[ "$account" == true ]] && roots="account"
for e in $ws; do roots="${roots:+$roots }workspaces/$e"; done
for e in $cat; do roots="${roots:+$roots }catalogs/$e"; done
# shellcheck disable=SC2086
echo "roots=$(to_json $roots)"
