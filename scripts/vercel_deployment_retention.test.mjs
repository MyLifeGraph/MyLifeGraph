import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {requireLive,inventory,vpsArgs,verifyOperator} from './vercel_deployment_retention.mjs';
import {finalizePublished} from './finalize_published_release.mjs';
import {TEAM,PROJECTS,POLICY,EXPECTED_DAYS,makePlan,confirmation,executePlan,assertDeletable,policyMatches,childEnvironment} from './vercel_deployment_retention.mjs';
const source={githubCommitRepoId:'1257634322',githubCommitOrg:'MyLifeGraph',githubCommitRepo:'MyLifeGraph',githubCommitRef:'main'};
function fixture() {
  return PROJECTS.map((p,i)=>({project:{...p,accountId:TEAM,targets:{production:{id:`dpl_P${i}0`}},
    deploymentExpiration:{...EXPECTED_DAYS,deploymentsToKeep:10}},deployments:Array.from({length:6},(_,j)=>
      ({uid:`dpl_P${i}${j}`,created:100-j,state:'READY',target:'production',
        meta:{...source,githubCommitSha:String(j+1).repeat(40),githubCommitRef:'main'}}))}));
}
const planOf=(entries=fixture(),aliases=[],refs=[])=>makePlan(entries,aliases,refs);
test('all retention requests use the fixed ops SSH target and strict host checks',()=>{
  const path='/v6/deployments?projectId='+PROJECTS[0].id+'&limit=100';
  const args=vpsArgs(path);
  assert.deepEqual(args.slice(0,3),['-l','ops','mylifegraph']);
  assert.ok(args.includes('BatchMode=yes') && args.includes('StrictHostKeyChecking=yes'));
  assert.match(args.at(-1),/id -un.*ops.*hostname -s.*openclaw-01.*\/opt\/mylifegraph-vercel-cli\/retention GET/);
  assert.ok(args.at(-1).endsWith(`'${path}'`));
  assert.throws(()=>vpsArgs("/a' b"),/endpoint/);
  assert.throws(()=>vpsArgs('/v2/user','POST'),/method/);
});
test('missing or personal Vercel sessions stop the operator preflight',()=>{
  for(const user of [null,{}, {username:'personal'}])assert.throws(()=>verifyOperator(()=>user),/account/);
  assert.throws(()=>verifyOperator(()=>{throw Error('offline');}),/offline/);
  verifyOperator(path=>{assert.equal(path,'/v2/user');return {username:'adminmylifegraph-2867'};});
});
test('only successful publisher finalization invokes remote cleanup, once',async()=>{
  const args=['--tag','example'],calls=[];
  const local=async received=>{assert.deepEqual(received,['finalize',...args]);calls.push('local');return {applied:true};};
  const remote=()=>calls.push('remote');
  await assert.rejects(finalizePublished(args,async()=>({applied:false}),remote),/incomplete/);
  await assert.rejects(finalizePublished(args,async()=>{throw Error('unpublished');},remote),/unpublished/);
  await assert.rejects(finalizePublished(['--repo-root','other'],local,remote),/checkout/);
  await finalizePublished(args,local,remote);
  assert.deepEqual(calls,['local','remote']);
  await assert.rejects(finalizePublished(args,local,()=>{throw Error('offline');}),/Retry npm run vercel:cleanup:auto/);
});
test('preserves live and two distinct READY production rollback sources',()=>{
  const plan=planOf();assert.deepEqual(plan.map(p=>p.kept.length),[3,3]);
  for(const p of plan)assert.equal(p.kept.filter(k=>k.reasons.includes('rollback')).length,2);
});
test('current preview and most recent open-PR preview remain protected',()=>{
  const e=fixture();e[0].deployments[3].target=null;e[0].deployments[3].meta.githubCommitRef='open';
  e[0].deployments[4].target=null;e[0].project.targets.preview={id:e[0].deployments[4].uid};
  const p=planOf(e,[],['open'])[0];assert(p.kept.some(d=>d.id===e[0].deployments[3].uid));
  assert(p.kept.some(d=>d.id===e[0].deployments[4].uid));
});
test('unknown source, in-flight deployment and custom domain are protected',()=>{
  const e=fixture();delete e[0].deployments[3].meta.githubCommitSha;e[0].deployments[4].state='BUILDING';
  const p=planOf(e,[{alias:'preview.example.org',deploymentId:e[0].deployments[5].uid}])[0];
  assert.equal(p.remove.length,0);
});
test('insufficient rollback history removes nothing',()=>{
  const e=fixture();for(const d of e[0].deployments)d.meta.githubCommitSha='a'.repeat(40);
  assert.equal(planOf(e)[0].remove.length,0);
});
test('malformed source cannot qualify as a trustworthy rollback',()=>{
  const e=fixture();for(const d of e[0].deployments)d.meta.githubCommitSha='a'.repeat(40);
  e[0].deployments[1].meta.githubCommitSha='_'.repeat(40);e[0].deployments[2].meta.githubCommitSha='b'.repeat(40);
  assert.equal(planOf(e)[0].remove.length,0);
});
test('foreign account, missing project and duplicate ids fail closed',()=>{
  const e=fixture();e[0].project.accountId='foreign';assert.throws(()=>planOf(e),/Unexpected/);
  assert.throws(()=>planOf(fixture().slice(0,1)),/Incomplete project/);
  const dup=fixture();dup[0].deployments[1].uid=dup[0].deployments[0].uid;assert.throws(()=>planOf(dup),/Invalid deployment/);
});
test('missing/non-READY live or missing target fails closed',()=>{
  const e=fixture();e[0].deployments[0].state='BUILDING';assert.throws(()=>planOf(e),/Live/);
  const f=fixture();f[0].project.targets.preview={id:'dpl_missing'};assert.throws(()=>planOf(f),/target missing/);
});
test('confirmation binds exact ids, protected sources and retention',()=>{
  const p=planOf();const copy=structuredClone(p);copy[0].kept[0].sha='f'.repeat(40);
  assert.notEqual(confirmation(p),confirmation(copy));
  copy[0].retention.expirationDays=7;assert.notEqual(confirmation(p),confirmation(copy));
});
function detail(p,d){return {id:d.id,projectId:p.id,ownerId:TEAM,readyState:d.state,meta:{...source,githubCommitSha:d.sha},alias:[]};}
test('deletion guards reject protected, foreign, changed state/source and custom aliases',()=>{
  const p=planOf()[0],d=p.remove[0],valid=detail(p,d);assertDeletable(p,d,valid);
  assert.throws(()=>assertDeletable(p,p.kept[0],valid),/Protected/);
  for(const change of [{projectId:'foreign'},{ownerId:'foreign'},{readyState:'BUILDING'},
    {meta:{...source,githubCommitSha:'f'.repeat(40)}},{alias:['live.example.org']},{alias:undefined}])
    assert.throws(()=>assertDeletable(p,d,{...valid,...change}));
});
test('native policy requires all durations and rollback floor',()=>{
  const p=fixture()[0].project;assert(policyMatches(p));
  for(const k of Object.keys(EXPECTED_DAYS))assert(!policyMatches({...p,deploymentExpiration:{...p.deploymentExpiration,[k]:30}}));
  assert(!policyMatches({...p,deploymentExpiration:{...p.deploymentExpiration,deploymentsToKeep:2}}));
});
test('native loader environment casing survives while application secrets are excluded',()=>{
  assert.deepEqual(childEnvironment({Path:'bin',SystemRoot:'win',windir:'win',ComSpec:'cmd',
    SUPABASE_SERVICE_ROLE_KEY:'secret',OPENAI_API_KEY:'secret',ANDROID_KEYSTORE_PASSWORD:'secret',GH_TOKEN:'secret'}),
    {Path:'bin',SystemRoot:'win',windir:'win',ComSpec:'cmd'});
  assert.deepEqual(childEnvironment({GH_TOKEN:'scoped'},true),{GH_TOKEN:'scoped'});
});
function harness(e=fixture()) {
  const calls=[];let aliases=[];
  const snapshot=()=>planOf(e,aliases,[]);
  const request=(path,method='GET',body)=>{
    calls.push({path,method,body});
    const entry=e.find(x=>path===`/v9/projects/${x.project.id}`||path===`/v9/projects/${x.project.id}/deployment-expiration`);
    if(entry){if(method==='PATCH'){assert.deepEqual(body,POLICY);Object.assign(entry.project.deploymentExpiration,EXPECTED_DAYS);}return structuredClone(entry.project);}
    const row=e.flatMap(x=>x.deployments.map(d=>({entry:x,row:d}))).find(x=>path===`/v13/deployments/${x.row.uid}`);
    if(!row)throw Error('Unknown fake endpoint');
    if(method==='DELETE'){row.entry.deployments=row.entry.deployments.filter(x=>x.uid!==row.row.uid);return {state:'DELETED',uid:row.row.uid};}
    return detail({id:row.entry.project.id},{id:row.row.uid,state:row.row.state,sha:row.row.meta.githubCommitSha});
  };
  return {snapshot,request,calls,setAliases:a=>aliases=a};
}
test('exact plan applies once and repetition is a no-op',async()=>{
  const h=harness();assert.equal((await executePlan(h.snapshot(),h)).removedCount,6);
  const n=h.calls.filter(c=>c.method==='DELETE').length;assert.equal((await executePlan(h.snapshot(),h)).removedCount,0);
  assert.equal(h.calls.filter(c=>c.method==='DELETE').length,n);
});
test('plan drift prevents all writes',async()=>{
  const h=harness(),p=h.snapshot();h.setAliases([{alias:'new.example.org',deploymentId:p[0].remove[0].id}]);
  await assert.rejects(()=>executePlan(p,h),/Plan drift/);assert.equal(h.calls.length,0);
});
test('new protection during apply stops subsequent deletions',async()=>{
  const h=harness(),plan=h.snapshot(),original=h.snapshot;let calls=0;
  h.snapshot=()=>{if(++calls>1)h.setAliases([{alias:'new.example.org',deploymentId:plan[0].remove[0].id}]);return original();};
  await assert.rejects(()=>executePlan(plan,h),/Protection changed/);assert(!h.calls.some(c=>c.method==='DELETE'));
});
test('promotion after inventory is rechecked immediately before deletion',async()=>{
  const e=fixture(),h=harness(e),p=h.snapshot(),request=h.request;
  h.request=(path,method,body)=>{
    const value=request(path,method,body);
    if(path===`/v13/deployments/${p[0].remove[0].id}`&&method===undefined)
      e[0].project.targets.production.id=p[0].remove[0].id;
    return value;
  };
  await assert.rejects(()=>executePlan(p,h),/target changed/);assert(!h.calls.some(c=>c.method==='DELETE'));
});
test('native retention update uses its dedicated endpoint and preserves minimum',async()=>{
  const e=fixture();for(const x of e)Object.assign(x.project.deploymentExpiration,{expirationDays:30,expirationDaysProduction:30});
  const h=harness(e);await executePlan(h.snapshot(),h);
  assert.equal(h.calls.filter(c=>c.method==='PATCH').length,2);
  for(const x of e){assert(policyMatches(x.project));assert.equal(x.project.deploymentExpiration.deploymentsToKeep,10);}
});
test('automatic cleanup cannot rewrite a drifted provider policy',async()=>{
  const e=fixture();e[1].project.deploymentExpiration.expirationDays=30;
  const h=harness(e);
  await assert.rejects(executePlan(h.snapshot(),{...h,automatic:true}),/policy drift/);
  assert.equal(h.calls.length,0);
});
test('unconfirmed delete stops without claiming success',async()=>{
  const h=harness(),request=h.request;h.request=(path,method,body)=>method==='DELETE'?{state:'ERROR'}:request(path,method,body);
  await assert.rejects(()=>executePlan(h.snapshot(),h),/not confirmed/);
});
test('source gate and mandatory publication workflow include retention checks',()=>{
  assert.match(readFileSync(new URL('../AGENTS.md',import.meta.url),'utf8'),/vercel:cleanup:auto/);
  const pkg=JSON.parse(readFileSync(new URL('../package.json',import.meta.url),'utf8'));
  assert.equal(pkg.scripts['release:finalize'],'node scripts/finalize_published_release.mjs');
  assert.equal(pkg.scripts['release:finalize-local'],'node scripts/local_release_retention.mjs finalize');
  assert(pkg.scripts['vercel:cleanup:auto']);assert.match(pkg.scripts['verify:vercel-release'],/vercel_deployment_retention\.test\.mjs/);
  assert.match(readFileSync(new URL('./verify_source.sh',import.meta.url),'utf8'),/node --test scripts\/vercel_deployment_retention\.test\.mjs/);
});

test('inventory overlaps only independent reads and requires complete pagination',async()=>{
  const entries=fixture();
  let active=0, peak=0;
  async function read(path) {
    peak=Math.max(peak,++active);
    await new Promise(resolve=>setImmediate(resolve));
    active--;
    if(path.startsWith('/v4/aliases'))return {aliases:[]};
    const item=entries.find(x=>path.includes(x.project.id));
    if(path.startsWith('/v9/projects'))return item.project;
    if(path.endsWith('&until=2'))return {deployments:item.deployments.slice(2)};
    return {deployments:item.deployments.slice(0,2),pagination:{next:2}};
  }
  assert.deepEqual(await inventory([],read),planOf(entries));
  assert.equal(peak,3);
  await assert.rejects(inventory([{}],read),/PR inventory/);
  const h=harness();
  h.snapshot=()=>inventory([],path=>path.endsWith('&until=2')?{}:read(path));
  await assert.rejects(executePlan(planOf(),h),/Missing inventory page/);
  assert.equal(h.calls.length,0);
});

test('legacy versions, unknown repo IDs and foreign sources cannot be deleted',()=>{
  const e=fixture();
  const ds=e[0].deployments;
  ds[3].meta.githubCommitRepoId='another';
  ds[4].meta.githubCommitRef='archive/legacy';
  delete e[1].deployments[3].meta.githubCommitRepoId;
  const [app,site]=planOf(e,[{alias:'legacy.vercel.app',deploymentId:ds[5].uid}]);
  assert.equal(app.remove.length,0);
  assert(!site.remove.some(d=>d.id===e[1].deployments[3].uid));
  const p=planOf()[0],d=p.remove[0],valid=detail(p,d);
  assert.throws(()=>assertDeletable(p,d,{...valid,alias:['legacy.vercel.app']}));
  for(const field of Object.keys(source)){
    assert.throws(()=>assertDeletable(p,d,{...valid,meta:{...valid.meta,[field]:undefined}}));
  }
});
test('post-merge retention requires the exact live app SHA, not a rollback',()=>{
  const p=planOf();
  requireLive(p,p[0].kept[0].sha);
  assert.throws(()=>requireLive(p,p[0].kept[1].sha));
  assert.throws(()=>requireLive(p,''));
});
