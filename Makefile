.PHONY: ci
ci:
	bash -n scripts/new-repo
	bash -n scripts/sync-main
	bash -n actions/ci/check.sh
	jq -e '.enforcement == "active" and (.rules | length > 0)' scripts/main-ruleset.json >/dev/null
