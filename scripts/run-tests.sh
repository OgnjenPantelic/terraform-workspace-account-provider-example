#!/usr/bin/env bash
# Runs every offline test: terraform test (mocked providers) in each module/root that has tests,
# plus the shell tests for changed-roots.sh. No credentials or remote state needed.
#   scripts/run-tests.sh
set -euo pipefail
cd "$(dirname "$0")/.."

failed=0
for dir in $(find . -path ./.git -prune -o -type d -name tests -print | sed 's|/tests$||' | sort); do
  [[ -n $(find "$dir/tests" -maxdepth 1 -name '*.tftest.hcl' 2>/dev/null) ]] || continue
  echo "::group::terraform test $dir"
  args=()
  [[ -f "$dir/env.tfvars.example" ]] && args+=(-var-file=env.tfvars.example)
  if (cd "$dir" && terraform init -backend=false -input=false >/dev/null && terraform test -no-color ${args[@]+"${args[@]}"}); then
    echo "::endgroup::"
  else
    echo "::endgroup::"
    echo "FAILED: $dir"
    failed=1
  fi
done

echo "::group::shell tests"
bash tests/changed-roots.test.sh || failed=1
echo "::endgroup::"

exit $failed
