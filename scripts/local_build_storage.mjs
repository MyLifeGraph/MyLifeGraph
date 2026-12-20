// Maintenance of reproducible local test outputs only. Release storage is separate.
import { createHash } from 'node:crypto';
import { closeSync, existsSync, fstatSync, lstatSync, openSync, readSync, readdirSync, unlinkSync } from 'node:fs';
import { homedir } from 'node:os';
import { join, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';

export const project = fileURLToPath(new URL('../', import.meta.url));

export function checkBuildLocation(...paths) {
  const parked = resolve('/home/mylifegraph-matthias') + sep;
  if ([homedir(), ...paths].some(dir => (resolve(dir) + sep).startsWith(parked))) {
    throw new Error('Matthias VPS workspace is parked. Use the laptop or development VM.');
  }
}

export function localDirectory(root, ...parts) {
  let dir = root;
  for (const part of parts) {
    if (!/^[\w.-]+$/.test(part) || part === '..') throw new Error('Invalid local directory.');
    dir = join(dir, part);
    const stat = lstatSync(dir, { throwIfNoEntry: false });
    if (!stat) return null;
    if (!stat.isDirectory() || stat.isSymbolicLink()) throw new Error('Redirected local directory.');
  }
  return dir;
}

export function plainFile(path) {
  const stat = lstatSync(path);
  if (!stat.isFile() || stat.isSymbolicLink() || stat.nlink !== 1) throw new Error('Expected one ordinary file.');
  return stat;
}

export function localOnly(env = process.env) {
  return !env.GITHUB_ACTIONS && !env.CI && env.CI_NO_CACHE !== 'true';
}

// Do not inherit app credentials, signing variables or compiler flags.
export function toolEnvironment(env, extra = []) {
  const allowed = new Set(['PATH', 'SYSTEMROOT', 'WINDIR', 'COMSPEC', 'PATHEXT',
    'HOME', 'USERPROFILE', 'LOCALAPPDATA', 'APPDATA', 'TMP', 'TEMP', 'TMPDIR',
    'PUB_CACHE', 'FLUTTER_ROOT', ...extra]);
  return { ...Object.fromEntries(Object.entries(env).filter(([k]) => allowed.has(k.toUpperCase()))),
    FLUTTER_SUPPRESS_ANALYTICS: 'true' };
}

// Bound working memory even for large native libraries and APKs.
export function fileDigest(path, algorithm = 'sha256') {
  const hash = createHash(algorithm);
  const stat = plainFile(path);
  const buffer = Buffer.allocUnsafe(Math.min(stat.size, 256 * 1024));
  const fd = openSync(path, 'r');
  try {
    let count;
    while ((count = readSync(fd, buffer)) > 0) hash.update(buffer.subarray(0, count));
    return hash.digest('hex');
  } finally { closeSync(fd); }
}

export function withBuildLock(root, name, action) {
  checkBuildLocation(root);
  const file = join(root, name);
  const fd = openSync(file, 'wx');
  try {
    return action();
  } finally {
    try {
      const owner = fstatSync(fd, { bigint: true });
      const current = lstatSync(file, { bigint: true, throwIfNoEntry: false });
      if (!current?.isFile() || current.ino !== owner.ino || current.dev !== owner.dev ||
          current.nlink !== 1n || current.size !== 0n) throw new Error('Local build lock changed.');
      unlinkSync(file);
    } finally { closeSync(fd); }
  }
}

// Flutter test compiler keys variant kernels by MD5 of defines/compiler flags.
// Never target the unkeyed default, ordinary build outputs or unrecognized files.
function oldKernels(root, now) {
  const dir = localDirectory(root, 'apps', 'mobile', 'build', 'test_cache', 'build');
  if (!dir) return [];
  const files = [];
  for (const name of readdirSync(dir)) {
    if (!/^[a-f0-9]{32}\.cache\.dill\.track\.dill$/.test(name)) continue;
    const path = join(dir, name);
    const stat = plainFile(path);
    const fd = openSync(path, 'r');
    try {
      const magic = Buffer.alloc(4);
      if (readSync(fd, magic) !== 4 || magic.readUInt32BE() !== 0x90abcdef) continue;
    } finally { closeSync(fd); }
    files.push({ name, size: stat.size, mtime: stat.mtimeMs, ino: String(stat.ino) });
  }
  return files.sort((a, b) => b.mtime - a.mtime || a.name.localeCompare(b.name))
    .slice(2).filter(file => now - file.mtime >= 60 * 60 * 1000);
}

export function trimKernels(root, { apply = false, now = Date.now() } = {}) {
  const build = localDirectory(root, 'apps', 'mobile', 'build', 'test_cache');
  if (!build) return 0;
  const preview = oldKernels(root, now);
  const bytes = preview.reduce((n, file) => n + file.size, 0);
  if (preview.length) {
    console.log(JSON.stringify({ preview: 'flutter-test', bytes, files: preview.map(f => f.name) }));
  }
  if (!apply || !bytes) return bytes;
  return withBuildLock(build, '.mlg-kernels.lock', () => {
    if (JSON.stringify(oldKernels(root, now)) !== JSON.stringify(preview)) throw new Error('Test cache changed.');
    for (const file of preview) {
      const dir = localDirectory(root, 'apps', 'mobile', 'build', 'test_cache', 'build');
      const path = join(dir, file.name);
      const stat = plainFile(path);
      if (stat.size !== file.size || stat.mtimeMs !== file.mtime || String(stat.ino) !== file.ino) {
        throw new Error('Test kernel changed.');
      }
      unlinkSync(path);
    }
    return bytes;
  });
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const args = process.argv.slice(2);
  if (args.length > 1 || (args.length && args[0] !== '--apply')) throw new Error('Use --apply or no arguments.');
  if (localOnly() && existsSync(join(project, 'apps', 'mobile', 'pubspec.yaml'))) {
    const apply = args[0] === '--apply';
    console.log(JSON.stringify({ apply, kernelBytes: trimKernels(project, { apply }) }));
  }
}
