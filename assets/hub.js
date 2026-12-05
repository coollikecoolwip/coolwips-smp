/* CoolWips SMP Player Hub - no secrets or private server details in this public file. */
(()=>{'use strict';
const cfg=Object.assign({javaAddress:'play.coolwip.xyz',javaVersion:'26.2',bedrockAddress:'coolwip.playit.plus',bedrockPort:19132,bedrockConfirmed:true,statsUrl:'assets/data/players.json',marketUrl:'assets/data/market.json',updatesUrl:'assets/data/updates.json',supabaseUrl:'',supabasePublishableKey:''},window.COOLWIPS_HUB||{});
const $=id=>document.getElementById(id);
const tabs=['status','join','leaderboards','market','players','reports','staff','updates'];
const sectionId=()=>location.hash.slice(1).split('?')[0];
const sectionParams=()=>new URLSearchParams(location.hash.split('?')[1]||'');
document.querySelector('.skip').addEventListener('click',event=>{event.preventDefault();$('main').focus()});
const model={players:[],market:[],updates:[],events:[],accessToken:null,balancesUpdated:null,feedsLoading:true};
const fmtNumber=n=>Number.isFinite(Number(n))?Number(n).toLocaleString('en-US'):'—';
const safeDate=v=>{if(!v)return 'Not supplied';const d=new Date(v);return Number.isFinite(d.getTime())?d.toLocaleDateString(undefined,{year:'numeric',month:'short',day:'numeric'}):'Not supplied'};
const el=(tag,klass,content)=>{const item=document.createElement(tag);if(klass)item.className=klass;if(content!==undefined)item.textContent=String(content);return item};
function notice(message){const n=$('global-notice');n.textContent=message;n.hidden=false;clearTimeout(notice.timer);notice.timer=setTimeout(()=>n.hidden=true,4500)}
function showTab(){const requested=sectionId();if(requested==='staff'){location.replace('https://staff.coolwip.xyz/staff');return}const tab=tabs.includes(requested)?requested:'status';for(const t of tabs){const view=$(t);if(view)view.hidden=t!==tab}document.querySelectorAll('[data-tab]').forEach(a=>{const active=a.dataset.tab===tab;a.classList.toggle('active',active);if(active)a.setAttribute('aria-current','page');else a.removeAttribute('aria-current')});}
window.addEventListener('hashchange',showTab);showTab();
$('year').textContent=String(new Date().getFullYear());
$('java-build-chip').textContent=cfg.javaVersion;$('java-address').textContent=cfg.javaAddress;$('join-java').textContent=cfg.javaAddress;
$('bedrock-address').textContent=cfg.bedrockAddress||'Not configured';
$('join-bedrock').textContent=cfg.bedrockAddress||'Custom address pending';
$('join-bedrock-port').textContent='Port: '+(cfg.bedrockPort||19132)+(cfg.bedrockConfirmed?'':' · confirm your new custom address');
async function copy(value){try{await navigator.clipboard.writeText(value);notice('Copied: '+value)}catch{const field=$('hub-copy-fallback');field.hidden=false;field.value=value;field.focus();field.select();notice('Copy the selected text.');}}
document.querySelectorAll('[data-share-view]').forEach(button=>button.addEventListener('click',()=>{const url=new URL(location.href);url.hash=button.dataset.shareView;copy(url.href)}));
document.querySelectorAll('[data-copy-address]').forEach(btn=>btn.addEventListener('click',()=>{const which=btn.dataset.copyAddress;const host=which==='java'?cfg.javaAddress:cfg.bedrockAddress;if(host)copy(host);else notice('Server address has not been configured')}));
async function fetchJson(url,timeout=12000){const ctrl=new AbortController();const timer=setTimeout(()=>ctrl.abort(),timeout);try{const response=await fetch(url,{signal:ctrl.signal,cache:'no-store'});if(!response.ok)throw Error('HTTP '+response.status);return await response.json()}finally{clearTimeout(timer)}}
function showStatus(edition,state,detail,players){
 const statusEl=$(edition+'-state');statusEl.className='status-pill '+state;
 statusEl.textContent={checking:'Checking…',online:'Online',offline:'Offline',unavailable:'Status unavailable'}[state];
 $(edition+'-count').textContent=Number.isFinite(players)?fmtNumber(players):'—';
 $(edition+'-version').textContent=detail;
}
async function checkEdition(edition,host){
 showStatus(edition,'checking','Contacting status service.');
 if(!host){showStatus(edition,'unavailable','Server address has not been configured.');return}
 const bedrock=edition==='bedrock',port=Number(cfg.bedrockPort)||19132;
 const url=bedrock?'https://icefetch.tools.kt04.com/api/info?host='+encodeURIComponent(host)+'&port='+encodeURIComponent(port):'https://api.mcstatus.io/v2/status/java/'+encodeURIComponent(host)+'?query=false';
 try{
  const result=await fetchJson(url,15000);
  if(bedrock){
   const info=result?.info;
   if(result?.ok===true&&info&&Number(result.status)>=200&&Number(result.status)<300){
    if(info.online===false){showStatus(edition,'offline','The Bedrock check reports this server is offline.');return}
    showStatus(edition,'online',info.version?'Version: '+String(info.version):'NetherNet signaling responding.',typeof info.players==='number'?info.players:undefined);return;
   }
  }else{
   if(result?.online===true){showStatus(edition,'online','Java version: '+cfg.javaVersion,result.players?.online);return}
   if(result?.online===false){showStatus(edition,'offline','The Java check reports this server is offline.');return}
  }
  showStatus(edition,'unavailable','The status service could not verify this server. Try joining in Minecraft.');
 }catch{showStatus(edition,'unavailable','Could not contact the status service. The server may still be online.')}
}
async function refreshStatus(){
 const btn=$('refresh-status');if(btn.disabled)return;
 btn.disabled=true;
 try{await Promise.all([checkEdition('java',cfg.javaAddress),checkEdition('bedrock',cfg.bedrockAddress)]);
 $('status-note').textContent='Last checked '+new Date().toLocaleTimeString()+'. Java: mcstatus.io. Bedrock: iceFetch. Status unavailable does not mean offline.'}
 finally{btn.disabled=false}
}
$('refresh-status').addEventListener('click',refreshStatus);refreshStatus();setInterval(()=>{if(document.visibilityState==='visible')refreshStatus()},180000);
const profilePattern=/^(?:[A-Za-z0-9_]{3,16}|[.][A-Za-z0-9_]{1,16})$/;
const formatBalance=n=>'$'+Number(n).toLocaleString('en-US');
const formatPrice=n=>'$'+Number(n).toLocaleString('en-US',{minimumFractionDigits:2,maximumFractionDigits:6});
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
 $('market-updated').textContent=(m.status==='fulfilled'&&feedStamp(m.value.updatedAt))||'Price freshness unavailable.';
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
  const tr=el('tr','leaderboard-row');addCell(tr,rank,'leaderboard-rank');
  const td=el('td'),link=el('a','player-link',player.name);
  const arrow=el('span','player-chevron','›');arrow.setAttribute('aria-hidden','true');link.append(arrow);
  link.href='#players?name='+encodeURIComponent(player.name);
  tr.addEventListener('click',event=>{if(!event.target.closest('a')&&!window.getSelection()?.toString())link.click()});
  td.appendChild(link);tr.appendChild(td);addCell(tr,formatBalance(player.balance),'hub-amount');body.appendChild(tr);
 }
 $('leaderboard-empty').hidden=filtered.length>0;
 $('leaderboard-empty').textContent=model.players.length?'No players match your search.':'No published player balances are available right now.';
}
$('leaderboard-search').addEventListener('input',renderLeaders);$('leaderboard-sort').addEventListener('change',renderLeaders);
let marketLimit=60;
function marketCell(row,label,value,classes){
 const cell=el('td',classes);cell.setAttribute('role','cell');
 if(label){const tag=el('span','market-cell-label',label);tag.setAttribute('aria-hidden','true');cell.append(tag)}
 cell.append(el('span','market-cell-value',value));row.append(cell);
}
function renderMarket(){
 const body=$('market-rows');body.replaceChildren();
 const query=$('market-search').value.trim().toLowerCase(),select=$('market-category'),category=select.value;
 const categories=[...new Set(model.market.map(x=>x.category).filter(x=>typeof x==='string'&&x))].sort();
 if(select.options.length!==categories.length+1){select.replaceChildren(new Option('All trading options',''));for(const name of categories)select.add(new Option(name,name));select.value=category;}
 const items=model.market.filter(i=>(!category||i.category===category)&&i.name.toLowerCase().includes(query)).sort((a,b)=>a.name.localeCompare(b.name));
 const visible=items.slice(0,marketLimit);
 for(const item of visible){
  const tr=el('tr','market-item');tr.setAttribute('role','row');
  marketCell(tr,'',item.name,'market-name');marketCell(tr,'',item.category||'Other','market-availability');
  marketCell(tr,'Base buy',typeof item.buy==='number'?formatPrice(item.buy):'Not sold','market-buy hub-amount'+(typeof item.buy==='number'?'':' no-price'));
  marketCell(tr,'Base sell',typeof item.sell==='number'?formatPrice(item.sell):'Not bought','market-sell hub-amount'+(typeof item.sell==='number'?'':' no-price'));
  body.appendChild(tr);
 }
 $('market-empty').hidden=items.length>0;$('market-empty').textContent=model.market.length?'No items match your filters.':'No configured prices are available right now.';
 $('market-count').textContent=fmtNumber(items.length)+' '+(items.length===1?'result':'results')+(items.length>visible.length?' · showing '+fmtNumber(visible.length):'');
 $('market-more').hidden=visible.length>=items.length;
}
for(const [id,event] of [['market-search','input'],['market-category','change']])$(id).addEventListener(event,()=>{marketLimit=60;renderMarket()});
$('market-more').addEventListener('click',()=>{marketLimit+=60;renderMarket()});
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
function lookupPlayer(raw){
 const name=raw.trim();
 if(!profilePattern.test(name)){notice('Use a Java username or the linked Bedrock name, including its leading dot.');return}
 const hash='players?name='+encodeURIComponent(name);
 if(location.hash.slice(1)===hash)renderProfileFromLink();else location.hash=hash;
}
function renderProfileFromLink(){
 if(sectionId()!=='players')return;
 const name=sectionParams().get('name');
 if(name&&profilePattern.test(name)){$('player-search').value=name;renderProfile(name)}
}
for(const [form,input] of [['player-form','player-search'],['quick-player-form','quick-player-search']])$(form).addEventListener('submit',event=>{event.preventDefault();lookupPlayer($(input).value)});
window.addEventListener('hashchange',renderProfileFromLink);renderProfileFromLink();
const publicFeatures=new Set(['leaderboards','market','players','reports','status','join']);
function renderFeed(listId,data,emptyText){
 const holder=$(listId);holder.replaceChildren();
 const events=listId==='events-list',items=data.filter(i=>i&&typeof i.title==='string'&&(!events||Number.isFinite(Date.parse(i.date))));
 if(!items.length){holder.appendChild(el('p','hub-inline-note',emptyText));return;}
 const sorted=[...items].sort((a,b)=>String(b.date||'').localeCompare(String(a.date||'')));
 for(const [index,item] of sorted.entries()){
  const article=el('article','feed-card'+(!events&&index===0?' feed-latest':''));
  const meta=el('div','feed-meta');meta.append(el('span','kind',!events&&index===0?'Latest verified update':item.category||'Community'));
  if(item.date){const time=el('time','',safeDate(item.date));time.dateTime=item.date;meta.append(time)}
  article.append(meta,el('h3','',item.title));
  if(item.description)article.append(el('p','',item.description));
  const changes=Array.isArray(item.changes)?item.changes.filter(x=>x&&typeof x.label==='string'):[];
  if(changes.length){
   const list=el('ul','feed-changes');
   for(const change of changes){const li=el('li','',change.label);if(publicFeatures.has(change.link)&&typeof change.linkLabel==='string'){const link=el('a','',change.linkLabel);link.href='#'+change.link;li.append(' ',link)}list.append(li)}
   article.append(list);
  }
  holder.append(article);
 }
}
function renderFeeds(){renderFeed('updates-list',model.updates,'No announcements have been published yet.');renderFeed('events-list',model.events,'No upcoming events are scheduled.')}

loadPublicFeeds();
})();
