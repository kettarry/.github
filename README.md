# Repository defaults for kettarry

![Repository defaults for kettarry](docs/media/banner.svg)

[![CI](https://img.shields.io/github/actions/workflow/status/kettarry/.github/ci.yml?branch=main&label=CI&style=flat)](https://github.com/kettarry/.github/actions/workflows/ci.yml?query=branch%3Amain)

**English** · [Русский](README.ru.md) | [Create a repository](#create-a-repository) · [Branch protection](#protect-main) · [CI](#ci) · [Template](https://github.com/kettarry/repository-template)

Create a public repository under `kettarry` with CI and branch protection. Existing projects can inherit the [security policy](SECURITY.md), [issue templates](.github/ISSUE_TEMPLATE/) and [PR template](.github/PULL_REQUEST_TEMPLATE.md). A project-specific file takes precedence.

Use English for public documentation, issues, PRs, commit messages and release notes. Link the Russian translation from `README.md` and back from `README.ru.md`.

<a name="создание-репозитория"></a>

## Create a repository

You need GitHub CLI, `jq` and permission to create and administer repositories under `kettarry`. Replace `my-project` with the repository name. **This command creates a public repository.**

```sh
gh repo clone kettarry/.github kettarry-defaults
cd kettarry-defaults
./scripts/new-repo --public my-project
```

The script starts from [repository-template](https://github.com/kettarry/repository-template) and protects `main`. It enables Dependabot alerts and security updates, private vulnerability reporting, secret scanning with push protection and CodeQL default setup. After GitHub Actions finishes, see **Security → Code scanning** for results. GitHub deletes merged branches when protection rules permit it.

If setup stops, run `./scripts/new-repo --resume my-project`. This also works for public repositories created with **Use this template** from the same template. The script checks the repository’s origin before it applies settings. **New repository** alone does not configure CI or branch protection.

For a **private** project, choose **Use this template → Private** instead. This copies files, not settings. Plan and account type determine access to [CodeQL](https://docs.github.com/en/code-security/code-scanning/enabling-code-scanning/configuring-default-setup-for-code-scanning) and [rulesets](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/about-rulesets).

<a name="защита-main"></a>

## Protect main

The [shared ruleset](scripts/main-ruleset.json) requires a pull request, an up-to-date branch, resolved conversations and successful required checks. It blocks force pushes and deletion of `main`. The owner can merge without a second reviewer. The bypass list is empty.

A [separate rule](scripts/owner-merge.json) limits updates to `main` to `@kettarry` through pull requests. It grants no exception to CI. The template assigns every path to `@kettarry` in `.github/CODEOWNERS`. `new-repo` checks that file and sets [squash only, automatic branch deletion and no auto-merge](scripts/merge-settings.json). Both setup modes stop if the old `merge-shared-ci.yml` is still present. Remove it via PR before retrying.

New projects require `CI gate`. Phonoteka requires `Go`, `Git history` and `Go vulnerabilities` instead.

GitHub applies rules per repository. For a public project, run `./scripts/sync-main NAME` from this checkout. **This can create a ruleset.** If the rules differ, the script prints a link. Review the differences before you run `./scripts/sync-main --update ID NAME` for each selected project.

## CI

The template runs a [shared action](actions/ci/action.yml) on Linux for PRs and pushes to `main`. The workflow pins the action to a commit SHA. It runs actionlint, scans Git history with Gitleaks and calls `make ci`. Add your build and tests to that target.

Dependabot opens PRs for GitHub Actions updates. These follow the same owner-only squash policy.