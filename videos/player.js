'use strict';
(() => {
 function openWatchLink() {
  const mount=document.getElementById('watch');
  if(!mount) return;
  const link=location.hash.slice(1);
  const slug=location.pathname.match(/^\/videos\/([a-z0-9]+(?:-[a-z0-9]+)*)\/?$/)?.[1];
  const legacy=/^[A-Za-z0-9_-]{43}$/.test(link);
  if(!legacy&&(!slug||slug.length>120)) return;
  const frame=document.createElement('iframe');
  frame.title='CoolWips video player';
  frame.referrerPolicy='no-referrer';
  frame.setAttribute('allow','fullscreen');
  frame.setAttribute('allowfullscreen','');
  frame.setAttribute('sandbox','allow-same-origin allow-scripts');
  frame.src='https://staff.coolwip.xyz/watch/embed'+(legacy?'#'+link:'?video='+encodeURIComponent(slug));
  mount.replaceChildren(frame);
 }
 openWatchLink();
 window.addEventListener('hashchange',()=>location.reload());
})();
