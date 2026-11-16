import fs from 'node:fs';
import ts from 'typescript';
const out='work/test-build';fs.mkdirSync(out,{recursive:true});
for(const name of ['motion','game','presentation']){
 const source=fs.readFileSync(`lib/${name}.ts`,'utf8');
 const js=ts.transpileModule(source,{compilerOptions:{module:ts.ModuleKind.ESNext,target:ts.ScriptTarget.ES2022}}).outputText.replace(/from ['"]\.\/(motion|game)['"]/g,(_,p)=>`from './${p}.mjs'`);
 fs.writeFileSync(`${out}/${name}.mjs`,js);
}
for(const test of ['game-tests','motion-tests']){
 const source=fs.readFileSync(`tests/${test}.mjs`,'utf8').replace(/\.\.\/lib\/(game|motion|presentation)\.ts/g,(_,n)=>`./${n}.mjs`);
 fs.writeFileSync(`${out}/${test}.mjs`,source);
 await import(new URL(`../${out}/${test}.mjs`,import.meta.url));
}
