import {readFile,writeFile,mkdir,rm,realpath} from 'node:fs/promises';
import {resolve,relative,sep} from 'node:path';
import vm from 'node:vm';
const root = await realpath(new URL('..',import.meta.url));
const out = resolve(root,'dist');
const rel = relative(root,out);
if (rel !== 'dist' || rel.startsWith('..'+sep)) throw new Error('Output must remain inside this project');
const names = ['index.html','starter.html','directory.css','directory-core.js','directory.js','directory.json','catalog-sources.txt','styles.css','costs.css','theme.css','catalog-guides.js','explore.js','catalog.js','catalog-extra.js','catalog-costs.js','core.js','app.js','updates.js','costs.js','favicon.svg'];
const types = {html:'text/html; charset=utf-8',css:'text/css; charset=utf-8',js:'text/javascript; charset=utf-8',svg:'image/svg+xml',json:'application/json; charset=utf-8',txt:'text/plain; charset=utf-8'};
const assets = {};
for (const name of names) assets['/'+name] = {body:await readFile(resolve(root,'public',name),'utf8'),type:types[name.split('.').at(-1)]};
const context = vm.createContext({});
for (const name of ['catalog.js','catalog-extra.js']) vm.runInContext(assets['/'+name].body,context);
const sources = context.API_ATLAS.apis.map(api => ({id:api.id,url:api.source}));
for (const source of sources) { const url = new URL(source.url); if(url.protocol !== 'https:' || url.username || url.password || url.port) throw new Error('Invalid official source'); }
const logic = await readFile(resolve(root,'worker/conditions.mjs'),'utf8');
const entry = (await readFile(resolve(root,'worker/index.mjs'),'utf8')).replace(/^import .*;\r?\n/m,'');
// The resolved absolute dist target was checked above before any recursive operation.
await rm(out,{recursive:true,force:true});
await mkdir(resolve(out,'server'),{recursive:true});
let manifest;
try {
  manifest = JSON.parse(await readFile(resolve(root,'.openai/hosting.json'),'utf8'));
} catch (error) {
  if (error.code !== 'ENOENT') throw error;
}
if (manifest?.static) throw new Error('Worker manifest must omit static');
await writeFile(resolve(out,'server/index.js'),logic+'\n'+entry+'\nconst assets='+JSON.stringify(assets)+';\nconst sources='+JSON.stringify(sources)+';\nexport default createWorker(assets,sources);\n');
if (manifest) {
  await mkdir(resolve(out,'.openai'),{recursive:true});
  await writeFile(resolve(out,'.openai/hosting.json'),JSON.stringify(manifest,null,2)+'\n');
}
console.log(`Built Worker with ${names.length} embedded assets and ${sources.length} official sources.`);
