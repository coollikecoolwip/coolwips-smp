'use strict';
function openWatchLink() {
  const link=location.hash.slice(1);
  if(!/^[A-Za-z0-9_-]{43}$/.test(link)) return;
  const frame=document.createElement('iframe');
  frame.title='CoolWips video player';
  frame.referrerPolicy='no-referrer';
  frame.setAttribute('allow','fullscreen');
  frame.setAttribute('allowfullscreen','');
  frame.setAttribute('sandbox','allow-same-origin allow-scripts');
  frame.src='https://staff.coolwip.xyz/watch/embed#'+link;
  document.getElementById('watch').replaceChildren(frame);
}
openWatchLink();
window.addEventListener('hashchange',()=>location.reload());
