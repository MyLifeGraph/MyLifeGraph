// Explicit operator phases. GitHub is the state store, no local credentials or daemon.
import {execFileSync} from 'node:child_process';
import {mkdtempSync, mkdirSync} from 'node:fs';
import {resolve, join} from 'node:path';
import {fileURLToPath, pathToFileURL} from 'node:url';
import {readBundle, REPOSITORY} from './local_release_retention.mjs';
import {guidesOnly} from './verify_affected.mjs';
import {setTimeout as delay} from 'node:timers/promises';
import {cleanupVercel, finalizePublished} from './finalize_published_release.mjs';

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


const origin = 'https://github.com/' + REPOSITORY + '.git';

export function cleanupBranch(pr, main, {git: g = git, api: read = api, gh: hub = gh} = {}) {
  const {ref: branch, sha: head} = pr.head;
  validateMerge(pr, main, head);
  check(/^(chore|docs|feat|feature|fix|perf|refactor|test|codex|release)\/[a-zA-Z0-9][a-zA-Z0-9._/-]*$/.test(branch)
    && /^[a-f0-9]{40}$/.test(head), 'Outside working branch scope');
  const ref = 'refs/heads/' + branch;
  const tracking = 'refs/remotes/origin/' + branch;
  g('check-ref-format',ref);
  const local = name => g('for-each-ref','--format=%(objectname) %(refname) %(symref)',name)
    .split('\n').find(line => line.split(' ')[1] === name);
  const exact = name => {
    const row = local(name);
    check(!row || row.trim() === head + ' ' + name, 'Local ref changed');
    return !!row;
  };
  const attached = () => g('worktree','list','--porcelain').split('\n').includes('branch ' + ref);
  const remote = () => g('ls-remote','--heads','origin',ref);
  check(g('remote','get-url','--push','--all','origin') === origin &&
    g('remote','get-url','--all','origin') === origin, 'Unexpected remote');
  const current = g('branch','--show-current');
  check(!g('status','--porcelain') && (current === branch && g('rev-parse','HEAD') === head ||
    !current && g('rev-parse','HEAD') === main), 'Unsafe checkout');
  check(g('rev-parse',main+'^2') === head && g('rev-parse',main+'^{tree}') === g('rev-parse',head+'^{tree}'),
    'Not the merged tree');
  exact(ref);
  exact(tracking);
  const existing = remote();
  if (existing) {
    check(existing === head + '\t' + ref, 'Remote ref changed');
    const info = read('branches/' + encodeURIComponent(branch));
    check(info.name === branch && info.protected === false && info.commit.sha === head, 'Protected or changed branch');
  }
  const open = JSON.parse(hub('pr','list','--state','open','--limit','100','--json','headRefName,baseRefName'));
  check(Array.isArray(open) && open.length < 100 && open.every(p => p.headRefName && p.baseRefName &&
    ![p.headRefName,p.baseRefName].includes(branch)), 'Open PR or incomplete PR inventory');
  const base = read('branches/main');
  check(base.protected && base.commit.sha === main, 'Main changed');
  if (current) {
    check(g('branch','--show-current') === branch && g('rev-parse','HEAD') === head &&
      !g('status','--porcelain'), 'Checkout changed during verification');
    g('switch','--detach',main);
  }
  check(!attached() && !g('status','--porcelain'), 'Working branch in use');
  exact(ref);
  if (existing) {
    // A compare-and-delete lease only. Never update a remote branch or push tags.
    g('push','--no-follow-tags','--force-with-lease=' + ref + ':' + head,'origin',':' + ref);
  }
  check(!remote(), 'Remote branch still present');
  if (exact(tracking)) g('update-ref','--no-deref','-d',tracking,head);
  check(!attached(), 'Branch in another worktree');
  if (exact(ref)) g('branch','-d','--',branch);
  check(!local(ref) && !local(tracking), 'Local cleanup incomplete');
  console.log('Merged branch cleanup complete',branch,head);
}

export async function waitForVercel(main, read = api, sleep = delay) {
  for (let attempt=0; attempt<40; attempt++) {
    const result = read('commits/' + main + '/status');
    check(result.sha === main, 'Status SHA mismatch');
    const status = result.statuses.find(s => s.context === 'Vercel');
    if (status?.state === 'success') return;
    check(!status || status.state === 'pending', 'Vercel failed; cleanup paused');
    await sleep(10000);
  }
  throw Error('Vercel not confirmed; cleanup paused');
}

function docDiff(base, head) {
  const paths = execFileSync('git', ['--no-replace-objects','diff','--no-renames',
    '--name-only','-z',base,head], {encoding:'utf8', windowsHide:true}).split('\0');
  return paths.pop() === '' && guidesOnly(paths);
}

export async function ship([phase, tag, ref, arg, ...rest]) {
  if (phase === 'cleanup') {
    check(!ref && !arg, 'Supply only the PR number');
    ref = tag;
    tag = 'no-release';
  }
  const docs = tag === 'docs';
  const noRelease = docs || tag === 'no-release';
  check(((noRelease && phase !== 'publish') || /^v0\.1\.0-pilot\.1-rc\.[1-9]\d*$/.test(tag)) && !rest.length && (!arg || phase === 'publish'),
    'Usage: release:ship -- pr TAG|docs|no-release TITLE | merge TAG|docs|no-release PR | cleanup PR | publish TAG PR CLEAN_OUTPUT_DIR');
  check(git('remote','get-url','--all','origin') === origin && git('remote','get-url','--push','--all','origin') === origin &&
    !git('status','--porcelain'), 'Use clean MyLifeGraph HTTPS checkout');
  const checkout = git('rev-parse','HEAD');
  const branch = git('branch','--show-current');
  check(branch !== 'main', 'Use the authorized feature branch');
  const tip = () => {
    const main = api('branches/main');
    check(main.protected, 'Unprotected Main');
    return main.commit.sha;
  };
  if (phase === 'pr') {
    const head = checkout;
    check(branch && ref && !arg, 'Supply a PR title');
    const base = tip();
    git('merge-base','--is-ancestor',base,head);
    if (docs) check(docDiff(base,head), 'Expected only documentation changes');
    git('diff','--check',base,head);
    git('push','origin','HEAD:refs/heads/' + branch);
    const existing = JSON.parse(gh('pr','list','--base','main','--head',branch,'--json','url'));
    console.log(existing[0]?.url ?? gh('pr','create','--draft','--base','main','--head',branch,
      '--title',ref,'--body',docs ? 'Documentation only.' : noRelease ? 'No release or tag.' : 'Candidate for ' + tag + '. Verify required checks before promotion.'));
    return;
  }
  check(['merge','publish','cleanup'].includes(phase) && /^[1-9]\d*$/.test(ref), 'Expected phase and PR number');
  const pull = () => api('pulls/' + ref);
  let pr = pull();
  const head = pr.head.sha;
  check(pr.head.repo.full_name === REPOSITORY && pr.base.repo.full_name === REPOSITORY &&
    pr.base.ref === 'main' && (branch ? pr.head.ref === branch && checkout === head :
      pr.merged && checkout === pr.merge_commit_sha), 'PR drift');
  if (phase === 'merge' && !pr.merged) {
    const base = tip();
    git('merge-base','--is-ancestor',base,head);
    const guides = docDiff(base,head);
    if (docs) check(guides, 'Expected only documentation changes');
    if (!guides && !noRelease) check(!git('ls-remote','origin','refs/tags/' + tag), 'Tag already exists');
    gh('pr','checks',ref,'--required');
    if (pr.draft) gh('pr','ready',ref);
    check(tip() === base, 'Main moved before merge');
    gh('pr','merge',ref,'--merge','--match-head-commit',head);
    pr = pull();
  }
  const main = tip();
  validateMerge(pr,main,head);
  git('fetch','--no-tags','origin','refs/heads/main:refs/remotes/origin/main');
  check(git('rev-parse','origin/main') === main && git('rev-parse', main + '^2') === head &&
    git('rev-parse',main + '^{tree}') === git('rev-parse',head + '^{tree}'), 'Merge tree drift');
  if (phase !== 'publish') {
    const guides = docDiff(main + '^1',main);
    if (docs) check(guides, 'Expected only documentation changes');
    if (noRelease || guides) {
      console.log('Merged on protected Main',main,'(no dispatch or tag)');
      cleanupBranch(pr,main);
      await waitForVercel(main);
      check(tip() === main, 'Main moved before Vercel cleanup');
      cleanupVercel(main);
      return;
    }
  }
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
  if (phase === 'merge') return cleanupBranch(pr,main);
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
  await finalizePublished(['--source',source,'--tag',tag,'--sha',main], undefined, () => cleanupVercel(main));
  console.log('Finalized',tag,new Date().toISOString());
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href)
  ship(process.argv.slice(2)).catch(error => {console.error(error.message);process.exitCode=1;});
