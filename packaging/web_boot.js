(() => {
  'use strict';
  const BUILD = '__BUILD__';
  const ASSETS = __ASSETS__;
  const CACHE = 'aion-offline-' + BUILD;
  const PACK_PATH = '/aion.pck';
  const locale = (navigator.language || 'en').toLowerCase().split(/[-_]/)[0];
  // A language chosen in Settings wins over the browser, as in the game itself
  // (GameText.overridden_language); the synchronous recovery copy holds it.
  function savedLanguage() {
    try {
      const config = window.AionStorage?.read?.() || '';
      const revision = Number((/^language_mode_revision=(\d+)/m.exec(config) || [])[1] || 0);
      if (revision < 2 || !/^language_override=true\s*$/m.test(config)) return '';
      return (/^language="(tr|en)"\s*$/m.exec(config) || [])[1] || '';
    } catch (_) { return ''; }
  }
  const lang = savedLanguage() || (locale === 'tr' ? 'tr' : 'en');
  document.documentElement.lang = lang;
  function localizeSplash() {
    const title = document.querySelector('.fragaria-loading-label');
    if (title) title.textContent = lang === 'tr' ? 'Yükleniyor…' : 'Loading…';
    document.getElementById('status-progress')?.setAttribute('aria-label', lang === 'tr' ? 'Yükleme' : 'Loading');
  }
  // The splash markup follows this script; label it before the first paint.
  if (document.readyState === 'loading') document.addEventListener?.('DOMContentLoaded', localizeSplash, {once:true});
  else localizeSplash();
  const words = {
    tr: ['Oyun indiriliyor…','Oyun hazırlanıyor…','Oyun dosyası tam yüklenemedi. Bağlantını kontrol edip yeniden deneyebilirsin.','Yeniden dene','Güncel sürümü aç'],
    en: ['Downloading the game…','Preparing the game…','The game file could not be loaded completely. Check your connection and try again.','Try again','Open current version']
  }[lang];
  const state = {phase:'waiting',attempts:0,error:''};
  function paintSegments(value) {
    const bar=document.querySelector('.fragaria-segments');
    if(!bar)return;
    bar.classList.toggle('indeterminate',value==null);
    [...bar.children].forEach((part,i)=>part.classList.toggle('filled',value!=null && i<Math.floor(Math.max(0,Math.min(1,value))*10)));
  }
  function stamp(phase, error = '') {
    state.phase = phase; state.error = error;
    if (['verifying','starting'].includes(phase)) {
      document.getElementById('status-progress')?.removeAttribute('value');
      paintSegments(null);
      const percent=document.getElementById('aion-loading-percent'); if(percent)percent.textContent='…';
    }
    document.documentElement.dataset.bootState = phase;
    document.documentElement.dataset.bootAttempts = String(state.attempts);
    if (error) document.documentElement.dataset.bootError = error;
  }
  function notice(text) {
    const node = document.getElementById('status-notice');
    localizeSplash();
    if (node) {node.textContent = text; node.style.display = 'block'; node.setAttribute('role','status');}
  }
  async function forgetBadPack(url) {
    if (!('caches' in window)) return;
    try {
      for (const key of await caches.keys()) {
        if (key.startsWith('aion-offline-') || key.startsWith('Aion Endless Run-sw-cache-')) {
          await (await caches.open(key)).delete(url, {ignoreSearch:true});
        }
      }
    } catch (_) {} // Storage restrictions must not block an online game.
  }
  async function rememberPack(url, buffer, expected) {
    if (!('caches' in window)) return;
    try {
      await (await caches.open(CACHE)).put(url, new Response(buffer, {headers:{
        'Content-Type':'application/octet-stream','Content-Length':String(expected.bytes),
        'X-Aion-Verified':expected.sha256
      }}));
    } catch (error) { console.info('Aion offline storage unavailable:',error.name); }
  }
  const EARLY_ENGINE_BYTES = 4 * 1024 * 1024;
  // splash=false: a pack fetched while the game runs; the game draws its own
  // progress, so the boot overlay and boot state are left alone.
  async function loadPack(url, expected, progress, trusted, splash = true, verifying = null) {
    let last;
    for (let attempt = 0; attempt < 3; attempt++) {
      if (splash) { state.attempts++; stamp('downloading'); notice(words[0]); }
      try {
        const response = await fetch(url, {cache:attempt ? 'reload':'default'});
        if (response.status !== 200 || /text\/html|application\/json/i.test(response.headers.get('Content-Type') || '')) {
          throw new Error('pack-response:'+response.status);
        }
        // A fixed-size buffer avoids accepting a successful but partial response.
        let buffer;
        if (response.body?.getReader) {
          const reader = response.body.getReader();
          const bytes = new Uint8Array(expected.bytes);
          let size = 0;
          try {
            while (true) {
              const part = await reader.read();
              if (part.done) break;
              if (size + part.value.byteLength > bytes.byteLength) throw new Error('pack-too-large');
              bytes.set(part.value,size); size += part.value.byteLength;
              if (size >= Math.min(EARLY_ENGINE_BYTES,expected.bytes) && bytes[0]===71 && bytes[1]===68 && bytes[2]===80 && bytes[3]===67) trusted?.();
              progress?.(size,expected.bytes);
              if (!splash) continue;
              paintSegments(size/expected.bytes);
              const output=document.getElementById('aion-loading-percent');
              if(output)output.textContent=Math.floor(size/expected.bytes*100)+'%';
            }
          } catch (error) { await reader.cancel().catch(() => {}); throw error; }
          if (size !== expected.bytes) throw new Error('pack-incomplete:'+size);
          buffer = bytes.buffer;
        } else { buffer = await response.arrayBuffer(); }
        if (splash) { stamp('verifying'); notice(words[1]); } else verifying?.();
        const header = new Uint8Array(buffer,0,Math.min(4,buffer.byteLength));
        if (buffer.byteLength !== expected.bytes || header.join(',') !== '71,68,80,67') throw new Error('pack-invalid-header-or-size');
        const hash = Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',buffer)),n=>n.toString(16).padStart(2,'0')).join('');
        if (hash !== expected.sha256) throw new Error('pack-integrity');
        await rememberPack(url,buffer,expected);
        return buffer;
      } catch (error) {
        last = error;
        console.warn('Aion pack retry',attempt+1,error.message);
        await forgetBadPack(url);
      }
    }
    throw last;
  }
  async function repairLatest() {
    try {
      const response = await fetch('./aion-latest.json?check='+Date.now(),{cache:'no-store'});
      if (!response.ok) return false;
      const latest = await response.json();
      if (!/^[a-f0-9]{16}$/.test(latest.build) || latest.build === BUILD || new URL(location.href).searchParams.has('aion-recovery')) return false;
      const url = new URL('./',location.href);
      url.searchParams.set('build',latest.build); url.searchParams.set('aion-recovery','1');
      stamp('recovering'); location.replace(url.href); return true;
    } catch (_) { return false; }
  }
  let handlingFailure = false;
  async function failure(error) {
    if (handlingFailure) return;
    if (state.phase === 'ready' || state.phase === 'recovering') return;
    handlingFailure = true;
    stamp('failed',String(error?.message || error));
    console.error('Aion startup:',state.error);
    if (await repairLatest()) return;
    const output=document.getElementById('aion-loading-percent'); if(output)output.textContent='';
    const overlay = document.getElementById('status');
    if (overlay) overlay.style.visibility = 'visible';
    const bar = document.getElementById('status-progress');
    if (bar) bar.style.display = 'none';
    notice(words[2]);
    const node = document.getElementById('status-notice');
    if (!node || document.getElementById('aion-retry')) return;
    for (const [id,label,fresh] of [['aion-retry',words[3],false],['aion-current',words[4],true]]) {
      const button = document.createElement('button'); button.id=id; button.textContent=label;
      Object.assign(button.style,{margin:'12px 6px',padding:'12px 18px',borderRadius:'0',border:'2px solid #edc88f',background:'#b65c77',color:'#fff1d5',font:'24px AionGame, AionPixel, monospace',cursor:'pointer'});
      button.onclick = () => {
        const url = new URL('./',location.href);
        if (!fresh) url.searchParams.set('build',BUILD);
        url.searchParams.set('retry',String(Date.now())); location.replace(url.href);
      };
      node.appendChild(button);
    }
  }
  async function start(engine, config, options) {
    const url = new URL(config.executable+'.pck',location.href).href;
    const expected = ASSETS[config.executable+'.pck'];
    // Fetch and compile the engine while the pack streams, but only once a 200
    // response has the GDPC signature and real bulk: HTML, partial and short
    // responses never start the engine. Engine.init is memoized, so startGame
    // reuses this promise and still reports any failure on its normal path.
    let engineStarted = false;
    const startEngine = () => { if (!engineStarted) { engineStarted = true; engine.init(config.executable).catch(() => {}); } };
    let pack = await loadPack(url,expected,options.onProgress,startEngine);
    const original = engine.preloadFile;
    // Network URL and virtual filesystem path are deliberately separate.
    // Always preload the verified bytes, never download the PCK a second time.
    engine.preloadFile = function(file,path) {
      return file === PACK_PATH ? original.call(this,pack,PACK_PATH) : original.call(this,file,path);
    };
    stamp('starting'); notice(words[1]);
    try {
      const result = await engine.startGame({...options,onProgress:()=>{},mainPack:PACK_PATH});
      gameEngine = engine;
      stamp('ready');
      const url = new URL(location.href); url.searchParams.delete('aion-recovery'); url.searchParams.delete('retry'); history.replaceState(null,'',url);
      window.dispatchEvent(new Event('aion-game-started'));
      return result;
    } finally { engine.preloadFile = original; pack = null; }
  }
  // Packs the game asks for later (RunnerDeferredArt): the same verified,
  // cached download as the main pack, written into the engine file system.
  const EXTRA = __EXTRA__;
  const extras = {};
  let gameEngine = null;
  function extra(name) {
    const item = extras[name];
    if (item) return {phase:item.phase,loaded:item.loaded,total:item.total,path:item.path,error:item.error};
    return {phase:EXTRA[name] ? 'idle' : 'failed',loaded:0,total:EXTRA[name]?.bytes || 0,path:'',error:''};
  }
  function loadExtra(name) {
    const spec = EXTRA[name];
    if (!spec || !gameEngine) return false;
    if (extras[name] && extras[name].phase !== 'failed') return true;
    const item = extras[name] = {phase:'downloading',loaded:0,total:spec.bytes,path:'/aion-'+name+'.pck',error:''};
    const mark = () => { document.documentElement.dataset['extra'+name[0].toUpperCase()+name.slice(1)] = item.phase; };
    mark();
    loadPack(new URL(spec.file,location.href).href,spec,size => { item.loaded = size; },null,false,() => { item.phase = 'verifying'; mark(); })
      .then(buffer => { gameEngine.copyToFS(item.path,buffer); item.loaded = item.total; item.phase = 'ready'; mark(); })
      .catch(error => { item.phase = 'failed'; item.error = String(error?.message || error); mark(); console.warn('Aion extra pack',name,item.error); });
    return true;
  }
  window.AION_BOOT = {start,failure,extra,loadExtra,get state(){return {...state};}};
  addEventListener('error',event => {
    if (state.phase !== 'ready' && ((event.target?.tagName === 'SCRIPT') || /Engine is not defined/.test(event.message || ''))) failure(new Error('engine-script-unavailable'));
  },true);
})();
