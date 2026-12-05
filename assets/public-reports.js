/* Public report intake uses the same rate-limited, private queue as the Player Hub. */
(()=>{'use strict';
const base='https://staff.coolwip.xyz/v1/';
const statusNames={open:'Open',reviewing:'In review',resolved:'Resolved',closed:'Closed',unknown:'No matching report'};
const show=(node,text)=>{node.textContent=text};
async function post(route,body){
 const r=await fetch(base+route,{method:'POST',mode:'cors',credentials:'omit',headers:{'Content-Type':'application/json'},body:JSON.stringify(body),signal:AbortSignal.timeout(15000)});
 if(r.status===429)throw Error('Too many attempts. Please try again later.');
 if(!r.ok)throw Error('The service did not accept the request. Check the form and try again.');
 return r.json();
}
for(const form of document.querySelectorAll('.public-report-form')){
 const btn=form.querySelector('button[type=submit]'),feedback=form.querySelector('[role=status]');
 btn.disabled=false;
 form.addEventListener('submit',async e=>{
  e.preventDefault();if(btn.disabled||!form.reportValidity())return;
  const fields=Object.fromEntries([...new FormData(form)].map(([k,v])=>[k,String(v).trim()]));
  if(fields.username.length<2||fields.details.length<12){show(feedback,'Enter a username and at least 12 characters describing the issue.');return}
  const detail=[fields.reference?'Reference: '+fields.reference:'','World: '+fields.world,fields.coordinates?'Coordinates: '+fields.coordinates:'','Details: '+fields.details].filter(Boolean).join('\n');
  btn.disabled=true;show(feedback,'Sending your private report…');
  try{
   const {code}=await post('reports',{category:form.dataset.category,username:fields.username,details:detail});
   if(typeof code!=='string'||!/^[a-f0-9]{48}$/i.test(code))throw Error('No receipt was returned. Ask staff before resending.');
   const receipt=document.createElement('code');receipt.className='public-report-receipt';receipt.textContent=code;
   feedback.replaceChildren('Report submitted. Keep this ticket code private:',receipt);
   form.reset();
  }catch(err){show(feedback,err.message||'Could not submit the report.')}finally{btn.disabled=false}
 });
}
const ticket=document.getElementById('public-ticket-form'),check=ticket.querySelector('button'),result=document.getElementById('public-ticket-feedback');
check.disabled=false;
ticket.addEventListener('submit',async e=>{
 e.preventDefault();if(check.disabled||!ticket.reportValidity())return;
 check.disabled=true;show(result,'Checking report status…');
 try{const {status}=await post('report-status',{code:ticket.elements.code.value.trim().toLowerCase()});show(result,statusNames[status]?'Status: '+statusNames[status]+'.':'Report status unavailable.')}
 catch(err){show(result,err.message||'Could not look up this report.')}finally{check.disabled=false}
});
for(const link of document.querySelectorAll('[data-open-report]'))link.addEventListener('click',()=>{const panel=document.getElementById('report-'+link.dataset.openReport);if(panel)panel.open=true});
if(/^#report-(waypoint|claim)$/.test(location.hash)){document.getElementById(location.hash.slice(1)).open=true}
})();
