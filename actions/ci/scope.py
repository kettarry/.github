"""Use a fast path only for a complete, known documentation-only diff."""
import os
import re
import subprocess


METADATA = {b'.github/CODEOWNERS', b'.github/dependabot.yml', b'.github/PULL_REQUEST_TEMPLATE.md'}


def lightweight(path):
    if any(c < 32 or c == 127 for c in path):
        return False
    if path in METADATA:
        return True
    if b'/' not in path:
        return path in {b'README.md', b'README.ru.md', b'CHANGELOG.md', b'CONTRIBUTING.md',
                        b'BUILDING.md', b'SECURITY.md', b'RECOVERY.md', b'CODE_OF_CONDUCT.md'}
    if path.startswith(b'docs/'):
        return path.endswith((b'.md', b'.png', b'.jpg', b'.webp', b'.svg'))
    return (path.startswith(b'.github/ISSUE_TEMPLATE/') and path.count(b'/') == 2
            and path.endswith((b'.md', b'.yml')))


def git(*args):
    return subprocess.check_output(['git', *args], stderr=subprocess.PIPE)


def docs_only():
    event = os.environ.get('GITHUB_EVENT_NAME')
    ref = os.environ.get('GITHUB_REF', '')
    if not ((event == 'push' and ref == 'refs/heads/main') or
            (event == 'pull_request' and re.fullmatch(r'refs/pull/[0-9]+/merge', ref))):
        return False
    base = os.environ.get('BASE_SHA', '')
    sha = os.environ.get('GITHUB_SHA', '')
    if not all(re.fullmatch('[0-9a-f]{40}', rev) and rev != '0' * 40 for rev in (base, sha)):
        return False
    try:
        if git('rev-parse', 'HEAD').strip().decode() != sha:
            return False
        if event == 'pull_request':
            parents = git('show', '-s', '--format=%P', sha).decode().split()
            if parents != [base, os.environ.get('PR_HEAD')]:
                return False
        # Compare the actual merge result (or entire push), not only the last
        # commit. No rename detection: moving code to docs must show a deletion.
        raw = git('diff', '--raw', '-z', '--no-renames', '--ignore-submodules=none', base, sha, '--')
    except subprocess.CalledProcessError:
        return False
    entries = raw.split(b'\0')
    if not raw or entries.pop() or len(entries) % 2:
        return False
    for header, path in zip(entries[::2], entries[1::2]):
        old, new, *_ = header[1:].split()
        if {old, new} - {b'000000', b'100644'} or not lightweight(path):
            return False
    return True


if __name__ == '__main__':
    print('docs_only=' + str(docs_only()).lower())
