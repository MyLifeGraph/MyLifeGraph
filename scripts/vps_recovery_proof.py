"""Reproduce the canonical VPS source hashes without writing transfer copies."""
import argparse
import hashlib
import json
import re
import subprocess


def git(*args):
    return subprocess.check_output(['git', '--no-replace-objects', *args], text=True).strip()


PATHS_FILE = 'deploy/vps/runtime-paths.txt'


def archive_digest(name, sha):
    # Historical tags predate the server-only bundle and need the complete tree.
    paths = []
    if git('ls-tree', '--name-only', sha, '--', PATHS_FILE):
        paths = git('show', sha + ':' + PATHS_FILE).splitlines()
        if not paths or any('..' in p or not re.fullmatch(r'[a-zA-Z0-9_][a-zA-Z0-9_./-]*', p)
                            for p in paths):
            raise ValueError('Invalid runtime path list')
    with subprocess.Popen(['git', '--no-replace-objects', '-c', 'core.autocrlf=false', '--literal-pathspecs',
                           'archive', '--format=tar.gz', '--prefix=mylifegraph-' + name + '/',
                           sha, '--', *paths], stdout=subprocess.PIPE) as archive:
        digest = hashlib.file_digest(archive.stdout, 'sha256').hexdigest()
        if archive.wait():
            raise ValueError('Cannot reproduce ' + name)
    return digest


def recovery_proof(selected=None):
    if git('remote', 'get-url', 'origin') not in {
        'https://github.com/MyLifeGraph/MyLifeGraph.git',
        'https://github.com/MyLifeGraph/MyLifeGraph',
        'git@github.com:MyLifeGraph/MyLifeGraph.git',
    }:
        raise ValueError('Unexpected recovery remote')
    refs = {ref: sha for sha, ref in (line.split() for line in git(
        'ls-remote', 'origin', 'refs/heads/main', 'refs/tags/v0.1.0-pilot.1-rc.*'
    ).splitlines())}
    main = refs['refs/heads/main']
    if git('rev-parse', 'origin/main') != main:
        raise ValueError('Refresh and review origin/main first')
    proof = {}
    for ref, sha in sorted(refs.items()):
        if not re.fullmatch(r'refs/tags/v0\.1\.0-pilot\.1-rc\.[1-9][0-9]*\^\{\}', ref):
            continue
        tag = ref.removesuffix('^{}')
        name = tag.removeprefix('refs/tags/')
        if selected is not None and name not in selected:
            continue
        if git('rev-parse', tag) != refs[tag] or git('rev-parse', ref) != sha:
            raise ValueError(f'Tag changed: {name}')
        git('merge-base', '--is-ancestor', sha, main)
        if re.search(r'^160000 ', git('ls-tree', '-r', sha), re.M):
            raise ValueError('Review submodule recovery separately')
        if 'filter=lfs' in git('show', sha + ':.gitattributes'):
            raise ValueError('Review LFS recovery separately')
        proof[name] = [sha, archive_digest(name, sha)]
    if selected is not None and set(proof) != set(selected):
        raise ValueError('Missing or invalid annotated release tag')
    return proof


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--tag', action='append', help='Limit reproduction to this installed candidate (repeatable)')
    print(json.dumps(recovery_proof(parser.parse_args().tag), sort_keys=True))
