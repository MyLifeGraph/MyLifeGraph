#!/usr/bin/env bash
set -Eeuo pipefail

umask 077
export GIT_NO_REPLACE_OBJECTS=1

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." && pwd)"

fail() {
  printf 'Source bundle error: %s\n' "$1" >&2
  exit 1
}

[[ "$#" -eq 2 ]] || fail "usage: build_source_bundle.sh <rc-tag> <output-directory>"
release_tag="$1"
output_dir="$2"
[[ "$release_tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+-pilot\.[0-9]+-rc\.[0-9]+$ ]] ||
  fail "release tag must be an exact pilot RC tag"
[[ "$output_dir" = /* ]] || fail "output directory must be absolute"
for location in "$ROOT_DIR" "$HOME" "$output_dir"; do
  canonical="$(realpath -m -- "$location")"
  case "$canonical/" in
    /home/mylifegraph-matthias/*) fail "Matthias VPS workspace is parked. Build on the workstation." ;;
  esac
done

cd "$ROOT_DIR"
[[ -z "$(git status --porcelain=v1)" ]] || fail "checkout must be clean"
[[ "$(git cat-file -t "refs/tags/$release_tag" 2>/dev/null || true)" == "tag" ]] ||
  fail "release tag must exist and be annotated"
release_sha="$(git rev-parse --verify "refs/tags/$release_tag^{commit}")"
[[ "$(git rev-parse HEAD)" == "$release_sha" ]] ||
  fail "HEAD must be the exact release tag SHA"
git rev-parse --verify refs/remotes/origin/main >/dev/null 2>&1 ||
  fail "origin/main must exist; fetch and review remote state first"
[[ "$(git rev-parse --verify refs/remotes/origin/main)" == "$release_sha" ]] ||
  fail "new release tag must match the reviewed origin/main tip"

mkdir -p "$output_dir"
resolved_output="$(realpath -e "$output_dir")"
case "$resolved_output/" in
  "$ROOT_DIR"/*) fail "output directory must be outside the repository" ;;
esac

archive_name="mylifegraph-${release_tag}.tar.gz"
manifest_name="mylifegraph-${release_tag}.source.json"
archive_path="$resolved_output/$archive_name"
manifest_path="$resolved_output/$manifest_name"
exec 8<"$resolved_output"
flock -n 8 || fail "output directory already in use"
# A complete archive and manifest plus filesystem/temporary overhead. The
# output inventory is never evicted to satisfy these limits.
python3 -IB - "$resolved_output" <<'PY'
import os
from pathlib import Path
import shutil
import sys

output = Path(sys.argv[1])
volumes = {output: 0}
if os.environ.get("WSL_DISTRO_NAME") or "microsoft" in os.uname().release.lower():
    volumes[Path("/mnt/c")] = 150_000_000_000
for target, reserve in volumes.items():
    if shutil.disk_usage(target).free < reserve + 160 * 1024**2:
        sys.exit("Insufficient source bundle staging space")
PY
for target in "$archive_path" "$manifest_path"; do
  [[ ! -L "$target" && ( ! -e "$target" || ( -f "$target" && "$(stat -c %h "$target")" == 1 ) ) ]] ||
    fail "unsafe existing release output"
done
[[ ! -e "$manifest_path" || -f "$archive_path" ]] || fail "manifest without archive"
temporary="$(mktemp -d "$resolved_output/.${release_tag}.XXXXXX")"
temporary_archive="$temporary/$archive_name"
temporary_manifest="$temporary/$manifest_name"
cleanup() {
  rm -f -- "$temporary_archive" "$temporary_manifest"
  rmdir -- "$temporary"
}
trap cleanup EXIT

runtime_paths="$(git show "$release_sha:deploy/vps/runtime-paths.txt")"
mapfile -t paths <<< "$runtime_paths"
for path in "${paths[@]}"; do
  [[ "$path" =~ ^[a-zA-Z0-9_][a-zA-Z0-9_./-]*$ && "$path" != *..* ]] ||
    fail "invalid runtime path"
done
grep -Fxq 'scripts/prepare_coach_analysis_image.sh' <<< "$runtime_paths" ||
  fail "missing Coach image builder"
(
  ulimit -f 131072
  git -c core.autocrlf=false --literal-pathspecs archive \
    --format=tar.gz \
    --prefix="mylifegraph-${release_tag}/" \
    --output="$temporary_archive" \
    "$release_sha" -- "${paths[@]}"
)
commit_epoch="$(git show -s --format=%ct "$release_sha")"
created_at="$(python3 - "$commit_epoch" <<'PY'
from datetime import UTC, datetime
import sys

print(datetime.fromtimestamp(int(sys.argv[1]), UTC).strftime("%Y-%m-%dT%H:%M:%SZ"))
PY
)"
python3 "$ROOT_DIR/deploy/vps/bin/release_manifest.py" create \
  --repo-root "$ROOT_DIR" \
  --archive "$temporary_archive" \
  --tag "$release_tag" \
  --sha "$release_sha" \
  --created-at "$created_at" \
  --output "$temporary_manifest"
python3 "$ROOT_DIR/deploy/vps/bin/release_manifest.py" verify \
  --archive "$temporary_archive" --manifest "$temporary_manifest" --expected-tag "$release_tag"
(( $(stat -c %s -- "$temporary_archive") <= 134217728 &&
   $(stat -c %s -- "$temporary_manifest") <= 262144 )) || fail "bundle exceeds upload limits"
chmod 0644 "$temporary_archive" "$temporary_manifest"
# The manifest is the commit marker. Under the directory lock a restart can
# finish an exact orphan archive, but cannot overwrite or adopt a different one.
for name in "$archive_name" "$manifest_name"; do
  destination="$resolved_output/$name"
  if [[ -e "$destination" ]]; then
    cmp -s -- "$temporary/$name" "$destination" || fail "immutable output differs"
  else
    mv -nT -- "$temporary/$name" "$destination"
    [[ ! -e "$temporary/$name" ]] || fail "concurrent output appeared"
  fi
done
printf 'Created immutable source bundle: %s\n' "$archive_path"
printf 'Created source manifest: %s\n' "$manifest_path"
