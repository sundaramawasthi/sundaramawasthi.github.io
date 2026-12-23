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
  await open();
  await step('1-add', async () => { await type(/Your question/, 'Ghost test'); await btn('Add challenge').click(); await p.waitForTimeout(800); await btn(/Ghost test/).first().click(); });
  await step('2-ghost', async () => { await p.evaluate(fake); await btn('Speak').first().click(); await p.waitForTimeout(1300); console.log('DURING', await db()); });
  await step('3-settled', async () => { await p.waitForTimeout(4200); });
  await step('4-stop-midway', async () => { await btn('Stop').first().click(); await p.waitForTimeout(2500); console.log('STOPPED', await db()); });
  await step('5-leave-midway', async () => { await p.evaluate(fake); await btn('Speak').last().click(); await p.waitForTimeout(1300); await p.getByText('Read my book').first().click(); await p.waitForTimeout(2500); console.log('LEFT', await p.evaluate(()=>window.aborted), await db()); });
  await open();
  await step('6-reload', async () => { await btn(/Ghost test/).first().click(); });
  await b.close();
})();
