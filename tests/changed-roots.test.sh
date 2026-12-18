#!/usr/bin/env bash
# Tests for scripts/changed-roots.sh. Builds throwaway git repos and checks the detected roots.
#   bash tests/changed-roots.test.sh
set -uo pipefail

SCRIPT="$(cd "$(dirname "$0")/.." && pwd)/scripts/changed-roots.sh"
pass=0
fail=0

# change <files...>: new repo with an initial commit, then one commit touching <files>; prints script output
change() {
  local dir
  dir=$(mktemp -d)
  (
    cd "$dir" || exit 1
    git init -q
    git -c core.hooksPath=/dev/null -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
    for f in "$@"; do mkdir -p "$(dirname "$f")"; echo x >"$f"; done
    git add -A
    git -c core.hooksPath=/dev/null -c user.name=t -c user.email=t@t commit -q -m change
    bash "$SCRIPT" HEAD~1 HEAD
  )
  rm -rf "$dir"
}

expect() { # expect <name> <expected output line> <actual output>
  if grep -qxF -- "$2" <<<"$3"; then
    pass=$((pass + 1))
  else
    fail=$((fail + 1))
    echo "FAIL: $1"
    echo "  expected line: $2"
    echo "  got:"
    sed 's/^/    /' <<<"$3"
  fi
}

out=$(change README.md)
expect "docs only -> nothing" 'roots=[]' "$out"
expect "docs only -> account false" 'account=false' "$out"

out=$(change catalogs/dev/env.tfvars)
expect "one catalog env" 'roots=["catalogs/dev"]' "$out"

out=$(change workspaces/prod/main.tf catalogs/prod/env.tfvars)
expect "prod workspace + prod catalogs, workspaces first" 'roots=["workspaces/prod","catalogs/prod"]' "$out"

out=$(change account/billing.tf)
expect "account only" 'roots=["account"]' "$out"
expect "account flag" 'account=true' "$out"

out=$(change modules/catalog/storage.tf)
expect "catalog module -> all catalog envs" 'catalogs=["dev","test","prod"]' "$out"
expect "catalog module -> no workspaces" 'workspaces=[]' "$out"

out=$(change modules/workspace-config/compute.tf catalogs/test/main.tf)
expect "module + root, no duplicates" 'workspaces=["dev","test","prod"]' "$out"
expect "module + root -> one catalog" 'catalogs=["test"]' "$out"

out=$(change workspaces/dev/a.tf workspaces/dev/b.tf)
expect "two files in one root -> listed once" 'workspaces=["dev"]' "$out"

out=$(change scripts/changed-roots.sh)
expect "CI change -> everything" 'roots=["account","workspaces/dev","workspaces/test","workspaces/prod","catalogs/dev","catalogs/test","catalogs/prod"]' "$out"

out=$(change backend.hcl)
expect "backend change -> account too" 'account=true' "$out"

out=$(change account/tests/account.tftest.hcl)
expect "test file inside a root -> that root" 'roots=["account"]' "$out"

# empty / all-zero base (first push of a branch) -> everything tracked
dir=$(mktemp -d)
out=$(cd "$dir" && git init -q && mkdir -p account workspaces/dev && touch account/a.tf workspaces/dev/a.tf && git add -A \
  && git -c core.hooksPath=/dev/null -c user.name=t -c user.email=t@t commit -q -m one \
  && bash "$SCRIPT" 0000000000000000000000000000000000000000 HEAD)
rm -rf "$dir"
expect "zero base -> all tracked files" 'roots=["account","workspaces/dev"]' "$out"

echo "changed-roots: $pass passed, $fail failed"
[[ $fail -eq 0 ]]
