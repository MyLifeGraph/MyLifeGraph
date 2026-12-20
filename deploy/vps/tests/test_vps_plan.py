"""Use real Git object, attribute and history checks. No outbound traffic."""
from contextlib import redirect_stderr, redirect_stdout
import io
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[3]
sys.path.insert(0, str(ROOT / 'scripts'))
import vps_plan as plan
import vps_transfer as transfer

LIVE = 'v0.1.0-pilot.1-rc.1'
TAG = 'v0.1.0-pilot.1-rc.3'


class OperatorBoundary(unittest.TestCase):
    def test_remote_guard_checks_each_login_and_preserves_binary_input(self):
        self.assertEqual(plan.SSH[-4:], ['-l', 'ops', 'mylifegraph', plan.REMOTE_GUARD])
        payload = b'\x00archive\xff\n'
        for user, host, ok in [('ops', 'openclaw-01', True), ('root', 'openclaw-01', False),
                               ('mylifegraph-matthias', 'openclaw-01', False), ('ops', 'other', False)]:
            guard = plan.REMOTE_GUARD.replace('/usr/bin/id -un', 'echo ' + user)
            guard = guard.replace('/usr/bin/hostname -s', 'echo ' + host)
            result = subprocess.run(['sh', '-c', guard + ' cat'], input=payload, capture_output=True)
            self.assertEqual(result.returncode == 0, ok)
            self.assertEqual(result.stdout, payload if ok else b'')

    def test_parked_workspace_stops_before_network_or_output(self):
        with tempfile.TemporaryDirectory() as tmp, patch.object(plan, 'read_json') as request:
            base = Path(tmp).resolve()
            parked = base / 'matthias'
            parked.mkdir()
            alias = base / 'link'
            alias.symlink_to(parked)
            with patch.object(plan, 'PARKED_HOME', parked):
                plan.check_workspace(base / 'matthias-other')
                with patch.object(plan, 'ROOT', parked / 'checkout'), self.assertRaisesRegex(ValueError, 'parked'):
                    plan.plan(TAG)
                for path in (parked, parked / 'new', alias / 'new'):
                    with self.assertRaisesRegex(ValueError, 'parked'):
                        transfer.transfer(TAG, path, None)
            request.assert_not_called()
            self.assertEqual(list(parked.iterdir()), [])


class ReleasePlan(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name).resolve()
        self.repo = self.root / 'checkout'
        self.repo.mkdir()
        self.enterContext(patch.object(plan, 'ROOT', self.repo))
        self.git = plan.git
        self.git('init', '-q', '-b', 'main')
        self.git('config', 'user.name', 'Release Test')
        self.git('config', 'user.email', 'test@example.test')
        self.git('config', 'commit.gpgsign', 'false')
        self.git('remote', 'add', 'origin', 'https://github.com/MyLifeGraph/MyLifeGraph.git')
        self.paths = [p if '.' in Path(p).name else p + '/sample' for p in plan.INPUTS]
        for name in self.paths:
            self.write(name)
        self.write('services/ai_service/app/old.py')
        self.live = self.commit()
        self.git('tag', '-a', LIVE, '-m', 'live')
        self.enterContext(patch.object(plan, 'LEGACY', self.live))
        self.write(plan.POLICY, (ROOT / plan.POLICY).read_text())
        self.write('apps/mobile/lib/feature.dart')
        self.write('services/ai_service/tests/test_something.py')
        self.active = dict(status='ok', release_tag=LIVE, release_sha=self.live)
        self.ready = True
        self.protected = True
        self.nightly_only = False
        self.jobs = ['Classify changed paths', 'Docs and visual contracts', 'Complete FastAPI test suite',
                     'Flutter and Android verification', 'Full browser E2E', 'Flutter debug web build',
                     'Fresh migrations and pgTAP']
        self.enterContext(patch.object(plan, 'read_json', side_effect=self.request))
        self.enterContext(patch.object(plan, 'git', side_effect=self.git_with_remote))

    def git_with_remote(self, *args):
        if args[0] == 'ls-remote':
            return self.remote
        return self.git(*args)

    def request(self, cmd, timeout=30):
        if cmd[:len(plan.SSH)] == plan.SSH:
            self.assertEqual(plan.SSH[-4:], ['-l', 'ops', 'mylifegraph', plan.REMOTE_GUARD])
            if cmd == plan.SSH + plan.HEALTH:
                return self.active.copy()
            self.assertEqual(cmd, plan.SSH + plan.PROJECT + ['check'])
            return dict(state='passed', public_api_and_coach_ready=self.ready)
        self.assertEqual(cmd[:4], [plan.GH_CLIENT, 'api', '--hostname', 'github.com'])
        endpoint = cmd[4].removeprefix('repos/MyLifeGraph/MyLifeGraph/')
        if endpoint == 'branches/main':
            return dict(protected=self.protected, commit=dict(sha=self.head))
        if endpoint.startswith('actions/workflows/ci.yml/runs?'):
            self.assertIn('head_sha=' + self.head, endpoint)
            full = 'event=workflow_dispatch' in endpoint
            if full and self.nightly_only:
                return dict(workflow_runs=[])
            return dict(workflow_runs=[dict(id=12 if full else 15, head_sha=self.head, head_branch='main',
                        head_repository=dict(full_name=plan.REPO), path='.github/workflows/ci.yml',
                        status='completed', conclusion='success', event='workflow_dispatch' if full else 'schedule')])
        self.assertIn(endpoint, ['actions/runs/12/jobs?per_page=100', 'actions/runs/15/jobs?per_page=100'])
        return dict(total_count=len(self.jobs), jobs=[dict(name=j, conclusion='success') for j in self.jobs])

    def write(self, name, text='fixture'):
        file = self.repo / name
        file.parent.mkdir(exist_ok=True, parents=True)
        file.write_text(text)

    def commit(self):
        self.git('add', '.')
        self.git('commit', '-qm', 'changes')
        return self.git('rev-parse', 'HEAD')

    def publish(self):
        self.head = self.commit()
        self.git('tag', '-a', TAG, '-m', 'approved')
        self.git('update-ref', 'refs/remotes/origin/main', self.head)
        self.remote = self.git('show-ref', '--dereference')

    def test_mobile_only_skips_all_writes_even_across_intervening_releases(self):
        self.commit()
        self.write('docs/product.md')
        self.publish()
        self.write('services/ai_service/app/dirty.py')
        self.nightly_only = True
        out = self.root / 'unused'
        with patch.object(transfer, '_bundle') as bundle, patch.object(transfer, 'send') as send:
            for _ in range(2):
                result = transfer.transfer(TAG, out, None)
                self.assertEqual((result['state'], result['changed'], result['live_commit']),
                                 ('unchanged', [], self.live))
            with self.assertRaises(ValueError):
                transfer.transfer(TAG, out, 'old-token')
            self.assertFalse(out.exists())
            bundle.assert_not_called()
            send.assert_not_called()
        with redirect_stdout(io.StringIO()):
            self.assertEqual(plan.main(['--tag', TAG, '--require-change']), 3)

    def test_changes_in_intervening_commit_are_not_skipped(self):
        for name in self.paths:
            self.write(name, 'new')
        self.commit()
        self.write('apps/mobile/other.dart')
        self.publish()
        result = plan.plan(TAG)
        self.assertEqual(result['changed'], sorted(self.paths))
        self.assertEqual((result['state'], result['ci_run']), ('build_required', 12))
        with redirect_stdout(io.StringIO()):
            self.assertEqual(plan.main(['--tag', TAG, '--require-change']), 0)
        self.nightly_only = True
        with self.assertRaises(ValueError):
            plan.plan(TAG)
        self.nightly_only = False
        self.jobs.remove('Fresh migrations and pgTAP')
        with self.assertRaises(ValueError):
            plan.plan(TAG)

    def test_deleted_added_and_executable_inputs(self):
        deleted = 'services/ai_service/app/old.py'
        (self.repo / deleted).unlink()
        added = 'services/ai_service/app/new.py'
        self.write(added)
        script = 'scripts/prepare_coach_analysis_image.sh'
        self.git('config', 'core.filemode', 'false')
        self.git('update-index', '--chmod=+x', script)
        self.publish()
        self.assertEqual(plan.plan(TAG)['changed'], sorted([added, deleted, script]))

    def test_policy_must_be_present_and_exact_after_legacy_cutoff(self):
        (self.repo / plan.POLICY).unlink()
        missing = self.commit()
        with self.assertRaises(subprocess.CalledProcessError):
            plan.runtime(missing)
        self.write(plan.POLICY, 'services/ai_service/app\n')
        self.publish()
        with self.assertRaises(ValueError):
            plan.plan(TAG)

    def test_archive_omissions_symlinks_and_incomplete_tree_fail_closed(self):
        attr = 'services/.gitattributes'
        self.write(attr, '*.py export-ignore\n')
        with self.assertRaises(ValueError):
            plan.runtime(self.commit())
        (self.repo / attr).unlink()
        link = self.repo / 'services/ai_service/app/linked'
        link.symlink_to('sample')
        with self.assertRaises(ValueError):
            plan.runtime(self.commit())
        link.unlink()
        (self.repo / self.paths[0]).unlink()
        with self.assertRaises(ValueError):
            plan.runtime(self.commit())

    def test_bad_health_ci_or_refs_do_not_authorize_a_build_or_skip(self):
        self.publish()
        for attr, value in [('ready', False), ('protected', False), ('active', dict(self.active, status='bad')),
                            ('jobs', self.jobs[1:]), ('remote', self.remote.replace(self.head, 'a' * 40)),
                            ('remote', self.remote.replace('refs/tags/' + LIVE, 'refs/tags/stale'))]:
            with self.subTest(attr=attr), patch.object(self, attr, value), self.assertRaises(ValueError):
                plan.plan(TAG)
        with redirect_stderr(io.StringIO()):
            self.assertEqual(plan.main(['--tag', '../bad', '--require-change']), 1)
        with patch.object(plan, 'live_identity', side_effect=[self.active, dict(self.active, release_tag=TAG)]):
            with self.assertRaises(ValueError):
                plan.plan(TAG)
        with patch.object(plan, 'verify_refs', side_effect=[self.head, self.live]):
            with self.assertRaises(ValueError):
                plan.plan(TAG)

    def test_already_running_is_idempotent(self):
        self.publish()
        self.active.update(release_tag=TAG, release_sha=self.head)
        self.assertEqual(plan.plan(TAG)['state'], 'unchanged')


class OperatorCommands(unittest.TestCase):
    def setUp(self):
        self.decision = dict(state='build_required', tag=TAG, commit='a' * 40,
                             live_tag=LIVE, live_commit='b' * 40)
        self.hashes = dict(archive='c' * 64, manifest='d' * 64)
        self.active = dict(status='ok', release_tag=LIVE, release_sha='b' * 40)
        self.remote = self.enterContext(patch.object(subprocess, 'run'))
        self.digest = self.enterContext(patch.object(subprocess, 'check_output', side_effect=self.receipts))
        self.inspect = self.enterContext(patch.object(plan, 'plan', return_value=self.decision))
        self.identity = self.enterContext(patch.object(plan, 'live_identity', return_value=self.active))
        self.health = self.enterContext(patch.object(plan, 'check_host'))

    def receipts(self, cmd, **kwargs):
        base = '/srv/mylifegraph'
        prefix = plan.SSH + ['sudo', '-n', '/usr/bin/sha256sum', '--']
        self.assertEqual(cmd[:len(prefix)], prefix)
        paths = cmd[len(prefix):]
        self.assertIn(len(paths), (2, 3))
        self.assertEqual(paths, [f'{base}/incoming/mylifegraph-{TAG}.tar.gz',
                                 f'{base}/incoming/mylifegraph-{TAG}.source.json',
                                 f'{base}/releases/{TAG}/.mylifegraph-source-manifest.json'][:len(paths)])
        return ''.join(('c' if i == 0 else 'd') * 64 + '  ' + p + '\n' for i, p in enumerate(paths))

    def test_explicit_phases_only_run_the_reviewed_command(self):
        self.assertEqual(transfer.server_phase('prepare', self.decision, self.hashes), 'prepared')
        self.remote.assert_called_once()
        self.assertEqual(self.remote.call_args.args[0], plan.SSH + plan.PROJECT + ['prepare', TAG])
        self.health.assert_not_called()
        self.identity.return_value = dict(status='ok', release_tag=TAG, release_sha='a' * 40)
        self.assertEqual(transfer.server_phase('promote', self.decision, self.hashes), 'promoted')
        self.assertEqual(self.remote.call_count, 2)
        self.assertEqual(self.remote.call_args.args[0], plan.SSH + plan.PROJECT + ['promote', TAG])
        self.health.assert_called_once()

    def test_do_not_mutate_after_drift_or_missing_upload(self):
        for phase in ('prepare', 'promote'):
            self.inspect.return_value = dict(self.decision, live_commit='e' * 40)
            with self.assertRaises(ValueError):
                transfer.server_phase(phase, self.decision, self.hashes)
            self.inspect.return_value = self.decision
            with self.assertRaises(ValueError):
                transfer.server_phase(phase, self.decision, dict(self.hashes, manifest='f' * 64))
        with self.assertRaises(ValueError):
            transfer.server_phase('promote', dict(self.decision, tag=TAG + ' other'), self.hashes)
        self.remote.assert_not_called()

    def test_failed_phase_or_wrong_active_identity_never_reports_success(self):
        self.remote.side_effect = subprocess.CalledProcessError(1, 'fixture')
        with self.assertRaises(subprocess.CalledProcessError):
            transfer.server_phase('prepare', self.decision, self.hashes)
        self.identity.assert_not_called()
        self.remote.side_effect = None
        with self.assertRaises(ValueError):
            transfer.server_phase('promote', self.decision, self.hashes)
        self.health.assert_called_once()
