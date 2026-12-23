const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  let p;
  const btn = n => p.getByRole('button', { name: n });
  const open = async (q='') => { const ctx = await b.newContext({ viewport: { width: 1200, height: 1500 } }); p = await ctx.newPage(); p.setDefaultTimeout(8000); p.on('pageerror', e => console.log('PAGEERROR', e.message)); p.on('console', m => /OTHER/.test(m.text()) && console.log(m.text())); await p.goto('http://localhost:8099/'+q); await p.waitForTimeout(7000); await p.evaluate(() => document.querySelector('flt-semantics-placeholder')?.click()); await p.waitForTimeout(1000); };
  const step = async (n, f) => { try { await f(); console.log('OK', n); } catch (e) { console.log('STEP FAILED', n, e.message.slice(0,300)); } await p.waitForTimeout(800); await p.screenshot({ path: `shots/${n}.png` }); };
  const db = async () => { const r = await fetch('http://localhost:8080/v1/projects/demo-test/databases/(default)/documents/autobiography', { headers: { Authorization: 'Bearer owner' } }); return JSON.stringify(((await r.json()).documents||[]).map(d => d.fields)); };
  const box = n => p.getByRole('textbox', { name: n }).first();
  const type = async (n, t) => { await box(n).click(); await p.waitForTimeout(400); await p.keyboard.type(t, { delay: 30 }); };
  // Pretend microphone: grows a sentence, finishes the first one, leaves the second one unfinished.
  const fake = () => { let n = 0; class F { start(){ n++; const ev=(t,f)=>{ const R={isFinal:f,length:1,item:()=>({transcript:t})}; this.onresult&&this.onresult({resultIndex:0,results:{length:1,item:()=>R}}); };
      if(n===1){ setTimeout(()=>ev('today I',false),400); setTimeout(()=>ev('today I studied',false),900); setTimeout(()=>{ev('today I studied trees',true); this.onend&&this.onend();},4000);}
      if(n===2){ setTimeout(()=>ev('and tomorrow',false),500);} } abort(){ window.aborted=(window.aborted||0)+1; } } window.SpeechRecognition=F; window.webkitSpeechRecognition=F; };
  const seed = async (id, f) => { const r = await fetch('http://localhost:8080/v1/projects/demo-test/databases/(default)/documents/autobiography/'+id, { method:'PATCH', headers:{Authorization:'Bearer owner','Content-Type':'application/json'}, body: JSON.stringify({fields:f}) }); if(!r.ok) console.log('SEED', await r.text()); };
  const S = v => ({stringValue:v}), N = v => ({integerValue:String(v)});
  await seed('meta', {title:S('My Life Book'), author:S('Sundram Awasthi'), preface:S('Sample preface. This page tells the reader why the book is being written.')});
  await seed('h1', {type:S('heading'), title:S('College and higher study'), order:N(0)});
  await seed('e1', {title:S('How will I clear my exams?'), area:S('Studies and exams'), head:S('h1'), order:N(1), answer:S('This is sample text. I will ==study one topic every day== and test myself. [[ask about unit 3]]\n> A sample quote goes here.\n> — Someone\nThen the story goes on.'), notes:{arrayValue:{values:[{mapValue:{fields:{t:N(Date.now()),text:S('Sample daily note.')}}}]}}});
  const fake = () => { class F { start(){ setTimeout(()=>{ const R={isFinal:false,length:1,item:()=>({transcript:'spoken on the full page'})}; this.onresult&&this.onresult({resultIndex:0,results:{length:1,item:()=>R}}); },400);} abort(){} } window.SpeechRecognition=F; window.webkitSpeechRecognition=F; };
  const size = async (w,h) => { await p.setViewportSize({width:w,height:h}); await p.waitForTimeout(700); };
  await open(); await size(1300, 850);
  await step('1-cover', async () => { await p.getByText('Read my book').first().click(); });
  await step('2-open', async () => { await btn('Next page').click(); });
  await step('3-contents-tap', async () => { await p.getByText('How will I clear my exams?').first().click(); });
  await step('4-full', async () => { await btn('Full screen').click(); await p.waitForTimeout(800); console.log('BROWSER FULL', await p.evaluate(()=>!!document.fullscreenElement)); });
  await step('5-word', async () => { await btn('Edit').first().click(); await p.waitForTimeout(1200); await p.keyboard.press('Control+End'); await p.keyboard.type(' Typed on the full page.', {delay:20}); await p.evaluate(fake); await btn('Speak').first().click(); await p.waitForTimeout(1200); });
  await step('6-done', async () => { await btn('Done').click(); await p.waitForTimeout(1500); console.log('DB', await db()); });
  await step('7-note', async () => { await btn(/Write today/).click(); await p.waitForTimeout(1200); await p.keyboard.type('A new daily note.', {delay:20}); await btn('Add note').click(); await p.waitForTimeout(1500); console.log('DB2', await db()); });
  await step('8-exit', async () => { await btn('Exit full screen').click(); await p.waitForTimeout(600); console.log('BROWSER FULL', await p.evaluate(()=>!!document.fullscreenElement)); });
  await open(); await size(390, 800);
  await step('9-phone-cover', async () => { await p.getByText('Read my book').first().click(); });
  await step('10-phone-page', async () => { for (let i=0;i<3;i++) { await btn('Next page').click(); await p.waitForTimeout(700); } });
  await step('11-phone-word', async () => { await btn('Edit').first().click(); await p.waitForTimeout(1200); });
  await b.close();
})();
