import { fileURLToPath } from 'node:url';

export const ALL_JOURNEYS = Object.freeze([
  'account-controls',
  'auth-capture-today',
  'coach',
  'exam-week-outlook',
  'notification-lifecycle',
  'personal-learning',
  'planner-confirm',
  'setup-onboarding',
]);

// RC55 wall times. Keep the longest journey alone and a single worker per DB.
export const CI_GROUPS = Object.freeze([
  ['planner-confirm'],
  ['account-controls', 'auth-capture-today'],
  ['exam-week-outlook', 'notification-lifecycle'],
  ['coach', 'personal-learning', 'setup-onboarding'],
]);

export function ciFiles({ E2E_CI_SHARD: shard, GITHUB_ACTIONS }, suite, journey) {
  if (shard === undefined) return undefined;
  const index = CI_GROUPS.findIndex((_, i) => String(i + 1) === shard);
  if (GITHUB_ACTIONS !== 'true' || suite !== 'full' || journey || index < 0) {
    throw new Error('Invalid full browser CI shard');
  }
  return CI_GROUPS[index].map(name => '**/' + name + '.spec.mjs');
}

export const SMOKE_JOURNEYS = Object.freeze([
  'setup-onboarding',
  'auth-capture-today',
  'planner-confirm',
  'coach',
]);

const knownJourneys = new Set(ALL_JOURNEYS);

export function isKnownJourney(value) {
  return knownJourneys.has(value);
}

export function journeyTagPattern(journeys) {
  const tags = journeys.map(escapeRegExp).join('|');
  return new RegExp(`@(${tags})\\b`);
}

function escapeRegExp(value) {
  return value.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
}

function main() {
  const journey = process.argv[2] ?? '';
  if (journey === '' || !isKnownJourney(journey)) {
    process.exitCode = 64;
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) main();
