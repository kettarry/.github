# Repository defaults for kettarry

![Repository defaults for kettarry](docs/media/banner.svg)

[![CI](https://img.shields.io/github/actions/workflow/status/kettarry/.github/ci.yml?branch=main&label=CI&style=flat)](https://github.com/kettarry/.github/actions/workflows/ci.yml?query=branch%3Amain)

**English** · [Русский](README.ru.md) | [Create a repository](#create-a-repository) · [Branch protection](#protect-main) · [CI](#ci) · [Template](https://github.com/kettarry/repository-template)

Create a public or private repository under `kettarry` with CI and branch protection. Existing projects can inherit the [security policy](SECURITY.md), [issue templates](.github/ISSUE_TEMPLATE/) and [PR template](.github/PULL_REQUEST_TEMPLATE.md). A project-specific file takes precedence.

Use English for public documentation, issues, PRs, commit messages and release notes. Link the Russian translation from `README.md` and back from `README.ru.md`.

<a name="создание-репозитория"></a>

## Create a repository

Use Bash, GitHub CLI and `jq` with the `kettarry` account. Clone the defaults once:

```sh
gh repo clone kettarry/.github kettarry-defaults
cd kettarry-defaults
```

Choose **one** command. There is no default visibility. Private setup requires GitHub Pro.

| Visibility | Create from [repository-template](https://github.com/kettarry/repository-template) | Resume setup |
| --- | --- | --- |
| Public | `./scripts/new-repo --public my-project` | `./scripts/new-repo --resume my-project` |
| Private | `./scripts/new-repo --private my-project` | `./scripts/new-repo --resume-private my-project` |

Both modes check the owner, template, visibility and branch before configuration. Resume does not create a repository or change its visibility. It requires the initial template commit and no custom protection. Use it after an interrupted setup or **Use this template**, not to migrate unrelated projects.

Both protect `main`, enable Dependabot alerts and security updates, and [block changes and deletion of `v*` tags](scripts/release-tags.json). Releases are immutable: attach all files to the draft before publishing. Public setup also enables private vulnerability reporting, secret scanning with push protection and CodeQL default setup. Check **Security → Code scanning** for the first results.

<a name="защита-main"></a>

## Protect main

The [shared ruleset](scripts/main-ruleset.json) requires a pull request, an up-to-date branch, resolved conversations and successful required checks. It blocks force pushes and deletion of `main`. The owner can merge without a second reviewer. The bypass list is empty.

A [separate rule](scripts/owner-merge.json) limits updates to `main` to `@kettarry` through pull requests. It grants no exception to CI. The template assigns every path to `@kettarry` in `.github/CODEOWNERS`. `new-repo` checks that file and sets [squash only, automatic branch deletion and no auto-merge](scripts/merge-settings.json). Both setup modes stop if the old `merge-shared-ci.yml` is still present. Migrate existing projects separately via PR; do not resume onboarding after new commits.

New projects require `CI gate`. Phonoteka requires `Go`, `Git history` and `Go vulnerabilities` instead.

GitHub applies rules per repository. For a public project, run `./scripts/sync-main NAME` from this checkout. **This can create a ruleset.** If the rules differ, the script prints a link. Review the differences before you run `./scripts/sync-main --update ID NAME` for each selected project.

## CI

The [shared action](https://github.com/kettarry/.github/tree/main/actions/ci) checks workflows and scans Git history on every PR and push to `main`. For a [known lightweight diff](https://github.com/kettarry/.github/blob/main/actions/ci/scope.py) (READMEs, documentation, images or repository metadata), it checks whitespace without running `make ci`. Code, mixed changes, unknown paths, missing history, tags and manual runs get full checks. Local `make ci` still runs everything.

Keep `fetch-depth: 0`. For extra builds, expose the action’s `docs_only` output on the CI job and use `needs: ci` with `if: needs.ci.outputs.docs_only != 'true'` on the build job. Never filter the required workflow itself. A documentation edit needs no version bump or release.

Dependabot opens PRs for GitHub Actions updates. These follow the same owner-only squash policy.
