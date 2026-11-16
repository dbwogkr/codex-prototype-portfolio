const fs = require('node:fs');
const crypto = require('node:crypto');
const { spawnSync } = require('node:child_process');
const file = 'src/ui/tutorial/model.ts';
const original = fs.readFileSync(file);
const originalHash = crypto.createHash('sha256').update(original).digest('hex');
const source = original.toString('utf8');
const needle = 'return state.paid && state.approved';
if (!source.includes(needle)) throw new Error('Mutation target missing');
let result;
try {
  fs.writeFileSync(file, source.replace(needle, 'return state.paid || state.approved'));
  result = spawnSync(process.execPath, ['--import', 'tsx', '--test', 'tests/tutorial.test.ts'], { encoding: 'utf8', windowsHide: true });
} finally { fs.writeFileSync(file, original); }
const restored = crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex') === originalHash;
const output = (result.stdout || '') + (result.stderr || '');
const detected = result.status !== 0 && /tutorial ends only after negotiation/.test(output);
fs.writeFileSync('evidence/practice-mutation.txt', output);
fs.writeFileSync('evidence/practice-mutation.json', JSON.stringify({ mutation: 'Allow receipt before payment by changing AND to OR', detected, restored, sha256: originalHash, testExitCode: result.status }, null, 2));
console.log(JSON.stringify({ detected, restored }));
if (!detected || !restored) process.exitCode = 1;
