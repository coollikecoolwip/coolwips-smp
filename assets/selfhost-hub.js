/* Player Hub public report intake. Only the configured, private report API is used. */
(() => {
  'use strict';
  const base=(window.COOLWIPS_HUB||{}).selfHostedApi;
  const $=id=>document.getElementById(id);
  const form=$('report-form'),ticket=$('ticket-form'),category=$('report-category');
  const mode=$('report-mode'),receipt=$('report-receipt'),submit=$('submit-report'),check=$('check-ticket');
  const reportResult=$('report-result'),ticketResult=$('ticket-result'),ticketCode=$('ticket-code');
  const validCategories=new Set(['player','appeal','claim','waypoint','other']);
  const codePattern=/^[0-9a-f]{48}$/i;
  const statuses={open:'Open',reviewing:'In review',resolved:'Resolved',closed:'Closed'};
  if(base!=='https://staff.coolwip.xyz'){
    mode.textContent='The private report service is unavailable. Ask staff in Discord for help submitting a report.';
    return;
  }
  mode.textContent='Submitted privately to CoolWips staff. You’ll receive a ticket code.';
  submit.disabled=false;check.disabled=false;
  const requested=new URLSearchParams(location.search).get('report');
  if(validCategories.has(requested))category.value=requested;
  function toggleLocation(){
    const active=['claim','waypoint'].includes(category.value),field=$('report-location');
    field.hidden=!active;
    field.querySelectorAll('input,select').forEach(input=>input.disabled=!active);
    $('report-reference-label').textContent=category.value==='claim'?'Claim name':'Waypoint name';
    $('report-world').required=active;
    $('report-reference').required=active;
  }
  toggleLocation();
  category.addEventListener('change',toggleLocation);form.addEventListener('reset',()=>queueMicrotask(toggleLocation));
  const supportLink='https://discord.gg/KDA3Z7n954';
  function selectValue(value,node){
    const input=document.createElement('input');input.value=value;input.readOnly=true;input.setAttribute('aria-label','Copy this code manually');
    const old=node.querySelector('.temporary-copy');if(old)old.remove();input.className='temporary-copy';node.append(input);
    input.focus();input.select();
  }
  async function copy(value,fallback){
    try{await navigator.clipboard.writeText(value);return true}catch{selectValue(value,fallback);return false}
  }
  function renderError(output, message, code){
    output.dataset.state='error';output.replaceChildren(document.createTextNode(message));
    if(!code)return;
    const support=document.createElement('span');support.className='report-support-code';
    const label=document.createElement('code');label.textContent=code;
    const button=document.createElement('button');button.type='button';button.className='outline support-copy';button.textContent='Copy support code';
    const response=document.createElement('span');response.setAttribute('role','status');
    button.addEventListener('click',async()=>{response.textContent=await copy(code,support)?'Code copied.':'Copy the selected code.'});
    const link=document.createElement('a');link.href=supportLink;link.rel='noopener noreferrer';link.target='_blank';link.textContent='Get help';
    support.append(label,button,link,response);output.append(support);
  }
  function message(output,text,state=''){
    output.dataset.state=state;output.textContent=text;
  }
  async function post(action,payload){
    let r;
    try{
      r=await fetch(base+'/v1/'+action,{method:'POST',credentials:'omit',headers:{'Content-Type':'application/json'},body:JSON.stringify(payload),signal:AbortSignal.timeout(15000)});
    }catch{throw {message:action==='reports'?'The connection was interrupted and no receipt was confirmed. Ask staff before trying again.':'Could not reach the status service. Check your connection and try again.',code:'CW-CONNECTION'}}
    if(r.status===429)throw {message:'Too many requests. Wait before trying again, or contact staff if this is urgent.',code:'CW-RATE-LIMIT'};
    if(r.status===400||r.status===422)throw {message:action==='reports'?'Check the highlighted fields, then submit again.':'Check the 48-character ticket code and try again.',code:'CW-INVALID'};
    if(!r.ok)throw {message:'The private report service couldn’t complete this request. Keep your details and try again later.',code:'CW-SERVICE'};
    const data=await r.json().catch(()=>null);
    if(!data||typeof data!=='object')throw {message:'The service returned no confirmation. Ask staff before sending the report again.',code:'CW-NO-CONFIRMATION'};
    return data;
  }
  function focusReportView(){
    if(!location.hash.startsWith('#reports?'))return;
    const target=new URLSearchParams(location.hash.split('?')[1]||'').get('view');
    if(!['new','track'].includes(target))return;
    requestAnimationFrame(()=>$(target==='track'?'ticket-code':'report-category').focus());
  }
  window.addEventListener('hashchange',focusReportView);focusReportView();
  form.onsubmit=async e=>{
    e.preventDefault();if(submit.disabled||!form.reportValidity())return;
    const username=$('report-username').value.trim(),body=$('report-details').value.trim(),type=category.value;
    if(username.length<2||body.length<12){renderError(reportResult,'Enter your Minecraft name and at least 12 characters about the issue.');return}
    const locationIssue=['claim','waypoint'].includes(type);
    const reference=$('report-reference').value.trim(),world=$('report-world').value,coordinates=$('report-coordinates').value.trim();
    if(locationIssue&&!reference){renderError(reportResult,'Enter the claim or waypoint name.');$('report-reference').focus();return}
    const details=locationIssue?[[type==='claim'?'Claim':'Waypoint',reference],['World',world],['Coordinates',coordinates],['Details',body]].filter(([,value])=>value).map(([label,value])=>label+': '+value).join('\n'):body;
    submit.disabled=true;message(reportResult,'Sending your private report…');
    try{
      const result=await post('reports',{category:type,username,details});
      if(typeof result.code!=='string'||!codePattern.test(result.code))throw {message:'The service returned no ticket code. Ask staff before submitting again.',code:'CW-NO-RECEIPT'};
      $('report-receipt-code').textContent=result.code;
      $('report-receipt-note').replaceChildren();
      receipt.hidden=false;
      message(reportResult,'');form.reset();receipt.focus();
    }catch(error){renderError(reportResult,error.message||'Unable to submit your report.',error.code||'CW-SERVICE')}
    finally{submit.disabled=false}
  };
  $('copy-ticket-code').addEventListener('click',async()=>{
    const note=$('report-receipt-note');note.replaceChildren();
    const copied=await copy($('report-receipt-code').textContent,note);
    if(copied)note.textContent='Ticket code copied.';
  });
  $('track-new-report').addEventListener('click',()=>{
    ticketCode.value=$('report-receipt-code').textContent;
    location.hash='reports?view=track';ticketCode.focus();
  });
  ticket.onsubmit=async e=>{
    e.preventDefault();if(check.disabled||!ticket.reportValidity())return;
    const code=ticketCode.value.trim().toLowerCase();
    if(!codePattern.test(code)){renderError(ticketResult,'Enter the 48-character ticket code from your receipt.');return}
    check.disabled=true;message(ticketResult,'Checking report status…');
    try{
      const result=await post('report-status',{code});
      if(Object.hasOwn(statuses,result.status))message(ticketResult,'Status: '+statuses[result.status]+'.','success');
      else renderError(ticketResult,'No report matched that code. Copy it again from your receipt and retry.','CW-NOT-FOUND');
    }catch(error){renderError(ticketResult,error.message||'Unable to check the status.',error.code||'CW-SERVICE')}
    finally{check.disabled=false}
  };
})();
