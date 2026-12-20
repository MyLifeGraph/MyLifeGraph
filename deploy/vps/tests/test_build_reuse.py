import hashlib
import importlib.util
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
from unittest.mock import patch


ROOT = Path(__file__).resolve().parents[3]


def load(name, file):
    spec = importlib.util.spec_from_file_location(name, ROOT / file)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


recovery = load('vps_recovery_proof', 'scripts/vps_recovery_proof.py')
transfer = load('vps_transfer', 'scripts/vps_transfer.py')


class BuildReuse(unittest.TestCase):
    def test_direct_transfer_retry_and_exact_receipts(self):
        tag = 'v0.1.0-pilot.1-rc.3'
        sha = 'a' * 40
        with tempfile.TemporaryDirectory() as parent:
            path = Path(parent).resolve()
            archive = path / f'mylifegraph-{tag}.tar.gz'
            archive.write_bytes(b'fixture')
            digest = hashlib.sha256(archive.read_bytes()).hexdigest()
            marker = path / f'mylifegraph-{tag}.source.json'
            marker.write_text(json.dumps(dict(release_tag=tag, release_sha=sha,
                                             source_archive={'sha256': digest})))
            received = {}
            def receive(name, kind, expected, stream):
                data = stream.read()
                self.assertEqual(hashlib.sha256(data).hexdigest(), expected)
                self.assertEqual(received.setdefault(kind, data), data)
                return dict(state='uploaded', tag=name, kind=kind, sha256=expected)

            decision = dict(state='build_required', tag=tag, commit=sha, live_commit='c' * 40,
                            live_tag='v0.1.0-pilot.1-rc.2')
            with patch.object(transfer.vps_plan, 'plan', return_value=decision) as inspect, \
                    patch.object(transfer.subprocess, 'run') as build, \
                    patch.object(transfer.subprocess, 'check_output') as proof, \
                    patch.object(transfer, 'send') as send:
                with self.assertRaises(ValueError):
                    transfer.transfer('../invalid', path, None)
                build.assert_not_called()
                plan = transfer.transfer(tag, path, None)
                proof.assert_not_called()
                send.assert_not_called()
                token = plan['confirmation']
                for phase in ('prepare', 'promote', 'other'):
                    with self.assertRaises(ValueError):
                        transfer.transfer(tag, path, None, phase)
                with self.assertRaises(ValueError):
                    transfer.transfer(tag, path, 'wrong')
                proof.return_value = json.dumps({tag: [sha, 'b' * 64]})
                with self.assertRaises(ValueError):
                    transfer.transfer(tag, path, token)
                send.assert_not_called()
                proof.return_value = json.dumps({tag: [sha, digest]})
                moved = dict(decision, live_commit='d' * 40)
                for values in ([moved], [decision, moved], [dict(decision, commit='e' * 40)]):
                    inspect.side_effect = values
                    with self.assertRaises(ValueError):
                        transfer.transfer(tag, path, token)
                    send.assert_not_called()
                inspect.side_effect = None
                send.return_value = {'state': 'uploaded'}
                with self.assertRaises(ValueError):
                    transfer.transfer(tag, path, token)
                self.assertEqual(send.call_count, 1)
                def interrupt(*args):
                    if args[1] == 'manifest':
                        raise subprocess.TimeoutExpired('fixture', 1)
                    return receive(*args)
                send.side_effect = interrupt
                with self.assertRaises(subprocess.TimeoutExpired):
                    transfer.transfer(tag, path, token)
                self.assertEqual(set(received), {'archive'})
                send.side_effect = receive
                for _ in range(4):
                    self.assertEqual(transfer.transfer(tag, path, token)['state'], 'uploaded')
                    self.assertEqual(set(received), {'archive', 'manifest'})
                    self.assertEqual(set(path.iterdir()), {archive, marker})
                build.assert_called_once()
                with patch.object(transfer, 'server_phase', return_value='prepared') as phase:
                    self.assertEqual(transfer.transfer(tag, path, token, 'prepare')['state'], 'prepared')
                    phase.assert_called_once_with('prepare', decision, plan['sha256'])
                build.assert_called_once()
                archive.write_bytes(b'changed')
                with self.assertRaises(ValueError):
                    transfer.transfer(tag, path, token)
                archive.unlink()
                archive.symlink_to(marker)
                with self.assertRaises(OSError):
                    transfer.transfer(tag, path, token)

    def test_limit_proof_to_selected_installed_version(self):
        def fake(*args):
            if args[0] == 'remote':
                return 'https://github.com/MyLifeGraph/MyLifeGraph.git'
            if args[0] == 'ls-remote':
                return '123 refs/heads/main\n' + '\n'.join(
                    f'123 refs/tags/v0.1.0-pilot.1-rc.{i}{suffix}'
                    for i in range(1, 5) for suffix in ('', '^{}'))
            return '123'
        with patch.object(recovery, 'git', fake), patch.object(recovery, 'archive_digest') as digest:
            selected = 'v0.1.0-pilot.1-rc.3'
            self.assertEqual(list(recovery.recovery_proof([selected])), [selected])
            digest.assert_called_once_with(selected, '123')
            with self.assertRaises(ValueError):
                recovery.recovery_proof(['missing'])
