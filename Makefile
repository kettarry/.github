.PHONY: ci
ci:
	bash -n scripts/new-repo
	bash scripts/check-merge-policy
	bash -n scripts/sync-main
	bash -n actions/ci/check.sh
	bash scripts/sync-main --check-spec
	bash tests/bootstrap.sh
	python3 tests/test_scope.py
