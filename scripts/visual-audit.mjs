import fs from 'fs';
import path from 'path';
import { chromium } from 'playwright';

const base = 'http://127.0.0.1:5179';
const outDir = 'D:/Temp/opencode/potkast-audit';
const hosts = JSON.parse(fs.readFileSync(path.join(outDir,'hosts.json'),'utf8'));
const pods = JSON.parse(fs.readFileSync(path.join(outDir,'podcasts.json'),'utf8'));
const shotHosts = path.join(outDir,'shots','hosts');
const shotPods = path.join(outDir,'shots','podcasts');
fs.mkdirSync(shotHosts,{recursive:true});
fs.mkdirSync(shotPods,{recursive:true});

const concurrency = Number(process.argv[2] || 4);
const only = process.argv[3] || 'all'; // all|hosts|podcasts

function isBadUrl(url=''){
  return /picsum|unsplash|placeholder|dummyimage|\/podcast-artwork\/.*\.svg/i.test(url);
}

async function auditPage(context, kind, id, urlPath) {
  const page = await context.newPage();
  const pageErrors = [];
  const badRequests = [];
  page.on('pageerror', err => pageErrors.push(String(err.message||err).slice(0,300)));
  page.on('requestfailed', req => {
    const u=req.url();
    const type=req.resourceType();
    if (['image','media','font','document','fetch','xhr'].includes(type)) badRequests.push({type,url:u.slice(0,500),failure:req.failure()?.errorText||''});
  });
  const result = {kind,id,url:urlPath,finalUrl:'',ok:false,title:'',h1:'',notFound:false,empty:false,brokenImages:[],suspiciousImages:[],allImages:0,visibleTextLen:0,errorCount:0,consoleErrors:[],screenshot:''};
  try {
    const resp = await page.goto(base + urlPath, {waitUntil:'domcontentloaded', timeout:45000});
    result.status = resp?.status() || 0;
    await page.waitForTimeout(1200); // allow client fetch/render
    await page.waitForLoadState('networkidle', {timeout:8000}).catch(()=>{});
    for (let i = 0; i < 12; i++) {
      const state = await page.evaluate(() => {
        const t = (document.body?.innerText || '').replace(/\s+/g, ' ').trim();
        const loading = !t || t === 'جارٍ فتح الصفحة...' || t === 'Loading...';
        const imgs = Array.from(document.images).filter((img) => {
          const r = img.getBoundingClientRect();
          const src = img.currentSrc || img.src || '';
          return r.width >= 60 && r.height >= 60 && !src.includes('/brand/sada-icon.svg') && !src.startsWith('data:');
        });
        const hasLoadedMain = imgs.some((img) => img.complete && img.naturalWidth > 0);
        const hasPending = imgs.some((img) => !img.complete);
        return { loading, hasLoadedMain, hasPending, imgCount: imgs.length };
      }).catch(() => ({ loading: false, hasLoadedMain: true, hasPending: false, imgCount: 0 }));
      if (!state.loading && state.hasLoadedMain && !state.hasPending) break;
      // if content rendered but no main image candidates appeared yet, keep waiting
      if (!state.loading && state.imgCount === 0 && i < 10) {
        await page.waitForTimeout(800);
        continue;
      }
      // if images exist but still loading, wait
      if (!state.loading && state.hasPending && i < 10) {
        await page.waitForTimeout(800);
        continue;
      }
      // last attempts: accept whatever rendered
      if (i >= 10) break;
      await page.waitForTimeout(800);
    }
    await page.waitForTimeout(500);
    result.finalUrl = page.url();
    result.title = await page.title();
    result.h1 = await page.evaluate(() => {
      const h = document.querySelector('h1');
      return (h?.textContent || '').trim().slice(0,200);
    });
    const bodyText = await page.evaluate(() => (document.body?.innerText || '').replace(/\s+/g,' ').trim());
    result.visibleTextLen = bodyText.length;
    result.notFound = !!await page.evaluate(() => Array.from(document.querySelectorAll('p,div,h1,h2,h3,button')).find(n => /^(لم يتم العثور على هذا المقدم|لم يتم العثور على هذا البودكاست|البودكاست غير موجود|غير موجود|Page not found)$/i.test((n.textContent||'').trim())));
    result.empty = bodyText.length < 60;
    const imgs = await page.evaluate(() => Array.from(document.images).map(img => ({
      src: img.currentSrc || img.src || '',
      alt: img.alt || '',
      complete: img.complete,
      naturalWidth: img.naturalWidth,
      naturalHeight: img.naturalHeight,
      w: img.getBoundingClientRect().width,
      h: img.getBoundingClientRect().height,
      loading: img.getAttribute('loading') || '',
    })));
    result.allImages = imgs.length;
    result.brokenImages = imgs.filter(img => img.src && !img.src.startsWith('data:') && (img.complete && img.naturalWidth === 0) || (img.w>30 && img.h>30 && img.naturalWidth===0 && img.complete)).map(img => ({src:img.src.slice(0,500), alt:img.alt.slice(0,120), w:img.w, h:img.h}));
    result.suspiciousImages = imgs.filter(img => isBadUrl(img.src)).map(img => img.src.slice(0,500));
    // de-dup
    result.brokenImages = [...new Map(result.brokenImages.map(x=>[x.src,x])).values()];
    result.suspiciousImages = [...new Set(result.suspiciousImages)];
    result.errorCount = pageErrors.length;
    result.consoleErrors = pageErrors.slice(0,5);
    result.badImageRequests = badRequests.filter(r=>r.type==='image').slice(0,10);
    const shot = path.join(kind==='host'?shotHosts:shotPods, `${String(id).replace(/[^a-zA-Z0-9-_]/g,'_')}.png`);
    await page.screenshot({path: shot, fullPage: false});
    result.screenshot = shot;
    // determine ok
    const hasMainImage = imgs.some(img => img.w>=60 && img.h>=60 && img.naturalWidth>0 && !img.src.startsWith('data:') && !img.src.includes('/brand/sada-icon.svg'));
    result.hasMainImage = hasMainImage;
    result.ok = result.status < 400 && !result.notFound && !result.empty && result.brokenImages.length===0 && result.suspiciousImages.length===0 && hasMainImage && result.h1.length>0;
    // special: host pages can redirect? mark
    result.redirected = result.finalUrl.replace(/\/$/,'') !== (base+urlPath).replace(/\/$/,'');
  } catch (e) {
    result.error = String(e.message||e).slice(0,500);
    try {
      const shot = path.join(kind==='host'?shotHosts:shotPods, `${String(id).replace(/[^a-zA-Z0-9-_]/g,'_')}.png`);
      await page.screenshot({path: shot, fullPage: false});
      result.screenshot = shot;
    } catch {}
  } finally {
    await page.close();
  }
  return result;
}

async function runPool(items, fn, n){
  const out=[]; let i=0; let done=0;
  async function worker(){
    while(i<items.length){
      const idx=i++; const item=items[idx];
      const r = await fn(item, idx);
      out[idx]=r; done++;
      if(done % 25 === 0 || done === items.length) console.log('progress', done, '/', items.length, 'bad_so_far=', out.filter(Boolean).filter(x=>!x.ok).length);
    }
  }
  await Promise.all(Array.from({length:Math.min(n, items.length)}, worker));
  return out;
}

const browser = await chromium.launch({headless:true});
const context = await browser.newContext({viewport:{width:1400,height:900}, locale:'ar-EG'});
// warmup
await context.newPage().then(async p=>{ await p.goto(base,{waitUntil:'domcontentloaded',timeout:45000}).catch(()=>{}); await p.waitForTimeout(2000); await p.close(); });

const results = [];
if (only==='all' || only==='hosts'){
  console.log('Auditing hosts', hosts.length);
  const hostResults = await runPool(hosts, (h)=>auditPage(context,'host',h.slug,`/hosts/${encodeURIComponent(h.slug)}`), concurrency);
  results.push(...hostResults);
  fs.writeFileSync(path.join(outDir,'host-audit.json'), JSON.stringify(hostResults,null,2));
}
if (only==='all' || only==='podcasts'){
  console.log('Auditing podcasts', pods.length);
  const podResults = await runPool(pods, (p)=>auditPage(context,'podcast',p.id,`/podcasts/${encodeURIComponent(p.id)}`), concurrency);
  results.push(...podResults);
  fs.writeFileSync(path.join(outDir,'podcast-audit.json'), JSON.stringify(podResults,null,2));
}

const bad = results.filter(r=>!r.ok);
const summary = {
  total: results.length,
  ok: results.length-bad.length,
  bad: bad.length,
  badByKind: {
    host: bad.filter(x=>x.kind==='host').length,
    podcast: bad.filter(x=>x.kind==='podcast').length,
  },
  notFound: bad.filter(x=>x.notFound).length,
  redirected: bad.filter(x=>x.redirected).length,
  brokenImages: bad.filter(x=>(x.brokenImages||[]).length>0).length,
  suspiciousImages: bad.filter(x=>(x.suspiciousImages||[]).length>0).length,
  empty: bad.filter(x=>x.empty).length,
  noMainImage: bad.filter(x=>x.hasMainImage===false).length,
};
fs.writeFileSync(path.join(outDir,'audit-summary.json'), JSON.stringify({summary,bad:bad.map(b=>({kind:b.kind,id:b.id,url:b.url,finalUrl:b.finalUrl,status:b.status,h1:b.h1,notFound:b.notFound,redirected:b.redirected,brokenImages:b.brokenImages,suspiciousImages:b.suspiciousImages,badImageRequests:b.badImageRequests,hasMainImage:b.hasMainImage,empty:b.empty,visibleTextLen:b.visibleTextLen,error:b.error,consoleErrors:b.consoleErrors,screenshot:b.screenshot}))},null,2));
console.log('SUMMARY', JSON.stringify(summary));
await context.close();
await browser.close();
