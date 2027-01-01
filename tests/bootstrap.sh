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
if grep -Eq 'code-scanning|private-vulnerability-reporting|secret_scanning|fork-pr-contributor-approval' "$sandbox/calls"; then exit 1; fi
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
if grep -q 'fork-pr-contributor-approval' "$sandbox/calls"; then exit 1; fi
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
[[ -f $sandbox/fork-approval ]] || { echo 'Missing public fork approval policy' >&2; exit 1; }
grep -q 'github.com repos/kettarry/sample/actions/permissions/fork-pr-contributor-approval$' "$sandbox/calls"
grep -q 'generate .*private=false' "$sandbox/calls"
if grep -Eq 'categories.json|/topics' "$sandbox/calls"; then exit 1; fi
grep -q 'secret_scanning_push_protection' "$sandbox/calls"
grep -q 'PATCH .*code-scanning/default-setup .*state=configured' "$sandbox/calls"
grep -q 'PUT repos/kettarry/sample/private-vulnerability-reporting' "$sandbox/calls"
rm "$sandbox/fork-approval"
: > "$sandbox/calls"
bash scripts/new-repo --resume sample
[[ -f $sandbox/fork-approval ]]
grep -q 'github.com repos/kettarry/sample/actions/permissions/fork-pr-contributor-approval$' "$sandbox/calls"
if grep -q 'method POST' "$sandbox/calls"; then exit 1; fi
for failure in fork-denied fork-mismatch; do
  if scenario=$failure bash scripts/new-repo --resume sample; then exit 1; fi
done
: > "$sandbox/calls"
if bash scripts/new-repo --resume-private sample; then exit 1; fi
if grep -q 'method ' "$sandbox/calls"; then exit 1; fi

# Invalid discovery settings must fail before any mutation.
reject_without_writes() {
  : > "$sandbox/calls"
  if bash scripts/new-repo "$@"; then exit 1; fi
  if grep -q 'method ' "$sandbox/calls"; then exit 1; fi
}
opts=(--category gaming --description 'Test "overlay" & tools' --topic overlay --topic windows)
reject_without_writes --public sample --category gaming
reject_without_writes --public sample --category missing --description Test --topic overlay
reject_without_writes --public sample --category gaming --description '   ' --topic overlay
reject_without_writes --public sample "${opts[@]}" --topic Bad.Tag
reject_without_writes --public sample "${opts[@]}" --topic demo-tag
reject_without_writes --public sample "${opts[@]}" --topic gaming
reject_without_writes --public sample "${opts[@]}" --category gaming
reject_without_writes --public sample "${opts[@]}" --description Again
reject_without_writes --public sample "${opts[@]}" --topic
reject_without_writes --private sample "${opts[@]}" --topic "$(printf '%051d' 1)"
reject_without_writes --public sample --category gaming --description $'bad\xe2\x80\xa8text' --topic overlay
reject_without_writes --public sample --category gaming --description $'bad\xe2\x80\xa9text' --topic overlay
scenario=nested reject_without_writes --public sample "${opts[@]}"
scenario=duplicate reject_without_writes --public sample "${opts[@]}"
scenario=broken reject_without_writes --public sample "${opts[@]}"
scenario=unavailable reject_without_writes --public sample "${opts[@]}"
many=()
for i in {1..20}; do many+=(--topic "tag-$i"); done
reject_without_writes --public sample "${opts[@]}" "${many[@]}"

for test_visibility in public private; do
  sandbox="$test_root/discovery-$test_visibility"
  mkdir "$sandbox"
  retry=--resume
  if [[ $test_visibility == private ]]; then retry=--resume-private; fi
  if scenario=failed-ci bash scripts/new-repo "$retry" sample "${opts[@]}" 2>"$sandbox/error"; then exit 1; fi
  grep -q 'CI failed .*--category, --description and all --topic' "$sandbox/error"
  [[ ! -e $sandbox/description && ! -e $sandbox/updated ]]
  bash scripts/new-repo "--$test_visibility" sample "${opts[@]}" --topic overlay
  grep -q 'generate ' "$sandbox/calls"
  [[ $(<"$sandbox/description") == 'Test "overlay" & tools' ]]
  jq -e '(.names | sort) == ["existing","gaming","overlay","windows"]' "$sandbox/topics" >/dev/null
  : > "$sandbox/calls"
  bash scripts/new-repo "$retry" sample "${opts[@]}"
  if grep -Eq 'method POST|PUT .*/topics|"description"' "$sandbox/calls"; then exit 1; fi
  bash scripts/new-repo "$retry" sample "${opts[@]}" --topic controller
  jq -e '.names | index("controller") != null' "$sandbox/topics" >/dev/null
  reject_without_writes "$retry" sample --description Other --category gaming --topic overlay
  reject_without_writes "$retry" sample --description 'Test "overlay" & tools' --category demo-tag --topic overlay
  # Every additional topic uses two arguments. Five existing plus sixteen exceed the limit.
  reject_without_writes "$retry" sample "${opts[@]}" "${many[@]:0:32}"
  rm "$sandbox/updated"
  if scenario=bad-readback bash scripts/new-repo "$retry" sample "${opts[@]}" --topic display; then exit 1; fi
  [[ -f $sandbox/updated ]]
  bash scripts/new-repo "$retry" sample "${opts[@]}" --topic display
done

# A user adds a topic while setup is updating the description.
sandbox="$test_root/concurrent"
mkdir "$sandbox"
if scenario=concurrent bash scripts/new-repo --private sample "${opts[@]}"; then exit 1; fi
[[ -f $sandbox/description && ! -f $sandbox/updated ]]
