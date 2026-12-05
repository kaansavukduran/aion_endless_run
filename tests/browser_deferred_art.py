"""Endless-run art arrives in a deferred pack on the actual Web export.

The first download never requests it; opening the endless run downloads it
with visible progress, a failed download offers a working retry, and the
verified pack is then served from the offline cache, also with no network.
Serve nothing yourself: the test runs its own static server over --export.
"""
import argparse,http.server,json,re,shutil,threading,time
from pathlib import Path
from playwright.sync_api import sync_playwright
p=argparse.ArgumentParser();p.add_argument('--export',type=Path,default=Path('build/web'));p.add_argument('--evidence',type=Path,required=True);a=p.parse_args();a.evidence.mkdir(parents=True,exist_ok=True)
root=a.export.resolve();meta=json.loads((root/'build.json').read_text())
main_pack=next(n for n in meta['assets'] if n.endswith('.pck'));deferred=meta['deferred']['legacy'];deferred_name=deferred['file'];data=(root/deferred_name).read_bytes()
sheets=len(re.findall(r'"res://assets/[^"]+\.png"',(Path(__file__).resolve().parents[1]/'scripts/deferred_art.gd').read_text().split('const PATHS')[1].split(']')[0]))
faults=[];requests=[];console=[];results=[]
class Handler(http.server.SimpleHTTPRequestHandler):
 def __init__(self,*args,**kwargs):super().__init__(*args,directory=str(root),**kwargs)
 def log_message(self,*args):pass
 def end_headers(self):self.send_header('Cache-Control','no-cache');super().end_headers()
 def do_GET(self):
  path=self.path.split('?')[0].lstrip('/');requests.append(path)
  if path==deferred_name and faults:
   kind=faults.pop(0)
   if kind=='slow':
    self.send_response(200);self.send_header('Content-Type','application/octet-stream');self.send_header('Content-Length',str(len(data)));self.end_headers()
    for i in range(0,len(data),512*1024):self.wfile.write(data[i:i+512*1024]);self.wfile.flush();time.sleep(.04)
    return
   body,mime={'html':(b'<html>stale deployment</html>','text/html'),'short':(data[:4096],'application/octet-stream')}[kind]
   self.send_response(200);self.send_header('Content-Type',mime);self.send_header('Content-Length',str(len(body)));self.end_headers();self.wfile.write(body);return
  super().do_GET()
server=http.server.ThreadingHTTPServer(('127.0.0.1',0),Handler);threading.Thread(target=server.serve_forever,daemon=True).start();url='http://127.0.0.1:'+str(server.server_port)+'/'
def check(value,message):
 assert value,message
 results.append(message);print('PASS',message,flush=True)
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path=shutil.which('chromium'),args=['--no-sandbox','--enable-unsafe-swiftshader'])
 ctx=browser.new_context(viewport={'width':850,'height':390},has_touch=True,device_scale_factor=2,locale='en-US',is_mobile=True,service_workers='allow')
 page=ctx.new_page();page.on('console',lambda m:console.append(m.text))
 def ready():page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]',timeout=180000)
 def dataset():return page.locator('canvas').evaluate('c=>({...c.dataset})')
 def tap_control(key,value):
  page.wait_for_function("([k,v])=>JSON.parse(document.querySelector('canvas').dataset.ui||'[]').some(b=>b[k]===v)",arg=[key,value],timeout=60000)
  v=dataset();b=next(b for b in json.loads(v['ui']) if b[key]==value);t=json.loads(v['screenTransform']);r=page.locator('canvas').bounding_box();x=b['x']+b['w']/2;y=b['y']+b['h']/2
  page.touchscreen.tap(r['x']+(t[0]*x+t[2]*y+t[4])/float(v['rawWidth'])*r['width'],r['y']+(t[1]*x+t[3]*y+t[5])/float(v['rawHeight'])*r['height'])
 def deferred_requests():return requests.count(deferred_name)
 page.goto(url);ready();page.wait_for_timeout(5000)
 check(main_pack in requests and deferred_requests()==0,'Boot and the front menu download the main pack only (%d of %d bytes)'%(meta['assets'][main_pack]['bytes'],meta['assets'][main_pack]['bytes']+deferred['bytes']))
 check(dataset().get('runArt','').startswith('idle'),'The deferred pack is idle until the endless run opens')
 # Every attempt of the first try fails: the game shows a clean failure, never a dead end.
 faults[:]=['html','short','html']
 page.evaluate('aionQaEndless()')
 page.wait_for_selector('canvas[data-page="run_art"][data-run-art^="failed"]',timeout=60000)
 check(deferred_requests()==3 and dataset()['state']=='ready','Three rejected responses end in a failure page; the run does not start')
 page.screenshot(path=str(a.evidence/'deferred-failed.png'))
 faults[:]=['slow'];tap_control('name','RunArtRetry')
 page.wait_for_function("()=>{const s=document.querySelector('canvas').dataset.runArt||'';const n=parseInt(s.split(':')[1]);return s.startsWith('downloading:')&&n>0&&n<100}",timeout=60000)
 check(True,'Retry downloads again with a live byte-derived progress value: '+dataset()['runArt'])
 page.screenshot(path=str(a.evidence/'deferred-progress.png'))
 page.wait_for_selector('canvas[data-state="running"][data-page=""]',timeout=120000)
 check(dataset()['runArt'].startswith('ready'),'The verified pack is mounted and the pending endless run starts by itself')
 page.evaluate('aionQaDeferredSheets()');page.wait_for_selector('canvas[data-deferred-sheets]',timeout=120000)
 check(sheets>=50 and int(dataset()['deferredSheets'])==sheets,'All %d deferred sheets decode from the mounted pack: %s'%(sheets,dataset()['deferredSheets']))
 page.wait_for_timeout(2500);page.screenshot(path=str(a.evidence/'deferred-endless-run.png'))
 check(not [m for m in console if 'Deferred art read' in m or 'SCRIPT ERROR' in m],'No early deferred read and no script error in the console')
 # A later visit takes the pack from the offline cache, also with no network.
 page.evaluate('navigator.serviceWorker.ready.then(()=>true)');page.reload();ready()
 before=deferred_requests();page.evaluate('aionQaEndless()');page.wait_for_selector('canvas[data-state="running"]',timeout=120000)
 check(deferred_requests()==before,'A second visit mounts the cached pack without downloading it again')
 ctx.set_offline(True);page.reload();ready();page.evaluate('aionQaEndless()');page.wait_for_selector('canvas[data-state="running"]',timeout=120000)
 page.evaluate('aionQaDeferredSheets()');page.wait_for_function("n=>Number(document.querySelector('canvas').dataset.deferredSheets)===n",arg=sheets,timeout=120000)
 check(True,'Offline, the endless run starts with all deferred sheets from the cache')
 ctx.close();browser.close()
server.shutdown();(a.evidence/'deferred-results.json').write_text(json.dumps(results,indent=2)+'\n');print(len(results),'deferred art checks passed')
