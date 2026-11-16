const post = (path, data, method = 'POST') => api(path, {method, headers: {'Content-Type': 'application/json'}, body: JSON.stringify(data)});
function applySettings(values) {
  for (const key of ['budget','profile','horizon','focusAsset','lossTolerance']) if (values[key] !== undefined) $(`#${key}`).value = values[key];
  state.analysisMode = values.analysisMode || 'robust';
  $('#useProbabilities').checked = state.analysisMode === 'weighted';
  $('#budgetLabel').textContent = `${(Number($('#budget').value)/10000).toLocaleString('ko-KR')}만 원`;
  renderPlayerProfile();
}
function saveFeedback(message, error=false) { $('#saveStatus').textContent=message; $('#saveStatus').classList.toggle('error',error); }
function consent() {
  if (!$('#storageConsent').checked) { $('#storageConsent').focus(); throw new Error('저장할 항목과 보관 안내를 확인한 뒤 동의해 주세요.'); }
}
async function memberAction(button, action) {
  button.disabled=true;
  try { await action(); } catch(error) { saveFeedback(error.message,true); }
  finally { button.disabled=false; $('#saveReport').disabled=!state.result||state.dirty; }
}
async function loadHistory() {
  const {items}=await api('/api/history');
  const list=$('#historyList'); list.replaceChildren();
  if (!items.length) { const li=document.createElement('li');li.textContent='아직 저장한 전략이 없어요. 분석을 마치고 첫 기록을 남겨보세요.';list.append(li);return; }
  for (const item of items) {
    const li=document.createElement('li'), copy=document.createElement('div'), title=document.createElement('strong'), detail=document.createElement('span');
    title.textContent=item.title;
    detail.textContent=`${timeLabel(item.createdAt)} · ${won(item.summary.budget)} · 가정상 최악 ${percent(item.summary.worstReturn)}`;
    copy.append(title,detail);li.append(copy);
    for (const [action,label] of [['load','불러오기'],['delete','삭제']]) {
      const button=document.createElement('button');button.type='button';button.className='text-button';button.textContent=label;button.dataset.action=action;button.dataset.id=item.id;button.setAttribute('aria-label',`${item.title} ${label}`);li.append(button);
    }
    list.append(li);
  }
}
function downloadJson(data,name) {
  const url=URL.createObjectURL(new Blob([JSON.stringify(data,null,2)],{type:'application/json'}));
  const anchor=document.createElement('a');anchor.href=url;anchor.download=name;anchor.click();setTimeout(()=>URL.revokeObjectURL(url),1000);
}
$('#saveSettings').addEventListener('click',event=>memberAction(event.currentTarget,async()=>{
  consent();if(!$('#settings').reportValidity())return;
  await post('/api/settings',{consent:true,settings:inputPayload()});saveFeedback('투자 조건을 저장했습니다. 다음 로그인 때 적용됩니다.');
}));
$('#saveReport').addEventListener('click',event=>memberAction(event.currentTarget,async()=>{
  consent();if(!state.result||state.dirty)throw new Error('현재 조건으로 다시 분석한 뒤 저장해 주세요.');
  await post('/api/history',{consent:true,title:$('#reportTitle').value,input:state.input});
  saveFeedback('전략 기록을 저장했습니다.');await loadHistory();
}));
$('#reloadHistory').addEventListener('click',event=>memberAction(event.currentTarget,loadHistory));
$('#historyList').addEventListener('click',event=>{
  const button=event.target.closest('[data-action]');if(!button)return;
  memberAction(button,async()=>{
    const path=`/api/history/${button.dataset.id}`;
    if(button.dataset.action==='delete') {
      if(!confirm('이 분석 기록을 삭제할까요? 삭제 후 복구할 수 없습니다.'))return;
      await post(path,{},'DELETE');saveFeedback('기록을 삭제했습니다.');await loadHistory();return;
    }
    const item=await api(path);
    applySettings(item.input);
    state.scenarios=state.defaults.map(row=>({...clone(row),...item.input.scenarios.find(s=>s.id===row.id)}));
    state.selected=state.scenarios[0].id;state.input=item.input;state.result=item.result;state.dirty=false;state.revision++;
    renderScenarios();renderResult(item.result);renderComparison(item.result);updateAssetSelection();
    $('.result').classList.remove('stale');$('.comparison').classList.remove('stale');$('#export').disabled=false;
    $('#reportTitle').value=item.title;saveFeedback(`“${item.title}” 기록을 불러왔습니다. 저장 당시의 가정 분석입니다.`);
    status('저장 당시 결과입니다. 조건을 바꾸면 다시 분석해 주세요.');location.hash='#resultHeading';
  });
});
$('#downloadAll').addEventListener('click',event=>memberAction(event.currentTarget,async()=>{
  downloadJson(await api('/api/export'),'scenario-lab-my-data.json');saveFeedback('내 데이터 파일을 내려받았습니다.');
}));
$('#deleteAll').addEventListener('click',event=>memberAction(event.currentTarget,async()=>{
  if(!$('#deleteConsent').checked)throw new Error('전체 삭제 확인란을 선택해 주세요.');
  await post('/api/me/delete',{confirm:'DELETE_MY_SITE_DATA'});
  $('#deleteConsent').checked=false;$('#storageConsent').checked=false;
  state.result=null;state.input=null;state.scenarios=clone(state.defaults);applySettings(state.serverDefaults);renderScenarios();dirty('저장 데이터를 삭제했습니다. 새 조건으로 시작할 수 있습니다.');
  $('#resultContent').textContent='저장한 설정과 기록을 모두 삭제했습니다.';$('#comparisonRows').replaceChildren();
  await loadHistory();saveFeedback('이 사이트의 내 설정과 기록을 모두 삭제했습니다.');
}));
$('#signOut').addEventListener('click',()=>{
  state.result=null;state.input=null;$('#historyList').replaceChildren();$('#resultContent').replaceChildren();$('#comparisonRows').replaceChildren();
});
window.addEventListener('pageshow',event=>{if(event.persisted)location.reload();});
let installPrompt=null;
window.addEventListener('beforeinstallprompt',event=>{event.preventDefault();installPrompt=event;$('#installApp').hidden=false;});
$('#installApp').addEventListener('click',async()=>{if(!installPrompt)return;await installPrompt.prompt();await installPrompt.userChoice;installPrompt=null;$('#installApp').hidden=true;});
window.addEventListener('appinstalled',()=>{$('#installApp').hidden=true;});
if('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(()=>{});

async function start() {
  try {
    const data=await api('/api/bootstrap');
    state.authenticated=data.authenticated;state.serverDefaults=data.defaults;state.scenarios=clone(data.scenarios);state.defaults=clone(data.scenarios);
    applySettings(data.settings||data.defaults);renderScenarios();
    $('#memberArea').hidden=!data.authenticated;$('#signIn').hidden=data.authenticated;$('#signOut').hidden=!data.authenticated;
    $('#accountStatus').textContent=data.authenticated?'내 계정으로 로그인했습니다. 저장한 기록은 본인 계정에서만 열립니다.':'가입·로그인하면 나의 조건으로 분석하고, 여러 기기에서 기록을 이어 볼 수 있어요.';
    await loadMarket();
    if(data.authenticated) { await loadHistory();status('조건을 확인하고 전략 시뮬레이션을 눌러보세요.'); }
    else {status('자산과 여섯 경우를 살펴보세요. 로그인하면 분석·저장할 수 있습니다.');$('#resultBadge').textContent='로그인 후 분석';}
  } catch(error) {$('#analyze').disabled=true;status(`연결하지 못했습니다: ${error.message}. 새로고침해 주세요.`,true);}
}
start();
