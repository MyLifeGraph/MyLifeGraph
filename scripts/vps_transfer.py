"""Preview by default. Upload, prepare and promote are separate explicit actions."""
import argparse
from contextlib import ExitStack
import fcntl
import hashlib
import json
import os
from pathlib import Path
import stat
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / 'deploy/vps/bin'
sys.path.insert(0, str(ROOT / 'scripts'))
import vps_plan

FILES = {'archive': ('tar.gz', 128 * 1024**2), 'manifest': ('source.json', 256 * 1024)}


def send(tag, kind, digest, stream):
    command = vps_plan.SSH + vps_plan.PROJECT + ['upload', tag, kind, digest]
    return json.loads(subprocess.check_output(command, stdin=stream, timeout=300))


def transfer(tag, directory, confirm, phase='upload'):
    vps_plan.check_workspace(directory)
    if not vps_plan.TAG.fullmatch(tag):
        raise ValueError('Expected an exact pilot RC tag')
    if phase not in ('upload', 'prepare', 'promote') or (phase != 'upload' and not confirm):
        raise ValueError('Each server phase needs the reviewed transfer confirmation')
    decision = vps_plan.plan(tag)
    if decision['state'] == 'unchanged':
        if confirm is not None:
            raise ValueError('Live state changed. No upload required, rerun preview')
        return decision
    if decision['state'] != 'build_required':
        raise ValueError('No verified build decision')
    return _bundle(tag, directory, confirm, decision, phase)


def verify_installed_hashes(tag, hashes, prepared):
    if not vps_plan.TAG.fullmatch(tag):
        raise ValueError('Invalid release identity')
    root = '/srv/mylifegraph'
    expected = {f'{root}/incoming/mylifegraph-{tag}.{suffix}': hashes[kind]
                for kind, (suffix, _) in FILES.items()}
    if prepared:
        expected[f'{root}/releases/{tag}/.mylifegraph-source-manifest.json'] = hashes['manifest']
    raw = subprocess.check_output(vps_plan.SSH + ['sudo', '-n', '/usr/bin/sha256sum', '--', *expected],
                                  stdin=subprocess.DEVNULL, text=True, timeout=60)
    if raw.splitlines() != [f'{digest}  {path}' for path, digest in expected.items()]:
        raise ValueError('Server artifacts differ from confirmed transfer')


def server_phase(phase, decision, hashes):
    tag = decision['tag']
    if phase not in ('prepare', 'promote') or not vps_plan.TAG.fullmatch(tag):
        raise ValueError('Unexpected server operation')
    verify_installed_hashes(tag, hashes, phase == 'promote')
    if vps_plan.plan(tag) != decision or decision['state'] != 'build_required':
        raise ValueError('Release plan changed before ' + phase)
    subprocess.run(vps_plan.SSH + vps_plan.PROJECT + [phase, tag], check=True,
                   stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, timeout=3000)
    verify_installed_hashes(tag, hashes, True)
    if phase == 'prepare':
        if vps_plan.live_identity() != dict(status='ok', release_tag=decision['live_tag'],
                                            release_sha=decision['live_commit']):
            raise ValueError('Running release changed during preparation')
        return 'prepared'
    vps_plan.check_host()
    if vps_plan.live_identity() != dict(status='ok', release_tag=tag, release_sha=decision['commit']):
        raise ValueError('Unexpected active release after promotion')
    return 'promoted'


def _bundle(tag, directory, confirm, decision, phase='upload'):
    if not directory.is_absolute() or directory.resolve() != directory or directory.is_relative_to(ROOT):
        raise ValueError('Use a canonical private output directory outside this checkout')
    if confirm is None:
        directory.mkdir(mode=0o700, exist_ok=True)
    owner = directory.lstat()
    if not stat.S_ISDIR(owner.st_mode) or owner.st_uid != os.getuid() or owner.st_mode & 0o077:
        raise ValueError('Require a private directory owned by this operator')
    # Only the preview builds a pair. All further actions bind its exact hashes.
    if confirm is None:
        subprocess.run(['bash', str(BIN / 'build_source_bundle.sh'), tag, str(directory)],
                       cwd=ROOT, check=True, stdout=sys.stderr)
    with ExitStack() as stack:
        fd = os.open(directory, os.O_RDONLY | os.O_DIRECTORY | os.O_NOFOLLOW)
        stack.callback(os.close, fd)
        if not os.path.samestat(owner, os.fstat(fd)):
            raise ValueError('Transfer directory changed')
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
        streams, hashes = {}, {}
        for kind, (suffix, limit) in FILES.items():
            path = f'mylifegraph-{tag}.{suffix}'
            # SSH reads the OS descriptor. Keep its offset identical to Python's.
            stream = stack.enter_context(os.fdopen(os.open(
                path, os.O_RDONLY | os.O_NOFOLLOW | os.O_NONBLOCK, dir_fd=fd), 'rb', buffering=0))
            meta = os.fstat(stream.fileno())
            if not (stat.S_ISREG(meta.st_mode) and meta.st_uid == os.getuid() and meta.st_nlink == 1
                    and not meta.st_mode & 0o022 and 0 < meta.st_size <= limit):
                raise ValueError('Invalid or oversized source input')
            streams[kind] = stream
            hashes[kind] = hashlib.file_digest(stream, 'sha256').hexdigest()
            stream.seek(0)
        manifest = json.load(streams['manifest'])
        streams['manifest'].seek(0)
        if manifest['release_tag'] != tag or manifest['source_archive']['sha256'] != hashes['archive']:
            raise ValueError('Mismatched release input')
        sha = manifest['release_sha']
        if sha != decision['commit'] or tag != decision['tag']:
            raise ValueError('Source pair differs from the verified Main commit')
        plan = dict(decision, sha256=hashes)
        token = hashlib.sha256(json.dumps(plan, sort_keys=True).encode()).hexdigest()
        if confirm is None:
            return dict(plan, state='preview', confirmation=token)
        if confirm != token:
            raise ValueError('Review the changed transfer plan')
        # Reproduce only this artifact from the independently checked GitHub tag.
        proof = json.loads(subprocess.check_output([
            sys.executable, '-IB', str(ROOT / 'scripts/vps_recovery_proof.py'), '--tag', tag,
        ], cwd=ROOT))
        if proof.get(tag) != [sha, hashes['archive']]:
            raise ValueError('Release differs from published tag')
        if phase != 'upload':
            return dict(plan, state=server_phase(phase, decision, hashes))
        if vps_plan.plan(tag) != decision:
            raise ValueError('Release plan changed before upload')
        for kind, stream in streams.items():
            digest = hashes[kind]
            receipt = send(tag, kind, digest, stream)
            if receipt != dict(state='uploaded', tag=tag, kind=kind, sha256=digest):
                raise ValueError('Incorrect upload receipt for ' + kind)
        return dict(plan, state='uploaded')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tag', required=True)
    parser.add_argument('--directory', type=Path, required=True)
    parser.add_argument('--confirm')
    parser.add_argument('--phase', choices=('upload', 'prepare', 'promote'), default='upload')
    args = parser.parse_args()
    try:
        print(json.dumps(transfer(args.tag, args.directory, args.confirm, args.phase), sort_keys=True))
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as exc:
        sys.exit(f'{args.phase} stopped. Verify server state before retrying. Keep the source pair. {exc}')
