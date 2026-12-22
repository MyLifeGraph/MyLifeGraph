"""Read-only Main versus running pilot comparison. Never builds or promotes."""
import argparse
from functools import lru_cache
import json
import os
from pathlib import Path
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
REPO = 'MyLifeGraph/MyLifeGraph'
TAG = re.compile(r'v0\.1\.0-pilot\.1-rc\.[1-9][0-9]*')
SHA = re.compile('[0-9a-f]{40}')
# Last known full-tree release, before scoped source bundles. Only ancestors
# of this exact commit may omit the runtime inventory.
LEGACY = '68661ebe25a6fc8c8fc51659541040d043961420'
POLICY = 'deploy/vps/runtime-paths.txt'
INPUTS = (
    'docs/current-contracts.json', 'scripts/prepare_coach_analysis_image.sh',
    'services/ai_service/app', 'services/ai_service/coach_analysis',
    'services/ai_service/pyproject.toml', 'services/ai_service/requirements.txt',
    'supabase/migrations',
)
TARGET = 'mylifegraph'
PARKED_HOME = Path('/home/mylifegraph-matthias')


def check_workspace(*paths):
    for path in (ROOT, Path.home(), *paths):
        if path.resolve().is_relative_to(PARKED_HOME):
            raise ValueError('Matthias VPS workspace is parked. Run releases from the workstation.')


def operator_clients():
    # WSL operators can use the existing Windows alias, keys and known_hosts.
    # Never switch clients after an authentication or host-key failure.
    windows = Path('/mnt/c/Windows/System32/OpenSSH/ssh.exe')
    github_cli = Path('/mnt/c/Program Files/GitHub CLI/gh.exe')
    if (sys.platform == 'linux' and os.environ.get('WSL_INTEROP')
            and not (Path.home() / '.ssh/config').exists() and windows.is_file()):
        return str(windows), str(github_cli) if github_cli.is_file() else 'gh'
    return 'ssh', 'gh'


SSH_CLIENT, GH_CLIENT = operator_clients()
# Check the effective login and host in the same shell as each operation,
# including binary uploads. The guard must leave stdin and stdout untouched.
REMOTE_GUARD = 'test "$(/usr/bin/id -un)" = ops && test "$(/usr/bin/hostname -s)" = openclaw-01 && exec'
SSH = [SSH_CLIENT, '-T', '-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=yes',
       '-o', 'UpdateHostKeys=no', '-o', 'ForwardAgent=no', '-o', 'ClearAllForwardings=yes',
       '-o', 'ControlMaster=no', '-o', 'ControlPath=none', '-o', 'ConnectTimeout=12',
       '-l', 'ops', TARGET, REMOTE_GUARD]
PROJECT = ['sudo', '-n', '/usr/local/sbin/mylifegraph-project']
HEALTH = ['/usr/bin/curl', '--noproxy', "'*'", '-fsS', '--max-time', '8',
          'http://127.0.0.1:8000/v1/health']


def git(*args):
    return subprocess.check_output(
        ['git', '--no-replace-objects', '--literal-pathspecs', *args], cwd=ROOT,
        stdin=subprocess.DEVNULL, timeout=60, encoding='utf-8',
    ).rstrip('\n')


def read_json(command, timeout=30):
    data = subprocess.check_output(command, cwd=ROOT, stdin=subprocess.DEVNULL, timeout=timeout)
    if not data.strip():
        raise ValueError(f'No verification output from {Path(command[0]).name}')
    result = json.loads(data)
    if not isinstance(result, dict):
        raise ValueError('Invalid verification response')
    return result


def github(path):
    return read_json([GH_CLIENT, 'api', '--hostname', 'github.com', f'repos/{REPO}/{path}'])


def live_identity():
    health = read_json(SSH + HEALTH)
    if (set(health) != {'status', 'release_tag', 'release_sha'} or health['status'] != 'ok'
            or not TAG.fullmatch(health['release_tag']) or not SHA.fullmatch(health['release_sha'])):
        raise ValueError('Unexpected running release identity')
    return health


def verify_refs(tag, active):
    if git('remote', 'get-url', 'origin') not in {
        f'https://github.com/{REPO}.git', f'https://github.com/{REPO}', f'git@github.com:{REPO}.git',
    }:
        raise ValueError('Unexpected origin')
    main = git('rev-parse', '--verify', 'refs/remotes/origin/main')
    tags = {'refs/tags/' + tag: main, 'refs/tags/' + active['release_tag']: active['release_sha']}
    if not SHA.fullmatch(main) or (tag == active['release_tag'] and main != active['release_sha']):
        raise ValueError('Invalid Main or reused release tag')
    remote = git('ls-remote', 'origin', 'refs/heads/main', *tags, *(ref + '^{}' for ref in tags))
    refs = {ref: sha for sha, ref in (line.split() for line in remote.splitlines())}
    if refs.get('refs/heads/main') != main:
        raise ValueError('Refresh and review origin/main first')
    for ref, sha in tags.items():
        if (git('cat-file', '-t', ref) != 'tag' or git('rev-parse', '--verify', ref) != refs.get(ref)
                or git('rev-parse', '--verify', ref + '^{commit}') != sha or refs.get(ref + '^{}') != sha):
            raise ValueError('Release tag missing, moved or mismatched')
    if active['release_sha'] not in git('rev-list', '--first-parent', main).splitlines():
        raise ValueError('Running release is not on the Main first-parent history')
    return main


def checked_run(query, sha, events):
    runs = github(query)['workflow_runs']
    if not runs:
        raise ValueError('Run full CI on the exact Main commit first')
    run = runs[0]
    if (run['head_sha'] != sha or run['head_branch'] != 'main' or run['head_repository']['full_name'] != REPO
            or run['path'] != '.github/workflows/ci.yml' or run['status'] != 'completed'
            or run['conclusion'] != 'success' or run['event'] not in events
            or type(run['id']) is not int):
        raise ValueError('Latest Main verification is incomplete or failed')
    return run


def check_ci(sha, needs_build):
    branch = github('branches/main')
    if branch['protected'] is not True or branch['commit']['sha'] != sha:
        raise ValueError('Main is unprotected or changed')
    query = f'actions/workflows/ci.yml/runs?branch=main&head_sha={sha}&per_page=1'
    run = checked_run(query, sha, ('schedule', 'workflow_dispatch'))
    # A scheduled run omits Web and database. Require complete evidence for
    # a new backend even if a later nightly run is also green.
    if needs_build and run['event'] != 'workflow_dispatch':
        run = checked_run(query + '&event=workflow_dispatch', sha, ('workflow_dispatch',))
    result = github(f"actions/runs/{run['id']}/jobs?per_page=100")
    jobs = {job['name']: job['conclusion'] for job in result['jobs']}
    required = {'Classify changed paths', 'Docs and visual contracts', 'Complete FastAPI test suite',
                'Flutter and Android verification', 'Full browser E2E'}
    if run['event'] == 'workflow_dispatch':
        required.update(('Flutter debug web build', 'Fresh migrations and pgTAP'))
    if len(jobs) != result['total_count'] or any(jobs.get(name) != 'success' for name in required):
        raise ValueError('Main verification jobs missing or unsuccessful')
    return run['id']


@lru_cache(maxsize=2)  # Git objects only. Never cache refs, CI or host state.
def runtime(sha):
    if git('ls-tree', '--name-only', sha, '--', POLICY):
        if tuple(git('show', sha + ':' + POLICY).splitlines()) != INPUTS:
            raise ValueError('Runtime path policy changed, review coverage first')
    else:
        git('merge-base', '--is-ancestor', sha, LEGACY)
    # Entries include mode, object type, content id and path. Compare against
    # live, not against the latest APK or just the previous Git commit.
    tree = git('ls-tree', '-r', '-z', sha, '--', *INPUTS)
    files = {}
    for entry in tree.rstrip('\0').split('\0'):
        metadata, name = entry.split('\t', 1)
        if not re.fullmatch(r'100(?:644|755) blob [0-9a-f]{40}', metadata):
            raise ValueError('Unsupported runtime file type')
        files[name] = metadata
    if not all(any(name == path or name.startswith(path + '/') for name in files) for path in INPUTS):
        raise ValueError('Missing runtime inputs')
    attributes = git('ls-tree', '-r', '--name-only', sha).splitlines()
    for name in attributes:
        if name == '.gitattributes' or name.endswith('/.gitattributes'):
            if any(path.startswith(name.removesuffix('.gitattributes')) or name.startswith(path + '/')
                   for path in INPUTS):
                if re.search(r'export-(ignore|subst)|filter=|working-tree-encoding=', git('show', sha + ':' + name)):
                    raise ValueError('Review runtime archive attributes')
    return files


def check_host():
    if read_json(SSH + PROJECT + ['check'], timeout=180) != {
            'state': 'passed', 'public_api_and_coach_ready': True}:
        raise ValueError('VPS check failed')


def plan(tag):
    check_workspace()
    if not TAG.fullmatch(tag):
        raise ValueError('Expected an exact pilot RC tag')
    active = live_identity()
    main = verify_refs(tag, active)
    current, wanted = runtime(active['release_sha']), runtime(main)
    changed = sorted(name for name in current.keys() | wanted.keys() if current.get(name) != wanted.get(name))
    run_id = check_ci(main, bool(changed))
    check_host()
    if live_identity() != active or verify_refs(tag, active) != main:
        raise ValueError('Running release or Main changed during verification')
    return dict(state='build_required' if changed else 'unchanged', target=TARGET, tag=tag, commit=main,
                live_tag=active['release_tag'], live_commit=active['release_sha'], ci_run=run_id,
                runtime_files=len(wanted), changed=changed)


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tag', required=True)
    parser.add_argument('--require-change', action='store_true',
                        help='Exit 3 for unchanged inputs. Only a verified change returns zero.')
    args = parser.parse_args(argv)
    try:
        result = plan(args.tag)
        print(json.dumps(result, sort_keys=True))
        return 3 if args.require_change and result['state'] != 'build_required' else 0
    except (ValueError, KeyError, TypeError, OSError, subprocess.SubprocessError) as exc:
        print(f'Verification stopped. No deployment decision. {exc}', file=sys.stderr)
        return 1


if __name__ == '__main__':
    sys.exit(main())
