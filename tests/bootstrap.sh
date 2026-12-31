#!/usr/bin/env bash
# Offline GitHub CLI double: only exact, expected calls succeed.
set -euo pipefail
cd "$(dirname "$0")/.."
export sandbox
sandbox=$(mktemp -d)
if command -v cygpath >/dev/null; then sandbox=$(cygpath -u "$sandbox"); fi
test_root=$sandbox
trap 'rm -rf -- "$test_root"' EXIT
export PATH="$sandbox:$PATH"
cp tests/fake-gh "$sandbox/gh"
chmod +x "$sandbox/gh"
[[ $(command -v gh) == "$sandbox/gh" ]]
export test_visibility=private
for scenario in free custom old; do
  : > "$sandbox/calls"
  mode=--resume-private
  if [[ $scenario == free ]]; then mode=--private; fi
  if scenario=$scenario bash scripts/new-repo "$mode" sample; then exit 1; fi
  if grep -q 'method ' "$sandbox/calls"; then exit 1; fi
done
bash scripts/new-repo --private sample
[[ -f $sandbox/dispatch ]]
grep -q 'generate .*private=true' "$sandbox/calls"
if grep -Eq 'code-scanning|private-vulnerability-reporting|secret_scanning' "$sandbox/calls"; then exit 1; fi
for feature in vulnerability-alerts automated-security-fixes immutable-releases; do
  grep -q "PUT repos/kettarry/sample/$feature" "$sandbox/calls"
done
for name in kettarry-owner-merge kettarry-managed-main kettarry-release-tags; do
  grep -qx "$name" "$sandbox/created"
done

# Existing managed rules must not mask a classic rule or exclude squash.
for scenario in classic incompatible late-conflict; do
  : > "$sandbox/calls"
  if scenario=$scenario bash scripts/new-repo --resume-private sample; then exit 1; fi
  if grep -q 'method ' "$sandbox/calls"; then exit 1; fi
done
[[ -f $sandbox/late-conflict ]]
# Retrying never creates another repository or another ruleset.
: > "$sandbox/calls"
bash scripts/new-repo --resume-private sample
if grep -q 'method POST' "$sandbox/calls"; then exit 1; fi
: > "$sandbox/calls"
if bash scripts/new-repo --resume sample; then exit 1; fi
if grep -q 'method ' "$sandbox/calls"; then exit 1; fi
if bash scripts/new-repo --private ../sample; then exit 1; fi
if bash scripts/new-repo sample; then exit 1; fi
# Start with a separate, empty set of rules on the public path.
export test_visibility=public
mkdir "$sandbox/public"
sandbox=$sandbox/public
bash scripts/new-repo --public sample
grep -q 'generate .*private=false' "$sandbox/calls"
grep -q 'secret_scanning_push_protection' "$sandbox/calls"
grep -q 'PATCH .*code-scanning/default-setup .*state=configured' "$sandbox/calls"
grep -q 'PUT repos/kettarry/sample/private-vulnerability-reporting' "$sandbox/calls"
: > "$sandbox/calls"
bash scripts/new-repo --resume sample
if grep -q 'method POST' "$sandbox/calls"; then exit 1; fi
: > "$sandbox/calls"
if bash scripts/new-repo --resume-private sample; then exit 1; fi
if grep -q 'method ' "$sandbox/calls"; then exit 1; fi