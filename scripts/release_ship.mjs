// Explicit operator phases. GitHub is the state store, no local credentials or daemon.
import {execFileSync} from 'node:child_process';
import {mkdtempSync, mkdirSync} from 'node:fs';
import {resolve, join} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {readBundle, REPOSITORY} from './local_release_retention.mjs';
import {guidesOnly} from './verify_affected.mjs';
import {finalizePublished} from './finalize_published_release.mjs';

const run = (bin, ...args) => execFileSync(bin, args, {encoding:'utf8', windowsHide:true}).trim();
// Use the same signed-in gh executable as the PR and release API calls.
// Scope the override to this command and host. Never write credential config.
const git = (...args) => run('git', '--no-replace-objects',
  '-c','credential.https://github.com.helper=',
  '-c','credential.https://github.com.helper=!gh auth git-credential', ...args);
const gh = (...args) => run('gh', ...args, '--repo', REPOSITORY);
const api = path => JSON.parse(run('gh','api','repos/' + REPOSITORY + '/' + path));
const check = (ok, message) => { if (!ok) throw Error(message); };

export function validateMerge(pr, main, head) {
  check(pr.base.ref === 'main' && pr.base.repo.full_name === REPOSITORY &&
    pr.head.repo.full_name === REPOSITORY && pr.head.sha === head &&
    pr.state === 'closed' && pr.merged && pr.merge_commit_sha === main,
    'Only the reviewed PR at the protected Main tip is eligible');
}

function docDiff(base, head) {
  const paths = execFileSync('git', ['--no-replace-objects','diff','--no-renames',
    '--name-only','-z',base,head], {encoding:'utf8', windowsHide:true}).split('\0');
  return paths.pop() === '' && guidesOnly(paths);
}

export async function ship([phase, tag, ref, arg, ...rest]) {
  const docs = tag === 'docs' && ['pr','merge'].includes(phase);
  check((docs || /^v0\.1\.0-pilot\.1-rc\.[1-9]\d*$/.test(tag)) && !rest.length,
    'Usage: release:ship -- pr TAG|docs TITLE | merge TAG|docs PR | publish TAG PR CLEAN_OUTPUT_DIR');
  check(git('remote','get-url','origin') === 'https://github.com/' + REPOSITORY + '.git' &&
    !git('status','--porcelain'), 'Use clean MyLifeGraph HTTPS checkout');
  const head = git('rev-parse','HEAD');
  const branch = git('branch','--show-current');
  check(branch && branch !== 'main', 'Use the authorized feature branch');
  const tip = () => {
    const main = api('branches/main');
    check(main.protected, 'Unprotected Main');
    return main.commit.sha;
  };
  if (phase === 'pr') {
    check(ref && !arg, 'Supply a PR title');
    const base = tip();
    git('merge-base','--is-ancestor',base,head);
    if (docs) check(docDiff(base,head), 'Expected only documentation changes');
    git('diff','--check',base,head);
    git('push','origin','HEAD:refs/heads/' + branch);
    const existing = JSON.parse(gh('pr','list','--base','main','--head',branch,'--json','url'));
    console.log(existing[0]?.url ?? gh('pr','create','--draft','--base','main','--head',branch,
      '--title',ref,'--body',docs ? 'Documentation only.' : 'Candidate for ' + tag + '. Verify required checks before promotion.'));
    return;
  }
  check(['merge','publish'].includes(phase) && /^[1-9]\d*$/.test(ref), 'Expected phase and PR number');
  const pull = () => api('pulls/' + ref);
  let pr = pull();
  check(pr.head.repo.full_name === REPOSITORY && pr.head.sha === head &&
    pr.head.ref === branch && pr.base.ref === 'main', 'PR drift');
  if (phase === 'merge' && !pr.merged) {
    const base = tip();
    git('merge-base','--is-ancestor',base,head);
    const guides = docDiff(base,head);
    if (docs) check(guides, 'Expected only documentation changes');
    if (!guides) check(!git('ls-remote','origin','refs/tags/' + tag), 'Tag already exists');
    gh('pr','checks',ref,'--required');
    if (pr.draft) gh('pr','ready',ref);
    check(tip() === base, 'Main moved before merge');
    gh('pr','merge',ref,'--merge','--match-head-commit',head);
    pr = pull();
  }
  const main = tip();
  validateMerge(pr,main,head);
  git('fetch','origin','main');
  check(git('rev-parse','origin/main') === main && git('rev-parse', main + '^2') === head &&
    git('rev-parse',main + '^{tree}') === git('rev-parse',head + '^{tree}'), 'Merge tree drift');
  if (phase === 'merge' && docDiff(main + '^1',main)) {
    console.log('Documentation merged on protected Main',main,'(no dispatch or tag)');
    return;
  }
  check(!docs, 'Expected only documentation changes');
  const remoteTag = () => git('ls-remote','origin','refs/tags/' + tag, 'refs/tags/' + tag + '^{}');
  const runs = (workflow, event) => api('actions/workflows/' + workflow +
    '/runs?head_sha=' + main + '&event=' + event + '&per_page=30').workflow_runs;
  if (phase === 'merge') {
    const prior = runs('ci.yml','workflow_dispatch').find(r => r.head_branch === 'main');
    if (!prior) gh('workflow','run','ci.yml','--ref','main','-f','reuse_pr=true');
    else check(prior.status !== 'completed' || prior.conclusion === 'success', 'Resolve failed Main CI first');
    if (!remoteTag()) {
      check(tip() === main, 'Main moved before tag');
      if (!git('tag','--list',tag)) git('tag','-a',tag,main,'-m','MyLifeGraph ' + tag);
      check(git('cat-file','-t','refs/tags/' + tag) === 'tag' &&
        git('rev-parse','refs/tags/' + tag + '^{commit}') === main,'Conflicting local tag');
      git('push','origin','refs/tags/' + tag);
    }
  }
  check(remoteTag().split('\n').includes(main + '\trefs/tags/' + tag + '^{}'), 'Annotated tag drift');
  console.log('Protected Main', main, tag);
  if (phase === 'merge') return;
  check(arg, 'Verified deployment and a private output directory are required');
  const dir = resolve(arg);
  const ci = runs('ci.yml','workflow_dispatch').find(r => r.head_branch === 'main');
  const apk = runs('pilot-release-apk.yml','push').find(r => r.head_branch === tag);
  check([ci,apk].every(r => r?.conclusion === 'success' && r.head_sha === main &&
    r.head_repository.full_name === REPOSITORY), 'Wait for successful Main verification and signing');
  mkdirSync(dir, {recursive:true, mode:0o700});
  const source = mkdtempSync(join(dir,tag + '-'));
  console.log('Verified candidate location:', source);
  const started = performance.now();
  const downloader = fileURLToPath(new URL('./release_download.py',import.meta.url));
  run('python3','-IB',downloader,String(apk.id),tag,main,source);
  const assets = await readBundle(source,tag,main);
  console.log('Verified download seconds:',Math.round((performance.now()-started)/1000));
  check(tip() === main, 'Main drift before publication');
  check(remoteTag().split('\n').includes(main + '\trefs/tags/' + tag + '^{}'), 'Tag drift before publication');
  const upload = performance.now();
  gh('release','create',tag,'--verify-tag','--latest','--generate-notes','--title',
    'MyLifeGraph ' + tag.split('-').at(-1).toUpperCase().replace('.', '') + ' - ' + pr.title,
    ...Object.keys(assets).map(name => join(source,name)));
  console.log('Published',tag,new Date().toISOString(),'upload seconds:',Math.round((performance.now()-upload)/1000));
  await finalizePublished(['--source',source,'--tag',tag,'--sha',main]);
  console.log('Finalized',tag,new Date().toISOString());
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href)
  ship(process.argv.slice(2)).catch(error => {console.error(error.message);process.exitCode=1;});
