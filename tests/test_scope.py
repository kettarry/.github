"""Exercise the shared selector against real commits, not a path list from the API."""
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / 'actions/ci/scope.py'


class Scope(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        self.git('init', '-q')
        self.git('config', 'user.name', 'CI')
        self.git('config', 'user.email', 'ci@example.invalid')
        self.base = self.commit('app.py')

    def git(self, *args):
        return subprocess.check_output(['git', *args], cwd=self.root, text=True).strip()

    def commit(self, path):
        dest = self.root / path
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text('text\n')
        self.git('add', '-A')
        self.git('commit', '-qm', 'change')
        return self.git('rev-parse', 'HEAD')

    def fast(self, event='push', ref='refs/heads/main', base=None, sha=None, head=''):
        env = dict(os.environ, GITHUB_EVENT_NAME=event, GITHUB_REF=ref,
                   GITHUB_SHA=sha or self.git('rev-parse', 'HEAD'), BASE_SHA=base or self.base, PR_HEAD=head)
        out = subprocess.check_output([sys.executable, str(SCRIPT)], cwd=self.root, env=env, text=True)
        self.assertIn(out.strip(), ['docs_only=true', 'docs_only=false'])
        return out.strip() == 'docs_only=true'

    def test_push_and_pr(self):
        self.commit('README.ru.md')
        self.commit('docs/a b/guide.md')
        self.assertTrue(self.fast())
        self.assertFalse(self.fast('pull_request', 'refs/pull/42/merge'))
        self.assertFalse(self.fast(ref='refs/tags/v1'))
        self.assertFalse(self.fast('workflow_dispatch'))
        self.assertFalse(self.fast('schedule'))
        self.assertFalse(self.fast(base='0' * 40))
        self.assertFalse(self.fast(base='a' * 40))
        self.assertFalse(self.fast(sha=self.base))

    def test_merge_parents(self):
        head = self.commit('README.md')
        self.git('checkout', '-qb', 'integration', self.base)
        self.git('merge', '--no-ff', '-qm', 'merge', head)
        pr = ('pull_request', 'refs/pull/42/merge')
        self.assertTrue(self.fast(*pr, head=head))
        self.assertFalse(self.fast(*pr, head=self.base))
        self.assertFalse(self.fast(*pr, base=head, head=head))

    def test_whitespace_is_not_part_of_classification(self):
        (self.root / 'README.md').write_text('trailing  \n')
        self.commit('docs/a.md')
        self.assertTrue(self.fast())

    def test_no_hidden_code(self):
        paths = ['docs/build.py', 'skills/a/SKILL.md', '.github/workflows/ci.yml',
                     'src/a.md', '.github/ISSUE_TEMPLATE/tools/action.yml']
        if os.name != 'nt':
            paths += ['app.go\nREADME.md', 'docs/hidden.sh\n.md']
        for path in paths:
            with self.subTest(path=path):
                self.git('reset', '--hard', self.base)
                self.commit(path)
                self.commit('README.md')
                self.assertFalse(self.fast())

    def test_rename_and_deletion(self):
        self.assertFalse(self.fast())
        (self.root / 'app.py').rename(self.root / 'README.md')
        self.commit('README.md')
        self.assertFalse(self.fast())
        self.base = self.git('rev-parse', 'HEAD')
        (self.root / 'README.md').unlink()
        self.commit('docs/page.md')
        self.assertTrue(self.fast())

    def test_no_file_limit(self):
        for i in range(310):
            (self.root / 'docs').mkdir(exist_ok=True)
            (self.root / f'docs/{i}.md').touch()
        self.commit('z.go')
        self.assertFalse(self.fast())


if __name__ == '__main__':
    unittest.main()
