(() => {
  'use strict';
  const {projects,costExamples,apis,costPlans} = API_ATLAS;
  const {escape:esc,costEstimate} = AtlasCore;
  const $ = id => document.getElementById(id);
  const icon = name => `<svg class="icon" aria-hidden="true"><use href="#i-${name}"/></svg>`;
  $('projectPaths').innerHTML = projects.map(p=>`<button class="project-path" data-project="${p.id}"><span class="panel-icon ${p.color}">${icon(p.icon)}</span><span><strong>${esc(p.title)}</strong><small>${esc(p.subtitle)}</small></span></button>`).join('');
  $('costExamples').innerHTML = costExamples.map(item=>{
    const plan=costPlans.find(p=>p.id===item.plan);
    const result=costEstimate(plan,item.usage,{freeCredits:true,advanced:false});
    const amount=result.status==='ok' ? '$'+result.amount.toFixed(2) : '단가 확인 필요';
    return `<article class="example-card"><span class="panel-icon ${item.color}">${icon(item.icon)}</span><h3>${esc(item.title)}</h3><small>${esc(item.summary)}</small><div class="example-amount">${amount}<span>/ 월 예상</span></div><p>${esc(item.note)}</p><button class="button" data-cost-example="${item.id}">이 사용량으로 비교하기${icon('arrow')}</button><a href="${esc(plan.source)}" target="_blank" rel="noopener noreferrer">${esc(plan.name)} 공식 요금표 · ${plan.checked}</a></article>`;
  }).join('');
  function project(id) {
    const item=projects.find(p=>p.id===id);
    if(!item)return;
    $('projectContent').innerHTML=`<h2 id="projectTitle">${esc(item.title)}</h2><p class="project-intro">${esc(item.intro)}</p><ol class="project-steps">${item.steps.map(step=>`<li>${esc(step)}</li>`).join('')}</ol><h3>함께 살펴볼 API</h3><div class="project-api-list">${item.apis.map(id=>{
      const api=apis.find(a=>a.id===id);
      return `<button class="project-api-button" data-project-api="${api.id}"><span><strong>${esc(api.name)}</strong><small>${esc(api.quota)} · ${api.auth==='none' ? '키 없이 사용' : '개인 키 발급'}</small></span>${icon('arrow')}</button>`;
    }).join('')}</div><p class="project-warning">${esc(item.note)}</p>`;
    window.dispatchEvent(new CustomEvent('atlas:dialog',{detail:'projectDialog'}));
  }
  document.addEventListener('click',event=>{
    const button=event.target.closest('button');if(!button)return;
    if(button.dataset.project)project(button.dataset.project);
    if(button.dataset.projectApi){$('projectDialog').close();window.dispatchEvent(new CustomEvent('atlas:detail',{detail:button.dataset.projectApi}));}
    if(button.dataset.costExample){const item=costExamples.find(i=>i.id===button.dataset.costExample);if(item)window.dispatchEvent(new CustomEvent('atlas:budget',{detail:{family:item.family,usage:item.usage}}));}
    if(button.hasAttribute('data-open-guide'))window.dispatchEvent(new CustomEvent('atlas:dialog',{detail:'guideDialog'}));
  });
})();
