/* CoolWips SMP Player Hub - no secrets or private server details in this public file. */
(()=>{'use strict';
const cfg=Object.assign({javaAddress:'play.coolwip.xyz',javaVersion:'26.2',bedrockAddress:'coolwip.playit.plus',bedrockPort:19132,bedrockConfirmed:true,statsUrl:'assets/data/players.json',marketUrl:'assets/data/market.json',updatesUrl:'assets/data/updates.json',supabaseUrl:'',supabasePublishableKey:''},window.COOLWIPS_HUB||{});
const $=id=>document.getElementById(id);
const tabs=['status','join','leaderboards','market','players','reports','staff','updates'];
const model={players:[],market:[],updates:[],events:[],accessToken:null,balancesUpdated:null,feedsLoading:true};
const fmtNumber=n=>Number.isFinite(Number(n))?Number(n).toLocaleString('en-US'):'—';
const safeDate=v=>{if(!v)return 'Not supplied';const d=new Date(v);return Number.isFinite(d.getTime())?d.toLocaleDateString(undefined,{year:'numeric',month:'short',day:'numeric'}):'Not supplied'};
const el=(tag,klass,content)=>{const item=document.createElement(tag);if(klass)item.className=klass;if(content!==undefined)item.textContent=String(content);return item};
function notice(message){const n=$('global-notice');n.textContent=message;n.hidden=false;clearTimeout(notice.timer);notice.timer=setTimeout(()=>n.hidden=true,4500)}
function showTab(){const requested=location.hash.slice(1);if(requested==='staff'){location.replace('https://staff.coolwip.xyz/staff');return}const tab=tabs.includes(requested)?requested:'status';for(const t of tabs){const view=$(t);if(view)view.hidden=t!==tab}document.querySelectorAll('[data-tab]').forEach(a=>{const active=a.dataset.tab===tab;a.classList.toggle('active',active);if(active)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current')});}
window.addEventListener('hashchange',showTab);showTab();
$('year').textContent=String(new Date().getFullYear());
$('java-build-chip').textContent=cfg.javaVersion;$('java-address').textContent=cfg.javaAddress;$('join-java').textContent=cfg.javaAddress;
$('bedrock-address').textContent=cfg.bedrockAddress||'Not configured';
$('join-bedrock').textContent=cfg.bedrockAddress||'Custom address pending';
$('join-bedrock-port').textContent='Port: '+(cfg.bedrockPort||19132)+(cfg.bedrockConfirmed?'':' · confirm your new custom address');
async function copy(value){try{await navigator.clipboard.writeText(value);notice('Copied: '+value)}catch{notice('Copy manually: '+value)}}
document.querySelectorAll('[data-copy-address]').forEach(btn=>btn.addEventListener('click',()=>{const which=btn.dataset.copyAddress;const host=which==='java'?cfg.javaAddress:cfg.bedrockAddress;if(host)copy(host);else notice('Server address has not been configured')}));
async function fetchJson(url,timeout=12000){const ctrl=new AbortController();const timer=setTimeout(()=>ctrl.abort(),timeout);try{const response=await fetch(url,{signal:ctrl.signal,cache:'no-store'});if(!response.ok)throw Error('HTTP '+response.status);return await response.json()}finally{clearTimeout(timer)}}
async function checkEdition(edition,host){const state=$(edition+'-state'),count=$(edition+'-count'),version=$(edition+'-version');state.className='status-pill';state.textContent='Checking…';count.textContent='—';version.textContent='Contacting server status service…';if(!host){state.textContent='Not configured';version.textContent='Add an address in hub-config.js';return}
if(edition==='bedrock'){
  // NetherNet signaling is HTTP(S), not the older RakNet UDP server-list ping.
  // Do not interpret a failed external checker as proof that gameplay is offline.
  const port=Number(cfg.bedrockPort)||19132;
  const url='https://icefetch.tools.kt04.com/api/info?host='+encodeURIComponent(host)+'&port='+encodeURIComponent(port);
  try{
    const data=await fetchJson(url,15000);
    if(data&&data.ok===true&&data.info&&typeof data.info==='object'&&Number(data.status)>=200&&Number(data.status)<300){
      state.textContent='Online';state.classList.add('online');
      count.textContent=Number.isFinite(Number(data.info.players))?fmtNumber(data.info.players):'—';
      version.textContent=data.info.version?'Version: '+String(data.info.version):'NetherNet signaling responding';
    }else{
      state.textContent='Status unavailable';
      version.textContent='NetherNet could not be verified. Try connecting in Minecraft.';
    }
  }catch(err){
    state.textContent='Status unavailable';
    version.textContent='NetherNet check unavailable. The server may still be online.';
  }
  return;
}
try{const result=await fetchJson('https://api.mcstatus.io/v2/status/java/'+encodeURIComponent(host)+'?query=false',15000);
if(result.online===true){state.textContent='Online';state.classList.add('online');count.textContent=fmtNumber(result.players&&result.players.online);version.textContent='Java version: '+(cfg.javaVersion||'26.2');}
else if(result.online===false){state.textContent='Offline (check)';state.classList.add('offline');version.textContent='Status API could not reach the server';}
else{state.textContent='Unavailable';version.textContent='No reliable result available';}}
catch(err){state.textContent='Unavailable';version.textContent='Could not complete public status check';}
}
async function refreshStatus(){const btn=$('refresh-status');btn.disabled=true;await Promise.all([checkEdition('java',cfg.javaAddress),checkEdition('bedrock',cfg.bedrockAddress)]);btn.disabled=false;$('status-note').textContent='Last checked: '+new Date().toLocaleTimeString()+'. Java status: mcstatus.io. Bedrock NetherNet status: iceFetch. A failed Bedrock check does not prove the server is offline.';}
$('refresh-status').addEventListener('click',refreshStatus);refreshStatus();setInterval(()=>{if(document.visibilityState==='visible')refreshStatus()},180000);
const profilePattern=/^(?:[A-Za-z0-9_]{3,16}|[.][A-Za-z0-9_]{1,16})$/;
const formatBalance=n=>'$'+Number(n).toLocaleString('en-US',{maximumFractionDigits:6});
function feedStamp(updatedAt){
 const timestamp=Date.parse(updatedAt);
 if(!Number.isFinite(timestamp))return '';
 const local=new Intl.DateTimeFormat(undefined,{dateStyle:'medium',timeStyle:'short'}).format(timestamp);
 return 'Updated '+local+(Date.now()-timestamp>2*60*60*1000?' · newer data may be unavailable':'');
}
async function loadEconomyFeed(path,fallback,key){
 if(cfg.economyFeedBase){
  try{const feed=await fetchJson(new URL(path,cfg.economyFeedBase),5000);if(Array.isArray(feed[key])&&Date.parse(feed.updatedAt))return feed;}catch{}
 }
 return fetchJson(fallback);
}
async function loadPublicFeeds(){
 const updates=fetchJson(cfg.updatesUrl).then(result=>{model.updates=Array.isArray(result.updates)?result.updates:[];model.events=Array.isArray(result.events)?result.events:[]},()=>{}).then(renderFeeds);
 const [p,m]=await Promise.allSettled([loadEconomyFeed('balances',cfg.statsUrl,'players'),loadEconomyFeed('market',cfg.marketUrl,'items')]);
 if(p.status==='fulfilled'&&Array.isArray(p.value.players)){
  model.players=p.value.players.filter(v=>v&&typeof v.name==='string'&&profilePattern.test(v.name)&&Number.isSafeInteger(v.balance)&&v.balance>=0);
  model.balancesUpdated=p.value.updatedAt;
 }
 if(m.status==='fulfilled'&&Array.isArray(m.value.items)){
  model.market=m.value.items.filter(v=>v&&typeof v.name==='string'&&((typeof v.buy==='number'&&Number.isFinite(v.buy))||(typeof v.sell==='number'&&Number.isFinite(v.sell))));
 }
 $('leaderboard-updated').textContent=[feedStamp(model.balancesUpdated),'Only verified linked player accounts appear.'].filter(Boolean).join(' · ');
 $('market-updated').textContent=[m.status==='fulfilled'?feedStamp(m.value.updatedAt):'','These are reference prices, not player-specific quotes.'].filter(Boolean).join(' · ');
 model.feedsLoading=false;renderLeaders();renderMarket();if(!$('player-profile').hidden)renderProfile($('player-search').value.trim());
 await updates;
}
function addCell(row,value,klass){const cell=el('td',klass,String(value));row.appendChild(cell);return cell}
function renderLeaders(){
 const body=$('leaderboard-rows');body.replaceChildren();
 const query=$('leaderboard-search').value.trim().toLowerCase();
 const ranked=[...model.players].sort((a,b)=>b.balance-a.balance||a.name.localeCompare(b.name));
 const filtered=ranked.map((player,index)=>({player,rank:index+1})).filter(r=>r.player.name.toLowerCase().includes(query));
 if($('leaderboard-sort').value==='name')filtered.sort((a,b)=>a.player.name.localeCompare(b.player.name));
 for(const {player,rank} of filtered){
  const tr=el('tr');addCell(tr,rank);const td=el('td'),link=el('a','player-link',player.name);
  link.href='#players';link.addEventListener('click',()=>{$('player-search').value=player.name;renderProfile(player.name)});
  td.appendChild(link);tr.appendChild(td);addCell(tr,formatBalance(player.balance));body.appendChild(tr);
 }
 $('leaderboard-empty').hidden=filtered.length>0;
 $('leaderboard-empty').textContent=model.players.length?'No players match your search.':'No published player balances are available right now.';
}
$('leaderboard-search').addEventListener('input',renderLeaders);$('leaderboard-sort').addEventListener('change',renderLeaders);
function renderMarket(){const body=$('market-rows');body.replaceChildren();const q=$('market-search').value.trim().toLowerCase();const category=$('market-category').value;const categories=[...new Set(model.market.map(x=>x.category).filter(x=>typeof x==='string'&&x))].sort();const select=$('market-category');if(select.options.length!==categories.length+1){select.replaceChildren(new Option('All categories',''));for(const name of categories)select.add(new Option(name,name));select.value=category;}
const items=model.market.filter(i=>(!category||i.category===category)&&i.name.toLowerCase().includes(q)).sort((a,b)=>a.name.localeCompare(b.name));
for(const item of items){
 const tr=el('tr');addCell(tr,item.name);addCell(tr,item.category||'Other');
 addCell(tr,typeof item.buy==='number'?formatBalance(item.buy):'—');addCell(tr,typeof item.sell==='number'?formatBalance(item.sell):'—');body.appendChild(tr);
}
$('market-empty').hidden=items.length>0;$('market-empty').textContent=model.market.length?'No items match your filters.':'No configured prices are available right now.';}
$('market-search').addEventListener('input',renderMarket);$('market-category').addEventListener('change',renderMarket);
function renderProfile(name){
 if(!profilePattern.test(name)){notice('Enter a valid Java username or a linked Bedrock name beginning with a dot.');return}
 const record=model.players.find(p=>p.name.toLowerCase()===name.toLowerCase());
 $('player-profile').hidden=false;$('player-name').textContent=record?record.name:name;
 const avatar=$('player-avatar');avatar.src=record&&!record.name.startsWith('.')?'https://mc-heads.net/avatar/'+encodeURIComponent(record.name)+'/104':'assets/coolwips-logo-v2.webp';avatar.alt=record&&!record.name.startsWith('.')?'Minecraft avatar for '+record.name:'';
 $('player-summary').textContent=record?'Verified CoolWips SMP player':model.feedsLoading?'Checking published player records…':(!model.balancesUpdated?'Published player records are temporarily unavailable.':'No published balance was found for this username.');
 const stats=$('player-stats');stats.replaceChildren();
 if(record){
  const balance=el('div','profile-fact');balance.append(el('small','','In-game bank balance'),el('strong','',formatBalance(record.balance)));stats.append(balance);
  const rank=[...model.players].sort((a,b)=>b.balance-a.balance||a.name.localeCompare(b.name)).indexOf(record)+1;
  const ranking=el('div','profile-fact');ranking.append(el('small','','Balance leaderboard'),el('strong','','#'+rank));stats.append(ranking);
 }
}
$('player-form').addEventListener('submit',event=>{event.preventDefault();renderProfile($('player-search').value.trim())});
function renderFeed(listId,items,emptyText){const holder=$(listId);holder.replaceChildren();if(!items.length){holder.appendChild(el('div','feed-card empty-state',emptyText));return}const sorted=[...items].sort((a,b)=>String(b.date||'').localeCompare(String(a.date||'')));for(const item of sorted){if(!item||typeof item.title!=='string')continue;const article=el('article','feed-card');article.appendChild(el('span','kind',item.category||'Community'));article.appendChild(el('h3','',item.title));if(item.date){const time=el('time','',safeDate(item.date));time.dateTime=item.date;article.appendChild(time)}if(item.description)article.appendChild(el('p','',item.description));holder.appendChild(article)}}
function renderFeeds(){renderFeed('updates-list',model.updates,'No announcements have been published yet.');renderFeed('events-list',model.events,'No upcoming events have been announced yet.')}
function hasBackend(){return /^https:\/\/[-\w.]+\.supabase\.co\/?$/.test(cfg.supabaseUrl)&&typeof cfg.supabasePublishableKey==='string'&&cfg.supabasePublishableKey.length>10}
const backend=hasBackend();if(backend){$('report-mode').textContent='Reports are submitted securely to the private ticket database.'}else{$('report-mode').textContent='The private ticket database is not connected yet. Submit opens an email draft addressed to CoolWips SMP reports.';}
async function api(path,body,token,method='POST'){if(!backend)throw Error('Secure ticket backend is not configured');const url=cfg.supabaseUrl.replace(/\/$/,'')+path;const headers={'apikey':cfg.supabasePublishableKey};if(token)headers.Authorization='Bearer '+token;if(body!==undefined)headers['Content-Type']='application/json';if(path.includes('/rest/v1/'))headers.Prefer='return=representation';const r=await fetch(url,{method,headers,body:body===undefined?undefined:JSON.stringify(body)});const text=await r.text();let data;try{data=text?JSON.parse(text):null}catch{data=text}if(!r.ok)throw Error(data&&typeof data==='object'?(data.message||data.error_description||data.error||'Request failed'):'Request failed');return data}
$('report-form').addEventListener('submit',async event=>{event.preventDefault();const category=$('report-category').value,username=$('report-username').value.trim(),details=$('report-details').value.trim(),output=$('report-result');if(username.length<2||username.length>32||details.length<12){output.textContent='Please provide your username and at least 12 characters of detail.';return}const btn=$('submit-report');btn.disabled=true;output.textContent='';try{if(backend){const code=await api('/rest/v1/rpc/submit_report',{p_category:category,p_username:username,p_details:details});output.textContent='Report submitted. Save your private ticket code: '+String(code);$('report-form').reset()}else{const subject='CoolWips SMP '+category+' report - '+username;const body='Minecraft username: '+username+'\nCategory: '+category+'\n\nDetails:\n'+details;const mailto='mailto:'+encodeURIComponent(cfg.reportsEmail||'admin@coolwip.xyz')+'?subject='+encodeURIComponent(subject)+'&body='+encodeURIComponent(body);const link=el('a');link.href=mailto;document.body.appendChild(link);link.click();link.remove();output.textContent='Your email app should open a draft. You must send the email to submit your report.';}}catch(e){output.textContent='Could not submit the report: '+e.message}finally{btn.disabled=false}});
$('ticket-form').addEventListener('submit',async event=>{event.preventDefault();const output=$('ticket-result'),code=$('ticket-code').value.trim();if(!backend){output.textContent='Online ticket tracking requires the private ticket backend to be configured.';return}if(!/^[a-f0-9]{24}$/.test(code)){output.textContent='Enter the 24-character ticket code you received.';return}output.textContent='Checking…';try{const result=await api('/rest/v1/rpc/report_status',{p_code:code});output.textContent=Array.isArray(result)&&result[0]?'Status: '+result[0].status+' (submitted '+safeDate(result[0].submitted_at)+')':'No ticket found for that code.'}catch(e){output.textContent='Unable to check ticket: '+e.message}});
loadPublicFeeds();
})();
