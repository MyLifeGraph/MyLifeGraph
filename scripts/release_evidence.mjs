import {execFileSync} from 'node:child_process';
import {pathToFileURL} from 'node:url';
import {CI_GROUPS} from '../e2e/web/journey-manifest.mjs';

const repo = 'MyLifeGraph/MyLifeGraph';
const git = (...args) => execFileSync('git', args, {encoding:'utf8'}).trim();
const get = path => JSON.parse(execFileSync('gh', ['api', 'repos/' + repo + '/' + path],
  {encoding:'utf8', timeout:15000}));

// Only a recent same-repo PR run on this merge's second parent can supply evidence.
// The checked-out PR merge tree (not just the PR head SHA) must also match Main.
export function evidence({sha, base, head, tree}, api = get, now = Date.now()) {
  const full = {mobile:true, android:true, reuse_browser:false};
  if (!head || ![sha,base,head,tree].every(x => /^[0-9a-f]{40}$/.test(x))) return full;
  const pr = api('commits/' + sha + '/pulls').find(p =>
    p.merged_at && p.merge_commit_sha === sha && p.base.ref === 'main' &&
    p.base.repo.full_name === repo && p.head.repo?.full_name === repo && p.head.sha === head);
  if (!pr) return full;
  const [run] = api('actions/workflows/ci.yml/runs?event=pull_request&head_sha=' + head + '&per_page=1').workflow_runs;
  const age = now - Date.parse(run?.created_at);
  if (!run || run.head_repository.full_name !== repo || run.head_sha !== head ||
      run.head_branch !== pr.head.ref || run.path !== '.github/workflows/ci.yml' ||
      run.event !== 'pull_request' || run.status !== 'completed' || run.conclusion !== 'success' ||
      !(age >= 0 && age < 6*3600000)) return full;
  const {jobs,total_count} = api('actions/runs/' + run.id + '/jobs?per_page=100');
  if (jobs.length !== total_count || new Set(jobs.map(j => j.name)).size !== jobs.length) return full;
  const ok = name => jobs.find(j => j.name === name && j.conclusion === 'success');
  if (!ok('Classify changed paths')?.steps.some(s => s.name === 'Checked tree ' + tree &&
      s.conclusion === 'success') || !ok('Docs and visual contracts')) return full;
  const verified = ok('Flutter and Android verification');
  const flutter = verified && [0,1,2,3,'analyze'].every(i => ok(`flutter-tests (${i})`));
  const android = verified && ok('android');
  const browser = ok('Full browser E2E') && CI_GROUPS.every((_,i) => ok(`Browser regression (${i + 1})`));
  console.error('Verified PR #' + pr.number + ' run ' + run.id + ' tree ' + tree);
  return {mobile:!flutter, android:!android, reuse_browser:Boolean(browser)};
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  let result = {mobile:true, android:true, reuse_browser:false};
  try {
    const [sha,base,head,extra] = git('rev-list','--parents','-1','HEAD').split(' ');
    if (!extra && process.env.GITHUB_REPOSITORY === repo && process.env.GITHUB_SHA === sha &&
        process.env.GITHUB_REF === 'refs/heads/main' && process.env.GITHUB_EVENT_NAME === 'workflow_dispatch')
      result = evidence({sha,base,head,tree:git('rev-parse','HEAD^{tree}')});
  } catch { console.error('No conclusive PR evidence. Running all suites.'); }
  for (const [k,v] of Object.entries(result)) console.log(k + '=' + v);
}
