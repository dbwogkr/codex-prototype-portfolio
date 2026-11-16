import assert from 'node:assert/strict';
import {readFile} from 'node:fs/promises';
const raw=await readFile(new URL('../dist/server/index.js',import.meta.url),'utf8');
try {
 const manifest=JSON.parse(await readFile(new URL('../dist/.openai/hosting.json',import.meta.url),'utf8'));
 assert(!manifest.static);
} catch(error) {
 if(error.code!=='ENOENT')throw error;
}
const {default:worker}=await import('data:text/javascript;base64,'+Buffer.from(raw).toString('base64'));
assert.equal(typeof worker.fetch,'function');
const response=await worker.fetch(new Request('https://atlas.example/'),{},{});
assert.equal(response.status,200);
const html=await response.text();
assert(html.includes('directoryList')&&html.includes('sourceDialog')&&html.includes('directoryCompare'));
const starter=await (await worker.fetch(new Request('https://atlas.example/starter.html'),{},{})).text();
assert(starter.includes('projectDialog')&&starter.includes('budgetDialog'));
for(const file of ['app.js','updates.js','catalog-extra.js','catalog-costs.js','costs.js','costs.css','styles.css','theme.css','catalog-guides.js','explore.js','directory.css','directory-core.js','directory.js','catalog-sources.txt']) assert.equal((await worker.fetch(new Request('https://atlas.example/'+file),{},{})).status,200);
const catalogResponse=await worker.fetch(new Request('https://atlas.example/directory.json'),{},{});
assert.match(catalogResponse.headers.get('content-type'),/application\/json/);
const catalog=await catalogResponse.json();
assert.equal(catalog.meta.total,catalog.records.length);
assert(catalog.records.length>3900);
assert.equal((await worker.fetch(new Request('https://atlas.example/api/conditions/unknown'),{},{})).status,404);
console.log('PASS: built Worker ESM, embedded assets and API route validation.');
