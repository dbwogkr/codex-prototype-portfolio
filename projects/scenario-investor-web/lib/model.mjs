import { DEFAULT_SCENARIOS } from './defaults.mjs';

export class InputError extends Error {}
export const ASSETS = ['bonds', 'gold', 'crypto', 'stocks'];
const NAMES = {bonds:'채권',gold:'금',crypto:'코인',stocks:'주식',cash:'원화 현금 대기'};
const POLICIES = {
  conservative:{caps:[60,30,0,30],downside:.45,name:'보수형'},
  balanced:{caps:[60,40,10,60],downside:.2,name:'중립형'},
  aggressive:{caps:[60,40,20,60],downside:.1,name:'공격형'}
};
const HEAT = {bonds:3,gold:10,crypto:25,stocks:10};
const object = x => x !== null && typeof x === 'object' && !Array.isArray(x);
const numeric = (x,label,min,max) => {
  if(typeof x !== 'number' || !Number.isFinite(x) || x < min || x > max) throw new InputError(`${label}: ${min}~${max} 범위의 숫자를 입력해 주세요.`);
  return x;
};
const signed = x => `${x>0?'+':''}${x.toFixed(1)}`;
const halfEven = x => {
  const floor = Math.floor(x), fraction=x-floor;
  return fraction===.5 ? (floor%2===0?floor:floor+1) : Math.round(x);
};

// Return only explicitly supported fields; never persist arbitrary request data.
export function validateInput(payload) {
  if(!object(payload)) throw new InputError('분석 입력은 객체여야 합니다.');
  if(payload.mode !== 'demo') throw new InputError('공개 버전은 가정 데이터만 사용합니다.');
  const budget=numeric(payload.budget,'투자 금액',1,1e12);
  if(!Number.isSafeInteger(budget)) throw new InputError('투자 금액은 원 단위 정수로 입력해 주세요.');
  const {profile,horizon,focusAsset}=payload;
  if(typeof profile!=='string' || !Object.hasOwn(POLICIES,profile) || !['short','medium','long'].includes(horizon) || !ASSETS.includes(focusAsset)) throw new InputError('투자 성향·기간·집중 자산을 확인해 주세요.');
  const lossTolerance=numeric(payload.lossTolerance,'허용 손실',1,50);
  const analysisMode=payload.analysisMode ?? 'robust';
  if(!['robust','weighted'].includes(analysisMode)) throw new InputError('분석 방식을 확인해 주세요.');
  if(!Array.isArray(payload.scenarios) || payload.scenarios.length!==6) throw new InputError('여섯 시나리오를 모두 입력해 주세요.');
  const ids=DEFAULT_SCENARIOS.map(s=>s.id), byId=new Map();
  for(const row of payload.scenarios) {
    if(!object(row) || !ids.includes(row.id) || byId.has(row.id)) throw new InputError('중복되거나 알 수 없는 시나리오입니다.');
    byId.set(row.id,row);
  }
  const scenarios=DEFAULT_SCENARIOS.map(defaultRow=>{
    const row=byId.get(defaultRow.id);
    if(!object(row.returns) || Object.keys(row.returns).length!==4 || ASSETS.some(a=>!Object.hasOwn(row.returns,a))) throw new InputError('네 자산의 수익률이 필요합니다.');
    return {id:row.id,returns:Object.fromEntries(ASSETS.map(a=>[a,numeric(row.returns[a],`${NAMES[a]} 수익률`,-95,200)])),fx:numeric(row.fx,'원/달러 변화',-50,50),
      ...(analysisMode==='weighted'?{probability:numeric(row.probability,'확률',0,100)}:{})};
  });
  if(analysisMode==='weighted' && scenarios.reduce((sum,s)=>sum+s.probability,0)<=0) throw new InputError('한 가지 이상의 시나리오에 확률을 넣어 주세요.');
  return {mode:'demo',budget,profile,horizon,focusAsset,lossTolerance,analysisMode,scenarios};
}

export function analyze(payload,market) {
  const input=validateInput(payload);
  const {budget,profile,horizon,focusAsset:focus,lossTolerance:tolerance,analysisMode}=input;
  const weighted=analysisMode==='weighted';
  const rawTotal=weighted?input.scenarios.reduce((sum,s)=>sum+s.probability,0):null;
  const scenarios=input.scenarios.map((row,i)=>({...DEFAULT_SCENARIOS[i],...row,probability:weighted?row.probability/rawTotal*100:null}));
  const policy=POLICIES[profile], reserve={short:30,medium:10,long:5}[horizon];
  const caps=Object.fromEntries(ASSETS.map((a,i)=>[a,horizon==='short'?Math.min(policy.caps[i],[35,20,0,20][i]):policy.caps[i]]));
  const warnings=[], quotes=Object.fromEntries((market.quotes??[]).map(q=>[q.id,q]));
  for(const asset of ASSETS) {
    const heat=quotes[asset]?.return20;
    if(typeof heat==='number' && Number.isFinite(heat) && heat>=HEAT[asset]) {
      caps[asset]=Math.floor(caps[asset]/10)*5;
      warnings.push({code:`heat_${asset}`,title:`${NAMES[asset]} 급등 추격 점검`,message:`예시로 설정한 20구간 수익률 ${signed(heat)}%가 점검 기준 ${HEAT[asset]}% 이상입니다. 비중 한도를 ${caps[asset]}%로 낮췄습니다. 급등은 하락 예측 신호가 아닙니다.`});
    }
  }
  const values=scenarios.map(row=>Object.fromEntries(ASSETS.map(a=>[a,a==='crypto'?row.returns[a]:((1+row.returns[a]/100)*(1+row.fx/100)-1)*100])));
  const probabilities=weighted?scenarios.map(s=>s.probability/100):null;
  const benchmarks=Array(6).fill(0), candidates=[];
  for(let b=0;b<=caps.bonds;b+=5) for(let g=0;g<=caps.gold;g+=5) for(let c=0;c<=caps.crypto;c+=5) {
    for(let s=0;s<=Math.min(caps.stocks,100-reserve-b-g-c);s+=5) {
      const weights=[b,g,c,s], outcomes=values.map(row=>weights.reduce((sum,w,i)=>sum+w*row[ASSETS[i]]/100,0));
      const worst=Math.min(...outcomes);
      if(worst < -tolerance-1e-9) continue;
      candidates.push({weights,outcomes,worst});
      outcomes.forEach((v,i)=>{benchmarks[i]=Math.max(benchmarks[i],v);});
    }
  }
  let best, bestScore=-Infinity;
  for(const candidate of candidates) {
    const {weights,outcomes,worst}=candidate;
    const expected=weighted?outcomes.reduce((sum,v,i)=>sum+probabilities[i]*v,0):null;
    const regret=Math.max(...outcomes.map((v,i)=>benchmarks[i]-v));
    const score=weighted?expected-policy.downside*Math.max(0,-worst)-.08*regret:-regret-policy.downside*Math.max(0,-worst);
    if(score>bestScore+1e-9) {bestScore=score;best={weights,outcomes,worst,expected,regret};}
  }
  const {weights,outcomes,worst,expected,regret}=best;
  const allocation=ASSETS.map((a,i)=>({id:a,name:NAMES[a],weight:weights[i],amount:Math.floor(budget*weights[i]/100)}));
  const invested=weights.reduce((a,b)=>a+b,0);
  allocation.push({id:'cash',name:NAMES.cash,weight:100-invested,amount:budget-allocation.reduce((sum,a)=>sum+a.amount,0)});
  // Public service deliberately has no live brokerage data path.
  const ready=false;
  warnings.unshift({code:'market_not_ready',title:'가정 분석 · 실제 시세 아님',message:'공개 버전은 설명용 가정 데이터를 사용합니다. 결과는 입력한 가정의 비교이며 실제 매매 판단이나 손실 한도를 보장하지 않습니다.'});
  if(rawTotal!==null && Math.abs(rawTotal-100)>.001) warnings.push({code:'normalized',title:'확률 합계를 100%로 환산',message:`입력 합계 ${rawTotal}%를 상대 비율로 사용했습니다.`});
  const focusReturns=values.map(row=>row[focus]), focusWorst=Math.min(...focusReturns);
  const focusExpected=weighted?focusReturns.reduce((sum,v,i)=>sum+probabilities[i]*v,0):null;
  if(focusWorst < -tolerance) warnings.push({code:'focus_loss',title:`${NAMES[focus]} 집중 투자 점검`,message:`이 자산에 전액을 넣으면 제시된 경우 중 ${focusWorst.toFixed(1)}% 손실이 납니다. 설정한 허용 손실 ${tolerance}%를 넘습니다.`});
  if(focusExpected!==null && focusExpected<0) warnings.push({code:'focus_expectation',title:'선택한 가정과 투자 방향 충돌',message:`현재 확률·수익률 가정에서 ${NAMES[focus]}의 가중 평균 손익은 ${signed(focusExpected)}%입니다.`});
  const ranking=ASSETS.map(a=>({id:a,name:NAMES[a],expectedReturn:weighted?values.reduce((sum,row,i)=>sum+probabilities[i]*row[a],0):null,bestReturn:Math.max(...values.map(row=>row[a])),worstReturn:Math.min(...values.map(row=>row[a])),cap:caps[a]}));
  ranking.sort((a,b)=>weighted?b.expectedReturn-a.expectedReturn:b.worstReturn-a.worstReturn);
  return {modelVersion:'1.1-web',analysisMode,allocation,caps,expectedReturn:expected,bestReturn:Math.max(...outcomes),worstReturn:worst,worstRegret:regret,
    scenarios:scenarios.map((row,i)=>({...row,krwReturns:values[i],portfolioReturn:outcomes[i],benchmarkReturn:benchmarks[i],regret:benchmarks[i]-outcomes[i],profit:halfEven(budget*outcomes[i]/100)})),
    ranking,warnings,marketReady:ready,decision:invested===0?'wait':'diversify',
    focus:{id:focus,name:NAMES[focus],expectedReturn:focusExpected,bestReturn:Math.max(...focusReturns),worstReturn:focusWorst,exceedsTolerance:focusWorst < -tolerance},
    policy:{name:policy.name,cashFloor:reserve,downsidePenalty:policy.downside,regretPenalty:weighted?.08:1,step:5},budget};
}
