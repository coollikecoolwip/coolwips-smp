
(()=>{'use strict';
 const find=id=>document.getElementById(id);
 const picker=find('join-device-picker');
 if(picker){
  picker.hidden=false;
  const buttons=[...picker.querySelectorAll('[data-select-device]')];
  function select(mode){
   if(!['java','bedrock','console'].includes(mode))return;
   for(const b of buttons)b.setAttribute('aria-pressed',String(b.dataset.selectDevice===mode));
   find('join-java-option').hidden=mode!=='java';
   find('join-bedrock-option').hidden=mode==='java';
   find('join-bedrock-heading').textContent=mode==='console'?'Console (Bedrock)':'Bedrock Edition';
   find('join-console-steps').hidden=mode!=='console';
   find('join-bedrock-steps').hidden=mode==='console';
  }
  select(location.hash==='#console'?'console':'java');
  for(const b of buttons)b.addEventListener('click',()=>select(b.dataset.selectDevice));
  for(const a of document.querySelectorAll('[data-join-device]'))a.addEventListener('click',()=>select(a.dataset.joinDevice));
 }
 function openMatchingReport(){
  const id=location.hash.slice(1);
  if(['report-claim','report-waypoint'].includes(id)){
   const form=find(id);
   if(form)form.open=true;
  }
 }
 for(const a of document.querySelectorAll('[data-open-report]'))a.addEventListener('click',()=>{
  const form=find(a.dataset.openReport);if(form)form.open=true;
 });
 addEventListener('hashchange',openMatchingReport);
 openMatchingReport();
 async function loadStatus(){
  const editions={
   java:['https://api.mcstatus.io/v2/status/java/play.coolwip.xyz?query=false',d=>d?.online===true?'online':d?.online===false?'offline':'unavailable'],
   bedrock:['https://icefetch.tools.kt04.com/api/info?host=coolwip.playit.plus&port=19132',d=>d?.ok===true&&d.info&&Number(d.status)>=200&&Number(d.status)<300?'online':'unavailable']
  };
  await Promise.all(Object.entries(editions).map(async ([edition,[url,interpret]])=>{
   const badge=document.querySelector('[data-edition-status="'+edition+'"]');if(!badge)return;
   let state='unavailable';const ctl=new AbortController(),timer=setTimeout(()=>ctl.abort(),8500);
   try{const r=await fetch(url,{signal:ctl.signal,credentials:'omit'});if(r.ok)state=interpret(await r.json())}catch{}finally{clearTimeout(timer)}
   badge.dataset.state=state;
   badge.textContent=state==='online'?'Online':state==='offline'?'Offline (check)':'Status unavailable';
  }));
 }
 const join=find('join');
 if(join&&'IntersectionObserver' in window){
  const observer=new IntersectionObserver(entries=>{if(entries.some(e=>e.isIntersecting)){observer.disconnect();loadStatus()}},{rootMargin:'250px'});
  observer.observe(join);
 }else loadStatus();
})();

