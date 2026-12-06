"""Ordinary controls and read-only observations of the actual Web export.

No campaign state setters, save injection, invulnerability or debug advance API.
"""
import argparse,json,math,time,os,re,shutil
from pathlib import Path
from playwright.sync_api import sync_playwright

p=argparse.ArgumentParser();p.add_argument('--url',required=True);p.add_argument('--evidence',type=Path,required=True);p.add_argument('--route',choices=['water','terrace','roots'],default='water');p.add_argument('--play-through',action='store_true');p.add_argument('--browser',choices=['chromium','firefox'],default='chromium');p.add_argument('--offline',action='store_true');p.add_argument('--expanded-rescue',action='store_true');p.add_argument('--rescue-only',action='store_true');p.add_argument('--record-video',action='store_true');p.add_argument('--profile',action='store_true');p.add_argument('--debug-port',type=int);p.add_argument('--headed',action='store_true');p.add_argument('--angle-gl',action='store_true');p.add_argument('--steering-file',type=Path);p.add_argument('--combat-controls',action='store_true');p.add_argument('--rhythm',action='store_true')
p.add_argument('--hero',choices=['aion','sheep','rabbit','eren','armadillo','frog'],default='aion')
p.add_argument('--max-seconds',type=float,default=1000)
p.add_argument('--play-only',action='store_true',help='Skip the independently checked input smoke probes; still enter and play the mission through normal UI.')
p.add_argument('--retry-profile',action='store_true',help='Measure five genuine new runs started from Pause.')
p.add_argument('--warm-launch',action='store_true',help='Measure a second launch after the service worker has cached the actual PCK.')
p.add_argument('--special-probe',action='store_true',help='Use the selected new hero skill through ordinary keys before the full mission, without injecting a target.')
p.add_argument('--observe-terrain', action='store_true', help='Capture actual supported feet on the Mission 1 terrain profiles during a complete route.')
p.add_argument('--observe-shooters', nargs='?', const='both', choices=['both','lantern_scout','cap_lobber'], help='Reach and observe one or both Shore shooters through ordinary player controls.')
p.add_argument('--sprint-open', action='store_true', help='Use the ordinary sprint key on clear stretches during a complete route.')
p.add_argument('--pause-crouch-probe',action='store_true',help='Observe the real crouched gun pose across Pause and Resume, using ordinary keys and pointer aim.')
a=p.parse_args();a.evidence.mkdir(parents=True,exist_ok=True)
checks=[];errors=[];console=[]
def check(condition,message):
    if not condition and 'capture_failure' in globals():capture_failure(message)
    assert condition,message
    checks.append(message);print('PASS',message,flush=True)

def chromium_touch_input(browser, context, page):
    """Send native multitouch without blocking forever on a renderer's input ACK."""
    page_session = context.new_cdp_session(page)
    target = page_session.send('Target.getTargetInfo')['targetInfo']['targetId']
    page_session.detach()
    transport = browser.new_browser_cdp_session()
    # Forward without awaiting Input.dispatchTouchEvent itself. Chrome delivers
    # the renderer's separate completion (or error) as a Target event.
    session = transport.send('Target.attachToTarget', {'targetId': target, 'flatten': False})['sessionId']
    replies = {}
    serial = 0

    def receive(packet):
        if packet['sessionId'] == session:
            reply = json.loads(packet['message'])
            if 'id' in reply:
                replies[reply['id']] = reply

    transport.on('Target.receivedMessageFromTarget', receive)

    def touch(kind, points):
        nonlocal serial
        serial += 1
        packet = {'id': serial, 'method': 'Input.dispatchTouchEvent', 'params': {
            'type': kind, 'touchPoints': [{'id': i, 'x': x, 'y': y} for i, x, y in points]}}
        transport.send('Target.sendMessageToTarget', {'sessionId': session, 'message': json.dumps(packet)})
        deadline = time.monotonic() + 10
        while serial not in replies:
            if time.monotonic() >= deadline:
                error = TimeoutError(f'Chromium did not acknowledge {kind} packet {serial} within 10 seconds')
                capture_failure(error)
                raise error
            page.wait_for_timeout(25)
        response = replies.pop(serial)
        if 'error' in response:
            error = RuntimeError(f'Chromium rejected {kind} packet {serial}: {response["error"]}')
            capture_failure(error)
            raise error

    return touch

with sync_playwright() as pw:
    if a.browser=='firefox':
        browser=pw.firefox.launch(headless=False,env=dict(os.environ,MOZ_DISABLE_CONTENT_SANDBOX='1',LIBGL_ALWAYS_SOFTWARE='1'),firefox_user_prefs={'webgl.force-enabled':True,'dom.w3c_touch_events.enabled':1})
    else:
        browser=pw.chromium.launch(executable_path=shutil.which('chromium'),headless=not a.headed,args=['--no-sandbox','--enable-unsafe-swiftshader']+(['--remote-debugging-port='+str(a.debug_port)] if a.debug_port else [])+(['--use-angle=gl'] if a.angle_gl else []))
    context=browser.new_context(viewport={'width':1280,'height':720},locale='tr-TR',has_touch=True,**({'record_video_dir':str(a.evidence/'video'),'record_video_size':{'width':1280,'height':720}} if a.record_video else {}))
    context.add_init_script("""(() => {
      const pad={id:'Xbox Controller (QA virtual input)',index:0,connected:false,
        mapping:'standard',timestamp:0,axes:[0,0,0,0],
        buttons:Array.from({length:17},()=>({pressed:false,touched:false,value:0}))};
      Object.defineProperty(navigator,'getGamepads',{value:()=>pad.connected?[pad]:[]});
      window.qaPad=pad;
      window.qaPadConnect=value=>{
        pad.connected=value;
        const event=new Event(value?'gamepadconnected':'gamepaddisconnected');
        Object.defineProperty(event,'gamepad',{value:pad});
        window.dispatchEvent(event);
      };
      window.qaPadButton=(i,value)=>{
        pad.buttons[i]={pressed:value,touched:value,value:value?1:0};
        pad.timestamp=performance.now();
      };
    })();""")
    if a.profile:
        context.add_init_script("""(() => {
          window.qaMetrics={raf:[],samples:[],longtasks:[],supported:PerformanceObserver.supportedEntryTypes||[]};
          let previous=performance.now();
          function frame(t){qaMetrics.raf.push([t,t-previous]);previous=t;requestAnimationFrame(frame)}
          requestAnimationFrame(frame);
          if(qaMetrics.supported.includes('longtask'))new PerformanceObserver(list=>{
            for(const e of list.getEntries())qaMetrics.longtasks.push({start:e.startTime,duration:e.duration});
          }).observe({type:'longtask',buffered:true});
          setInterval(()=>{
            const value=document.querySelector('canvas')?.dataset.campaign;
            if(!value)return;
            const d=JSON.parse(value);
            qaMetrics.samples.push({wall:performance.now(),section:d.section,state:d.state,menu:d.menu,
              presentation:d.presentation||d.presentation_stage||'',travel:!!d.travel_active,
              process:d.engine_process_frames,physics:d.engine_physics_frames,
              process_seconds:d.engine_process_seconds,physics_seconds:d.engine_physics_seconds,
              native_memory:d.native_memory,nodes:d.node_count,boss_hp:d.boss_hp});
          },100);
        })();""")
    page=context.new_page();page.on('pageerror',lambda e:errors.append(str(e)))
    def message(m):
        console.append({'time':time.monotonic(),'type':m.type,'text':m.text})
        if 'ERROR:' in m.text or 'SCRIPT ERROR' in m.text:errors.append(m.text)
    page.on('console',message)
    navigation_start=time.monotonic()
    try:
        page.goto(a.url,timeout=120000);page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]',timeout=120000)
    except Exception as error:
        (a.evidence/'failure.json').write_text(json.dumps({'stage':'boot','url':a.url,'error':str(error),'console_errors':errors,'console':console},indent=2)+'\n')
        page.screenshot(path=str(a.evidence/'failure.png'))
        raise
    launch_seconds=time.monotonic()-navigation_start
    cached_launch_seconds=None
    if a.warm_launch:
        page.wait_for_function("async()=>{const m=await fetch('build.json').then(r=>r.json());const p=Object.keys(m.assets).find(n=>n.endsWith('.pck'));return !!(await caches.match(new URL(p,location.href).href))}",timeout=120000)
        second_start=time.monotonic();page.reload(timeout=120000)
        page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]',timeout=120000)
        cached_launch_seconds=time.monotonic()-second_start
    canvas=page.locator('canvas')
    browser_info={'engine':a.browser,'version':browser.version,'user_agent':page.evaluate('navigator.userAgent'),'platform':page.evaluate('navigator.platform')}
    def front_buttons():
        return json.loads(canvas.get_attribute('data-ui') or '[]')
    def front_tap(name):
        page.wait_for_selector('canvas[data-ui-ready="true"]')
        initial=canvas.evaluate('c=>({...c.dataset})')
        item=next(b for b in json.loads(initial['ui']) if b['name']==name)
        tr=json.loads(initial['screenTransform']);rect=canvas.bounding_box()
        xx,yy=item['x']+item['w']/2,item['y']+item['h']/2
        page.touchscreen.tap(rect['x']+(tr[0]*xx+tr[2]*yy+tr[4])/float(initial['rawWidth'])*rect['width'],rect['y']+(tr[1]*xx+tr[3]*yy+tr[5])/float(initial['rawHeight'])*rect['height'])
        page.wait_for_timeout(160)
    def enter_campaign(semantic=False,resume=False):
        def select(name):
            if semantic:
                label=next(b['text'] for b in front_buttons() if b['name']==name)
                name_matches=label if name!='ContinueCampaign' else re.compile('^'+re.escape(label)+'(?: · |$)')
                page.get_by_role('button',name=name_matches,exact=isinstance(name_matches,str)).press('Enter')
            else:
                front_tap(name)
        if resume:
            select('ContinueCampaign')
        else:
            if canvas.get_attribute('data-page') != 'characters':
                select('ChooseHero')
            page.wait_for_selector('canvas[data-page="characters"][data-ui-ready="true"]')
            front_tap('Select_'+a.hero)
            page.wait_for_selector('canvas[data-character="'+a.hero+'"][data-ui-ready="true"]')
            check(canvas.get_attribute('data-character')==a.hero,'Actual portrait selects the requested hero: '+a.hero)
            select('ConfirmHero')
        page.wait_for_function('document.querySelector("canvas").hasAttribute("data-campaign")',timeout=45000)
        if not resume:
            page.wait_for_function("""() => {
                const d = JSON.parse(document.querySelector('canvas').dataset.campaign);
                return d.section === 'workshop' && d.ui_ready && d.buttons.WorkshopGo;
            }""", timeout=15000)
            button('WorkshopGo')
            if data()['menu']=='confirm_restart':
                button('CampaignConfirmRestart')
            page.wait_for_function("JSON.parse(document.querySelector('canvas').dataset.campaign).section === 'shore'", timeout=15000)
    last_observation={}
    def data():
        observed=canvas.get_attribute('data-campaign')
        if not observed:return last_observation.copy()
        current=json.loads(observed)
        last_observation.clear();last_observation.update(current)
        return current
    import sys
    default_hook=sys.excepthook
    def save_profile():
        if not a.profile:return
        metrics=page.evaluate('window.qaMetrics')
        metrics['launch_seconds']=launch_seconds
        metrics['cached_launch_seconds']=cached_launch_seconds
        metrics['browser']=browser_info
        metrics['build']=page.evaluate("fetch('build.json').then(r=>r.json())")
        metrics['scope']='Local/browser-emulated environment. Engine counters are sampled at 10Hz; rAF measures browser scheduling, not engine FPS. Monitor durations, if present, are 10Hz observations, not a trace of every engine frame.'
        groups={}
        for sample_index,sample in enumerate(metrics['samples']):
            sample['sample_index']=sample_index
            label=sample['section']+(' / transition' if sample['travel'] else (' / '+sample['menu'] if sample['menu'] else ' / '+sample['state']))
            groups.setdefault(label,[]).append(sample)
        summary={}
        for label,samples in groups.items():
            # Exclude a return to the same section/menu after another state,
            # but retain genuine long stalls between adjacent observations.
            pairs=[(first,last) for first,last in zip(samples,samples[1:]) if last['sample_index']==first['sample_index']+1 and last['wall']>first['wall']]
            seconds=sum((last['wall']-first['wall'])/1000 for first,last in pairs)
            native_peak=max(s.get('native_memory',0) for s in samples)
            row={'observations':len(samples),'seconds':seconds,'max_observation_gap_ms':max((last['wall']-first['wall'] for first,last in pairs),default=None),'native_memory_peak':native_peak or None,'nodes_peak':max(s.get('nodes',0) for s in samples)}
            if seconds:
                row.update({'engine_process_hz':sum(last['process']-first['process'] for first,last in pairs)/seconds,'engine_physics_hz':sum(last['physics']-first['physics'] for first,last in pairs)/seconds})
            for key in ['process_seconds','physics_seconds']:
                values=sorted(s[key]*1000 for s in samples if isinstance(s.get(key),(float,int)))
                if values:row[key.replace('_seconds','_monitor_ms')]={'median':values[len(values)//2],'p95':values[math.ceil(len(values)*.95)-1],'max':values[-1]}
            summary[label]=row
        metrics['engine_summary']=summary
        (a.evidence/'performance-session.json').write_text(json.dumps(metrics,indent=2)+'\n')
    def capture_failure(error):
        destination=a.evidence/'failure.json'
        if destination.exists():return
        try:current=data();source='live-before-context-close'
        except Exception:current=last_observation.copy();source='last-successful-read'
        destination.write_text(json.dumps({'error':str(error),'state':current,'state_source':source,'console_errors':errors},indent=2)+'\n')
        try:save_profile()
        except Exception:pass
        try:page.screenshot(path=str(a.evidence/'failure.png'),timeout=5000)
        except Exception:pass
    def failure_hook(kind,value,tb):
        capture_failure(value)
        default_hook(kind,value,tb)
    sys.excepthook=failure_hook
    original_wait=page.wait_for_function
    def observed_wait(*arguments,**keywords):
        try:return original_wait(*arguments,**keywords)
        except Exception as error:
            capture_failure(error)
            raise
    page.wait_for_function=observed_wait
    def xy(x,y):
        d=data();r=canvas.bounding_box();tr=d['transform'];raw=d.get('raw',[d['view'][0]*tr[0],d['view'][1]*tr[0]])
        return r['x']+(x*tr[0]+tr[1])/raw[0]*r['width'],r['y']+(y*tr[0]+tr[2])/raw[1]*r['height']
    def button(name=None,text=None,expect_menu=None):
        page.wait_for_function('([name,text,expected])=>{const s=document.querySelector("canvas").dataset.campaign;if(!s)return false;const d=JSON.parse(s);return (expected && d.menu!==expected) || (d.ui_ready && Object.entries(d.buttons).some(([k,v])=>name ? k===name : v[4]===text))}',arg=[name,text,expect_menu],timeout=10000)
        if name:
            try:page.wait_for_function('([name,expected])=>{const c=document.querySelector("canvas"),d=c.dataset.campaign&&JSON.parse(c.dataset.campaign);return d && (d.buttons[name] || (expected && d.menu!==expected))}',arg=[name,expect_menu],timeout=10000)
            except Exception:
                (a.evidence/'button-failure.json').write_text(json.dumps({'wanted':name,'state':data(),'errors':errors},indent=2)+'\n');page.screenshot(path=str(a.evidence/'button-failure.png'));raise
        if expect_menu and data()['menu']!=expect_menu:return False
        d=data();generation=d.get('ui_generation',0);key=next(k for k,v in d['buttons'].items() if (k==name if name else v[4]==text));v=d['buttons'][key];page.touchscreen.tap(*xy(v[0]+v[2]/2,v[1]+v[3]/2))
        page.wait_for_function('(old)=>{const s=document.querySelector("canvas").dataset.campaign;if(!s)return true;const d=JSON.parse(s);return d.ui_generation!==old && d.ui_ready}',arg=generation,timeout=10000)
        page.wait_for_timeout(120)
    def restart_mission():
        # This is intentionally a new run for isolated input probes.
        for _ in range(5):
            state = page.wait_for_function("""()=>{const d=JSON.parse(document.querySelector('canvas').dataset.campaign);
                return d.ui_ready && !d.presentation && ['playing','paused','continue_offer','dead'].includes(d.state) && d.state
            }""",timeout=30000).json_value()
            if state in ('paused','dead'):
                break
            if state=='continue_offer':
                page.wait_for_function("JSON.parse(document.querySelector('canvas').dataset.campaign).menu==='dead'",timeout=30000)
                break
            canvas.focus();page.keyboard.press('Escape')
            # An enemy can hit between the playing sample and the key event.
            page.wait_for_timeout(200)
        assert data()['menu'] in ('paused','dead'), data()['state']
        button('CampaignRestart')
        if data()['menu']=='confirm_restart':
            button('CampaignConfirmRestart')
        page.wait_for_function("""()=>{const d=JSON.parse(document.querySelector('canvas').dataset.campaign);
            return d.state==='playing' && !d.presentation && !d.menu && d.hp===1 && d.section==='shore' && d.attempts===3
        }""",timeout=15000)
        canvas.focus()
    def fit():
        d=data()
        for name,b in d['buttons'].items():check(b[0]>=0 and b[1]>=0 and b[0]+b[2]<=d['view'][0]+1 and b[1]+b[3]<=d['view'][1]+1,'Visible reachable menu action: '+name)
    enter_campaign()
    fit();page.screenshot(path=str(a.evidence/'mission-entry.png'))
    # The authored Mission Start is a real, non-damaging presentation. Allow
    # it to finish naturally rather than treating its story state as a failure.
    page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.state==="playing" && !(d.presentation || d.presentation_stage)}',timeout=15000)
    canvas.focus();page.wait_for_timeout(200)
    check(data()['state']=='playing','Main menu → Arcade → mission → play through normal buttons')
    if a.special_probe:
        check(a.hero in ['armadillo','frog'],'The special probe is scoped to the two new heroes')
        stock=data()['grenades'];shot_count=data()['shots'];special_samples=[];special_seen=False
        if a.hero=='armadillo':
            page.keyboard.down('s')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).crouching',timeout=10000)
            check(not data().get('hero_skill',{}).get('phase'),'Crouching alone never starts Armadillo attack')
        page.keyboard.press('e');special_start=time.monotonic()
        while time.monotonic()-special_start<15:
            current=data();special_samples.append(current)
            phase=current.get('hero_skill',{}).get('phase','')
            special_seen=special_seen or bool(phase)
            if special_seen and not phase:break
            page.wait_for_timeout(40)
        if a.hero=='armadillo':page.keyboard.up('s')
        phases=[s.get('hero_skill',{}).get('phase','') for s in special_samples]
        (a.evidence/'normal-entry-special.json').write_text(json.dumps({'hero':a.hero,'input':'S+E' if a.hero=='armadillo' else 'E','scope':'Ordinary mission-entry activation and completion; no target was injected and damage is not inferred.','samples':special_samples},indent=2)+'\n')
        check(('roll' if a.hero=='armadillo' else 'extend') in phases and 'recover' in phases,'The real selected hero skill reaches its active phase and subsequent recovery')
        check(special_seen and not data().get('hero_skill',{}).get('phase'),'The ordinary skill finishes and restores normal play before traversal')
        check(data()['grenades']==stock and data()['shots']==shot_count,'Contextual E skill does not consume a grenade or invent a gunshot')
    if a.retry_profile:
        retry_metrics=[]
        retry_cdp=context.new_cdp_session(page) if a.browser=='chromium' else None
        for attempt in range(5):
            start=time.monotonic();restart_mission();after=data()
            check(after['character']==a.hero and after['section']=='shore' and after['attempts']==3,'Explicit restart opens a new run for the selected hero: '+str(attempt+1))
            check(not after['awarded'] and not after['taken'],'New run starts with empty reward claims: '+str(attempt+1))
            retry_metrics.append({'attempt':attempt+1,'seconds':time.monotonic()-start,'nodes':after.get('node_count'),'heap':retry_cdp.send('Runtime.getHeapUsage') if retry_cdp else None})
            (a.evidence/'five-new-runs.json').write_text(json.dumps(retry_metrics,indent=2)+'\n')
    if a.pause_crouch_probe:
        canvas.focus();page.keyboard.down('s');page.mouse.move(*xy(data()['view'][0]*.78,data()['view'][1]*.28))
        page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.crouching && d.pose.body_action==="crouch_fire" && d.pose.gun_visible && d.aim[1]<-.1}',timeout=10000)
        page.wait_for_timeout(400) # Let the real eight-angle sweep reach its pointer target before freezing it.
        before=data();page.screenshot(path=str(a.evidence/'crouched-gun-before-pause.png'))
        page.keyboard.press('Escape')
        page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.menu==="paused" && d.pose.body_action==="crouch_fire" && d.pose.gun_visible}',timeout=10000)
        page.keyboard.up('s');page.wait_for_timeout(350);paused=data()
        frozen_fields=['source','row','frame','body_action','body_mirror','rendered_muzzle']
        check(paused['crouching'] and all(paused['pose'][k]==before['pose'][k] for k in frozen_fields),'Pause preserves the actual crouched gun source/cel/mirror and visible barrel')
        check(paused['aim']==before['aim'],'Pause preserves the visible diagonal gun aim')
        page.screenshot(path=str(a.evidence/'crouched-gun-paused.png'));page.wait_for_timeout(350);still=data()
        check(still['time']==paused['time'] and all(still['pose'][k]==paused['pose'][k] for k in frozen_fields),'The paused crouched gun remains frozen across further rendered frames')
        page.keyboard.press('Escape')
        page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.menu==="" && d.state==="playing" && !d.crouching && Math.abs(d.velocity[0])<1}',timeout=10000)
        resumed=data();page.wait_for_timeout(200);after=data()
        check(not after['crouching'] and abs(after['player'][0]-resumed['player'][0])<1,'Resume clears the released crouch without restoring a held direction')
        (a.evidence/'pause-crouch.json').write_text(json.dumps({'scope':'Real keyboard crouch and diagonal pointer aim → Pause → physical key release → Resume. Gun pose only; grenade and tongue pause are separately covered by native scene tests.','before':before,'paused':paused,'still':still,'resumed':resumed,'after':after},indent=2)+'\n')
        # A real background touch returns from persistent pointer aiming to
        # movement aiming before the independent keyboard-direction smoke.
        page.touchscreen.tap(*xy(after['view'][0]*.5,after['view'][1]*.35))
    if not a.play_only:
        # Test both turns on the safe stretch behind the fresh Shore spawn.
        # Walking right first can deliver the next keydown during a real death,
        # when the game correctly discards movement through the respawn.
        restart_mission()
        for key, direction, distance in [('a', -1, 35), ('d', 1, 80)]:
            start = data()
            page.keyboard.down(key)
            try:
                sample = page.wait_for_function("""([x, heading, distance, losses]) => {
                    const d = JSON.parse(document.querySelector("canvas").dataset.campaign);
                    if (d.state !== 'playing' || d.losses !== losses) return {interrupted: d.state, losses: d.losses};
                    return d.keyboard_movement[heading < 0 ? 0 : 1] && d.velocity[0]*heading > 0 &&
                        d.facing === heading && (d.player[0]-x)*heading >= distance &&
                        {x: d.player[0], facing: d.facing};
                }""", arg=[start['player'][0],direction,distance,start['losses']],timeout=10000).json_value()
            finally:
                page.keyboard.up(key)
            check('interrupted' not in sample, f'{key.upper()} moves and faces {"left" if direction<0 else "right"} within the same life: {sample}')
            page.wait_for_function("""() => {
                const d=JSON.parse(document.querySelector("canvas").dataset.campaign);
                return !d.keyboard_movement.some(Boolean) && Math.abs(d.velocity[0])<1;
            }""",timeout=5000)
        restart_mission()
        page.keyboard.down('f');page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).shots>=2',timeout=10000);page.keyboard.up('f');check(data()['shots']>=2,'Held fire produces real, spaced gunshots')
        restart_mission()
        check(data()['section']=='shore' and data()['attempts']==3,'A new run prepares the independent grenade-input probes')
        canvas.focus()
        count=data()['grenades'];page.keyboard.press('g')
        page.wait_for_function('count=>JSON.parse(document.querySelector("canvas").dataset.campaign).grenades===count-1',arg=count,timeout=10000)
        grenade_released_at=data()['time']
        check(data()['grenades']==count-1,'G releases exactly one energy grenade and spends one unit')
        before=data();r=before['actions']['attack'];page.touchscreen.tap(*xy(r[0]+r[2]/2,r[1]+r[3]/2))
        page.wait_for_function('(shots)=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.shots>shots || d.melee>0}',arg=before['shots'],timeout=10000)
        check(True,'Actual right Fire touch reaches a gunshot or contextual close strike')
        # Cooldown starts on real release, not on the G press. Software rendering
        # can advance far less than 600 ms of simulation during 600 ms wall time.
        page.wait_for_function('release=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.state==="playing" && d.hp>0 && d.time>=release+.55 && !d.grenade_throw.phase && d.melee<=0 && d.invulnerable<=0 && d.pose.rescue_at_draw<=0}',arg=grenade_released_at,timeout=10000)
        before=data();(a.evidence/'second-grenade-precondition.json').write_text(json.dumps({'first_observed_release_time':grenade_released_at,'eligible_after_release_plus_sim_seconds':.55,'state':before},indent=2)+'\n');r=before['actions']['grenade'];page.touchscreen.tap(*xy(r[0]+r[2]/2,r[1]+r[3]/2))
        page.wait_for_function('(count)=>JSON.parse(document.querySelector("canvas").dataset.campaign).grenades===count-1',arg=before['grenades'],timeout=10000)
        check(True,'Actual right Grenade touch spends one bomb without a second underlying command')
        page.keyboard.press('Escape');page.wait_for_timeout(200);frozen=data();page.wait_for_timeout(350);check(data()['time']==frozen['time'],'Pause freezes the active mission')
        page.set_viewport_size({'width':393,'height':873});page.wait_for_timeout(700);fit();check(data()['section']==frozen['section'] and data()['score']==frozen['score'],'Portrait rotation preserves checkpoint and score');page.screenshot(path=str(a.evidence/'portrait-paused.png'))
        button(text='Devam et');page.wait_for_timeout(200);d=data();check({'jump','attack','grenade'} <= d['actions'].keys() and 'stick' in d,'Fixed left stick and core right actions exist')
        for name,r in d['actions'].items():check(r[0]>=0 and r[1]>=0 and r[0]+r[2]<=d['view'][0] and r[1]+r[3]<=d['view'][1],'Touch target is inside portrait viewport: '+name)
        if a.browser=='chromium':
            touch=chromium_touch_input(browser,context,page)
            s=d['stick'];jx,jy=xy(s[0]+s[2]*.84,s[1]+s[3]*.5);j=d['actions']['jump'];bx,by=xy(j[0]+j[2]/2,j[1]+j[3]/2)
            x0=d['player'][0];touch('touchStart',[(1,jx,jy)]);page.wait_for_timeout(250);touch('touchStart',[(1,jx,jy),(2,bx,by)]);page.wait_for_function('(x)=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.player[0]>x+35 && d.player[1]<-15}',arg=x0,timeout=10000);check(data()['player'][0]>x0+35 and data()['player'][1]<-15,'Real multitouch moves and jumps simultaneously');touch('touchCancel',[]);page.wait_for_function('Math.abs(JSON.parse(document.querySelector("canvas").dataset.campaign).velocity[0])<1',timeout=10000);x0=data()['player'][0];page.wait_for_timeout(250);check(abs(data()['player'][0]-x0)<1,'Touch cancellation releases the joystick without a stuck direction')
        else:
            r=d['actions']['jump'];page.touchscreen.tap(*xy(r[0]+r[2]/2,r[1]+r[3]/2));page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).player[1]<-10',timeout=10000);check(True,'Firefox actual touch reaches the same jump action; CDP multitouch is Chromium-only')
        page.set_viewport_size({'width':1280,'height':720});page.wait_for_timeout(700);page.screenshot(path=str(a.evidence/'landscape-playing.png'));canvas.focus()
        if a.combat_controls:
            restart_mission()
            check(data()['section']=='shore' and data()['attempts']==3,'A new run prepares the independent combat-control probes')
            canvas.focus();page.keyboard.down('d')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).velocity[0]>200')
            normal=data()['velocity'][0];page.keyboard.down('Shift')
            page.wait_for_function('v=>JSON.parse(document.querySelector("canvas").dataset.campaign).velocity[0]>v*1.5',arg=normal)
            check(True,'Actual Shift key increases current hero running speed')
            page.keyboard.up('Shift');page.keyboard.up('d')
            page.wait_for_function('Math.abs(JSON.parse(document.querySelector("canvas").dataset.campaign).velocity[0])<1')
            before=data()['grenades'];page.mouse.click(850,260,button='right')
            page.wait_for_function('n=>JSON.parse(document.querySelector("canvas").dataset.campaign).grenades===n-1',arg=before)
            check(True,'Actual right mouse click throws one grenade')
            # A high-angle sweep prevents the close-range attack from taking
            # over the Fire input. Start a separate ordinary run so this aim
            # check is independent of the preceding grenade and its enemies.
            restart_mission()
            canvas.focus();page.keyboard.down('w');page.keyboard.down('d')
            page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.state==="playing" && Math.abs(d.aim[0]-.707)<.025 && Math.abs(d.aim[1]+.707)<.025}',timeout=10000)
            before_shots=data()['shots'];page.keyboard.down('f')
            page.wait_for_function('n=>JSON.parse(document.querySelector("canvas").dataset.campaign).shots>n',arg=before_shots,timeout=10000)
            page.evaluate("""()=>{
                const canvas=document.querySelector('canvas');
                window.sweepPackets=[];
                window.sweepStart=JSON.parse(canvas.dataset.campaign).shots;
                window.sweepObserver=new MutationObserver(()=>{
                    const d=JSON.parse(canvas.dataset.campaign);
                    sweepPackets.push({aim:d.aim,shots:d.shots,projectiles:d.hero_projectiles,grounded:d.grounded});
                });
                sweepObserver.observe(canvas,{attributes:true,attributeFilter:['data-campaign']});
            }""")
            page.keyboard.down('Space');page.keyboard.up('d');page.keyboard.up('Space')
            # This isolated run previously fired only at the settled diagonal.
            # Test the next shot's actual velocity even if a slow renderer
            # delivers the telemetry packet after more than 140 simulation ms.
            intermediate='sweepPackets.some(q=>q.shots>sweepStart && q.projectiles.some(b=>b.v[1]<-30 && b.v[0]>30 && Math.abs(Math.abs(b.v[0])-Math.abs(b.v[1]))>30))'
            try:
                original_wait(intermediate,timeout=10000)
            except Exception:
                (a.evidence/'sweep-packets-failure.json').write_text(json.dumps(page.evaluate('sweepObserver.disconnect();sweepPackets'),indent=2)+'\n')
                raise
            page.keyboard.up('w');page.keyboard.up('f')
            packets=page.evaluate('sweepObserver.disconnect();sweepPackets');(a.evidence/'sweep-packets.json').write_text(json.dumps(packets,indent=2)+'\n')
            check(page.evaluate(intermediate),'Held fire emits an actual projectile between the eight primary angles')
            restart_mission()
            check(data()['section']=='shore' and data()['attempts']==3,'A new run isolates the independent gamepad input probe')
            canvas.focus();page.evaluate('qaPadConnect(true)');page.wait_for_timeout(150)
            page.evaluate('qaPad.axes[0]=1;qaPadButton(4,true)')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).velocity[0]>350')
            check(True,'Virtual Xbox left stick plus LB routes to sprint')
            page.evaluate('qaPad.axes[0]=0;qaPadButton(4,false)');page.wait_for_timeout(150)
            page.evaluate('qaPadButton(9,true)');page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).menu==="paused"');page.evaluate('qaPadButton(9,false)')
            frozen=data()['time'];page.wait_for_timeout(180);check(data()['time']==frozen,'Virtual Xbox Start pauses the actual world')
            page.evaluate('qaPadButton(0,true)');page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).menu===""');page.evaluate('qaPadButton(0,false)')
            check(data()['state']=='playing','Virtual Xbox A activates the real Resume button')
            before_shots=data()['shots'];page.evaluate('qaPadButton(5,true)')
            page.wait_for_function('n=>JSON.parse(document.querySelector("canvas").dataset.campaign).shots>n',arg=before_shots)
            page.evaluate('qaPadButton(5,false)');check(True,'Virtual Xbox RB fires through the real game input path')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grounded')
            page.evaluate('qaPadButton(0,true)');page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).player[1]<-15');page.evaluate('qaPadButton(0,false)')
            check(True,'Virtual Xbox A jumps during normal gameplay')
            page.wait_for_timeout(650);before_bombs=data()['grenades']
            page.evaluate('qaPadButton(1,true)')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_aim?.target')
            page.evaluate('qaPad.axes[0]=.85;qaPad.axes[1]=-.35')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_aim?.angle < 30')
            check(data()['grenades']==before_bombs,'Holding virtual Xbox B previews without spending a grenade')
            predicted=data()['grenade_aim']['target']
            page.evaluate('qaPadButton(1,false)')
            page.wait_for_function('n=>JSON.parse(document.querySelector("canvas").dataset.campaign).grenades===n-1',arg=before_bombs)
            page.evaluate('qaPad.axes[0]=0;qaPad.axes[1]=0')
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_blasts.length === 1')
            check(math.dist(data()['grenade_blasts'][0]['p'],predicted)<1.5,'Virtual Xbox B releases once at the previewed fuse endpoint')
            page.evaluate('qaPadConnect(false)');canvas.focus()
            if a.browser=='chromium':
                # Start at a safe checkpoint. Enemies can close on the
                # standing hero during the preceding independent pad probe.
                page.set_viewport_size({'width':852,'height':393})
                restart_mission()
                current=data();stock=current['grenades'];rect=current['actions']['grenade']
                bx,by=xy(rect[0]+rect[2]/2,rect[1]+rect[3]/2)
                touch('touchStart',[(0,bx,by)])
                page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_aim?.target')
                touch('touchMove',[(0,bx-39,by-31)])
                page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_aim?.angle < 44')
                touch('touchCancel',[])
                page.wait_for_function('!JSON.parse(document.querySelector("canvas").dataset.campaign).grenade_throw.phase')
                page.wait_for_timeout(350)
                check(data()['grenades']==stock,'Browser touchcancel discards a held grenade before any release reaches the world')
                page.set_viewport_size({'width':1280,'height':720})
    if a.play_through or a.rescue_only:
        held=set();stages=[];retries=0;last_jump=0.;last_melee=0.;last_bomb=0.;started=time.monotonic();last_report=started;completed=False;rescues_tested=[];settle_until=0.;steering_id=None;board_attempts=set();vehicle_inputs=[];fork_inputs=[];rescue_presentations=[];terrain_samples={}
        def keys(wanted):
            global held
            for k in held-set(wanted):page.keyboard.up(k)
            for k in set(wanted)-held:page.keyboard.down(k)
            held=set(wanted)
        def rescue_presentation(current):
            if not current.get('ui_ready',True):
                keys([]);page.wait_for_timeout(50);return True
            if current['menu']!='boss':return False
            keys([])
            if current.get('ui_ready',True):
                rescue_presentations.append({'section':current['section'],'state':current['state'],'menu':current['menu'],'ui_generation':current.get('ui_generation')})
                (a.evidence/'rescue-story-inputs.json').write_text(json.dumps(rescue_presentations,indent=2)+'\n')
                page.keyboard.press('Enter')
            page.wait_for_timeout(180)
            return True
        def wait_rescue(predicate,timeout,label,wanted=()):
            deadline=time.monotonic()+timeout
            while time.monotonic()<deadline:
                current=data()
                if predicate(current):return current
                if rescue_presentation(current):continue
                assert current['state']=='playing',(label,'Interrupted',current['state'],current['menu'])
                keys(wanted)
                page.wait_for_timeout(50)
            capture_failure(label)
            raise AssertionError((label,last_observation))
        def record_profile():
            if a.profile and not (a.evidence/'performance.json').exists():
                timings=page.evaluate("""async()=>{
                    const times=[];let previous=performance.now(),start=previous;
                    const initial=JSON.parse(document.querySelector('canvas').dataset.campaign);
                    await new Promise(resolve=>{function frame(t){times.push(t-previous);previous=t;if(t-start<6000)requestAnimationFrame(frame);else resolve()}requestAnimationFrame(frame)});
                    const gl=document.querySelector('canvas').getContext('webgl2'),debug=gl&&gl.getExtension('WEBGL_debug_renderer_info');
                    const final=JSON.parse(document.querySelector('canvas').dataset.campaign);
                    const duration=(performance.now()-start)/1000;
                    return {interval_ms:times.slice(2),duration_seconds:duration,engine_process_frames:final.engine_process_frames-initial.engine_process_frames,engine_physics_frames:final.engine_physics_frames-initial.engine_physics_frames,renderer:debug?gl.getParameter(debug.UNMASKED_RENDERER_WEBGL):'unavailable',viewport:[innerWidth,innerHeight],dpr:devicePixelRatio};
                }""")
                samples=sorted(timings.pop('interval_ms'));timings.update({'scope':'Active mission, standing after a rescue; motion enabled. Engine rates use passive Godot frame-counter deltas published at10Hz; browser rAF intervals are recorded separately. Not a physical phone or peak-load certification.','samples':len(samples),'browser_raf_hz':1000/(sum(samples)/len(samples)),'engine_process_hz':timings['engine_process_frames']/timings['duration_seconds'],'engine_physics_hz':timings['engine_physics_frames']/timings['duration_seconds'],'median_frame_ms':samples[len(samples)//2],'p95_frame_ms':samples[int(len(samples)*.95)],'frames_over_50ms':sum(v>50 for v in samples),'build':page.evaluate("fetch('build.json').then(r=>r.json()).then(v=>v.build)")})
                (a.evidence/'performance.json').write_text(json.dumps(timings,indent=2)+'\n')

        def contact_and_claim(captive):
            # Reach the moving NPC, observe the bag's real dropped item, then
            # collect it through movement. The thank-you timer itself pays nothing.
            deadline=time.monotonic()+12
            while time.monotonic()<deadline:
                current=data();npc=next(n for n in current['npcs'] if n['id']==captive['id'])
                if current['awarded'].get(captive['id']+':gift') or npc.get('phase') in ['thanks','departed']:
                    keys([]);break
                if rescue_presentation(current):continue
                assert current['state']=='playing',('Rescue approach interrupted',current['state'],current['menu'])
                keys(['d'] if npc['x']>current['player'][0] else ['a'])
                page.wait_for_timeout(40)
            current=data();npc=next(n for n in current['npcs'] if n['id']==captive['id'])
            cross='d' if int(npc['facing'])<0 else 'a'
            keys([cross])
            side=1 if cross=='d' else -1
            wait_rescue(lambda current:(current['player'][0]-next(n for n in current['npcs'] if n['id']==captive['id'])['x'])*side>75,12,'Cross the real NPC before its bag handoff',[cross])
            keys([])
            wait_rescue(lambda current:any(item.get('rescue_id')==captive['id'] and item.get('from_bag') for item in current['pickups']),20,'Actual NPC bag item appears after any authored boss presentation')
            check(not data()['awarded'].get(captive['id']+':gift'),'Thank-you/bag animation creates a world item without awarding it remotely')
            page.screenshot(path=str(a.evidence/('rescue-'+str(len(rescues_tested))+'-bag-item.png')))
            deadline=time.monotonic()+15
            while time.monotonic()<deadline:
                current=data()
                if current['awarded'].get(captive['id']+':gift'):break
                if rescue_presentation(current):continue
                assert current['state']=='playing',('Dropped item approach interrupted',current['state'],current['menu'])
                item=next(item for item in current['pickups'] if item.get('rescue_id')==captive['id'])
                keys(['d'] if item['x']>current['player'][0] else ['a'])
                page.wait_for_timeout(40)
            keys([])
            page.wait_for_function('id=>JSON.parse(document.querySelector("canvas").dataset.campaign).awarded[id+":gift"]===true',arg=captive['id'],timeout=5000)
            current=data();check(captive['id'] in current['rescued'],'Actual rescue remains freed through the contact handover')
            saved=page.evaluate("JSON.parse(localStorage.getItem('aion.campaign.v1'))")
            check(saved['awarded'].get(captive['id']+':gift') and saved['taken'].get(captive['id']+':supply') and captive['id'] in saved['rescued'],'Actual dropped-item contact and rescue reach persistent browser storage once')
            record_profile()
            return current
        arena_phases=set()
        shooter_proof={}
        shooter_types={'lantern_scout':'scout_bolt','cap_lobber':'lob_seed'}
        if a.observe_shooters not in [None,'both']:
            shooter_types={a.observe_shooters:shooter_types[a.observe_shooters]}
        skipped_shooter_assist=False
        previously_mounted=False
        next_move_refresh=0.
        while time.monotonic()-started<a.max_seconds:
            d=data();now=time.monotonic();state=d['state'];section=d['section']
            if previously_mounted and not d['mounted']:
                # Vehicle impact releases the application's action sources.
                # Re-press keys after the pilot is out, just as a player can.
                keys([])
            previously_mounted=d['mounted']
            # The real fade suppresses input through its second half, even
            # after the destination world is playing. Release held keys before
            # polling so a swallowed keydown is not cached as still applied.
            if d.get('travel_active'):keys([]);page.wait_for_timeout(65);continue
            if d['menu'] and not d.get('ui_ready',True):keys([]);page.wait_for_timeout(50);continue
            if section not in stages:stages.append(section);page.screenshot(path=str(a.evidence/(section+'.png')));print('STAGE',section,'HP',d['hp'],'score',d['score'],flush=True)
            route_sections={'water':{'water'},'terrace':{'canopy','terrace'},'roots':{'canopy','roots'}}
            if section in {'water','canopy','terrace','roots'} and section not in route_sections[a.route]:
                keys([])
                (a.evidence/'playthrough.json').write_text(json.dumps({'completed':False,'stages':stages,'retries':retries,'elapsed_seconds':time.monotonic()-started,'rescues_tested':rescues_tested,'vehicle_inputs':vehicle_inputs,'physical_forks':fork_inputs,'rescue_story_inputs':rescue_presentations,'final':d,'failure':'Requested '+a.route+' but physically entered '+section},indent=2)+'\n')
                check(False,'Requested physical '+a.route+' route must not enter '+section)
            if a.observe_terrain and state=='playing' and d['grounded'] and not d['mounted']:
                floor=d.get('pose',{}).get('floor',0.)
                if abs(floor)>21. and abs(d['player'][1]-floor)<1. and section not in terrain_samples:
                    terrain_samples[section]={'player':d['player'],'floor':floor,'world_time':d['time'],'camera':d['camera']}
                    (a.evidence/'actual-terrain.json').write_text(json.dumps(terrain_samples,indent=2)+'\n')
                    page.screenshot(path=str(a.evidence/(section+'-supported-terrain.png')))
            if d.get('presentation')=='boss_reveal':
                keys([])
                if not (a.evidence/'boss-in-world.png').exists():
                    check(not d['menu'] and not d['boss_engaged'],'Actual arena entrance holds threats for the in-world reveal')
                    page.screenshot(path=str(a.evidence/'boss-in-world.png'))
                page.wait_for_timeout(65);continue
            if section=='arena' and d.get('boss_engaged') and d['boss_phase'] not in arena_phases:
                arena_phases.add(d['boss_phase'])
                page.screenshot(path=str(a.evidence/('boss-phase-'+str(d['boss_phase'])+'.png')))
            if state=='complete':
                keys([])
                # The boss death and new short celebration must finish before
                # the ordinary outro/report actions are reachable.
                page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return !(d.presentation || d.presentation_stage) && ["outro","complete"].includes(d.menu)}',timeout=15000)
                completed=True
                while data()['menu']=='outro':
                    report_ready=any(b[4]=='Görev raporu' for b in data()['buttons'].values())
                    button(text='Görev raporu' if report_ready else 'Devam')
                page.screenshot(path=str(a.evidence/'mission-complete.png'));break
            if d['menu']:
                keys([])
                if d['menu']=='continue_offer':button('ArcadeConfirmHero',expect_menu='continue_offer');retries+=1
                elif d['menu']=='dead':raise AssertionError(('Continue expired during the route playthrough',d))
                elif d['menu'] in ['fork_one','fork_two']:
                    raise AssertionError(('Gameplay must not open a text route-choice menu',d))
                elif d['menu']=='paused':button(text='Devam et')
                page.wait_for_timeout(120);canvas.focus();continue
            if state!='playing':keys([]);page.wait_for_timeout(80);continue
            if a.observe_shooters and section=='shore':
                x,y=d['player']
                if not skipped_shooter_assist and 1090<x<1160 and d['grounded']:
                    # Leave the normally available owl feather on the ground
                    # so it cannot remove a shooter before the release probe.
                    keys(['d']);page.keyboard.press('Space');last_jump=now
                    skipped_shooter_assist=True
                    page.wait_for_timeout(65);continue
                shooter=next((e for e in d['enemies'] if e['kind'] in shooter_types and e['kind'] not in shooter_proof and abs(e['x']-x)<440),None)
                if shooter and (shooter['windup']>0 or abs(shooter['x']-x)<350):
                    keys([])
                    kind=shooter['kind']
                    if shooter['windup']>0 and not (a.evidence/(kind+'-warning.png')).exists():
                        page.screenshot(path=str(a.evidence/(kind+'-warning.png')))
                    projectile=next((b for b in d['bullets'] if b[4]==shooter_types[kind]),None)
                    if shooter['recover']>0 and projectile:
                        shooter_proof[kind]={'enemy':shooter,'projectile':projectile,'player':d['player']}
                        page.screenshot(path=str(a.evidence/(kind+'-release.png')))
                        check((a.evidence/(kind+'-warning.png')).exists(),kind+' warns visibly before an actual projectile and recovery')
                        if set(shooter_proof)==set(shooter_types):break
                    page.wait_for_timeout(65);continue
            if section in ['fork_one','fork_two']:
                # These are real traversal sections. Upper uses reachable
                # stepping platforms; lower walks into the channel. No route
                # setters, hidden buttons or debug advancement are used.
                upper=(section=='fork_one' and a.route!='water') or (section=='fork_two' and a.route=='terrace')
                assert not any(name.startswith('Route_') for name in d['buttons']),('Route menu leaked into physical fork',d)
                if not any(record['section']==section for record in fork_inputs):
                    fork_inputs.append({'section':section,'path':'upper' if upper else 'lower','entry':d['player']})
                # The actual vehicle is taller than the physical maintenance
                # passage. Use its real Exit command before either foot route.
                if d['mounted']:
                    keys([]);page.keyboard.press('e')
                    page.wait_for_function('()=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return !d.mounted && !d.mount_transition}',timeout=15000)
                    vehicle_inputs.append({'action':'exit','section':section,'x':d['player'][0],'reason':'physical foot passage'})
                    continue
                wanted=['d','f'];jump_target=None
                if upper and d.get('grounded') and d['player'][1]>-194:
                    # Climb the visible stairs from a deliberate takeoff point.
                    # Repeated jumps from entry can overshoot the narrow first
                    # service step. Select the next reachable physical surface,
                    # then walk/backtrack to its approach through real controls.
                    exhausted={float(x) for x,timer in d.get('bridge_timers',{}).items() if timer<=0.}
                    higher=[p for p in d['platforms'] if p[0] not in exhausted and 1<d['player'][1]-p[1]<=105]
                    if higher:
                        jump_target=max(higher,key=lambda p:p[1])
                        takeoff=jump_target[0]-70
                        if d['player'][0]>jump_target[0]+jump_target[2]-35:wanted=['a','f']
                        elif d['player'][0]>=takeoff and now-last_jump>.25:
                            page.keyboard.press('Space');last_jump=now
                if not upper and section=='fork_one' and 620<d['player'][0]<1210 and d['player'][1]>35:
                    wanted.append('s')
                if not upper and section=='fork_one' and 660<d['player'][0]<777 and d['player'][1]<-5:
                    # A jump or a vehicle dismount may land on the service
                    # stair. Use the game's normal Down + Jump drop-through
                    # before walking into the lower crawlway.
                    wanted.append('s')
                    keys(wanted)
                    if d.get('grounded') and now-last_jump>.35:
                        page.keyboard.press('Space');last_jump=now
                if not upper and section=='fork_two':
                    lock=next((o for o in d['objects'] if o.get('id')=='fork_two:root_lock' and not o['active']),None)
                    if lock and 45<lock['x']-d['player'][0]<650:
                        page.mouse.move(*xy(lock['x']-d['camera'],lock['y']+d['ground']-d['camera_y']-34.))
                keys(wanted)
                horizontal='a' if 'a' in wanted else 'd'
                if d.get('grounded') and abs(float(d['velocity'][0]))<.1 and now>=next_move_refresh:
                    for key in ('a','d'):page.keyboard.up(key)
                    page.keyboard.down(horizontal)
                    next_move_refresh=now+.8
                if section=='fork_one' and 780<d['player'][0]<1180 and d.get('crouching') and d['player'][1]>35:
                    if not fork_inputs[-1].get('crawled_under_pier'):
                        page.screenshot(path=str(a.evidence/(a.hero+'-pier-crawl.png')))
                    fork_inputs[-1]['crawled_under_pier']=True
                if section=='fork_two' and any(o.get('id')=='fork_two:root_lock' and o.get('active') for o in d.get('objects',[])):
                    if not fork_inputs[-1].get('root_lock_broken'):
                        page.screenshot(path=str(a.evidence/(a.hero+'-root-lock-open.png')))
                    fork_inputs[-1]['root_lock_broken']=True
                if not upper and d['player'][0]>1000 and d.get('grounded') and now-last_jump>.85 and any(math.hypot(b[0]-d['player'][0],b[1]-(d['player'][1]-37))<100 for b in d.get('bullets',[])):
                    page.keyboard.press('Space');last_jump=now
                fork_inputs[-1]['latest_position']=d['player']
                with (a.evidence/'physical-fork-inputs.jsonl').open('a') as log:
                    log.write(json.dumps({'section':section,'time':d['time'],'player':d['player'],'velocity':d['velocity'],'grounded':d['grounded'],'keys':wanted,'next_surface':jump_target,'bridge_timers':d.get('bridge_timers')})+'\n')
                page.wait_for_timeout(50)
                continue
            if a.steering_file and a.steering_file.exists():
                command=json.loads(a.steering_file.read_text())
                if command.get('id')!=steering_id:
                    steering_id=command.get('id');keys(command.get('keys',[]))
                    if command.get('jump'):page.keyboard.press('Space')
                    page.wait_for_timeout(min(5000,max(0,int(command.get('milliseconds',300)))));keys([])
                    (a.evidence/('guided-input-'+str(steering_id)+'.json')).write_text(json.dumps({'command':command,'state_after':data()},indent=2)+'\n')
                    continue
            if a.rhythm and float(d.get('rally',{}).get('x',140))>180 and not (a.evidence/'rally-offline.json').exists():
                keys([]);canvas.focus();page.keyboard.press('Escape')
                page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).menu==="paused"')
                before_save=data()
                page.evaluate('navigator.serviceWorker.ready.then(()=>true)');context.set_offline(True);page.reload(timeout=120000)
                page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]',timeout=120000)
                enter_campaign(semantic=True,resume=True)
                page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).state==="playing"')
                after_resume=data()
                check(abs(after_resume['player'][0]-before_save['player'][0])<1 and after_resume['weapon']==before_save['weapon'] and after_resume['ammunition']==before_save['ammunition'] and after_resume['attempts']==before_save['attempts'],'Actual offline Continue restores exact mid-route position, inventory and remaining lives')
                (a.evidence/'rally-offline.json').write_text(json.dumps({'before':before_save,'after':after_resume},indent=2)+'\n')
                page.screenshot(path=str(a.evidence/'rally-offline-restored.png'));context.set_offline(False);canvas.focus();continue
            x,y=d['player'];onfloor=d.get('grounded',y==0);targets=[e for e in d['enemies'] if abs(e['x']-x)<680]
            target=min(targets,key=lambda e:abs(e['x']-x)) if targets else None
            if d['mounted'] and not d.get('mount_transition'):
                # The authored vehicle is twice the actor's height; its high
                # cannon passes over a short nearby ground enemy. Aim downward
                # from range, then use the real Exit control for close combat.
                if section not in ['quay','water'] or (target and abs(target['x']-x)<100 and target['y']>=y-45) or (a.observe_terrain and section=='water' and 5100<x<5650 and 'water' not in terrain_samples):
                    keys([]);page.keyboard.press('e');page.wait_for_timeout(650)
                    vehicle_inputs.append({'action':'exit','section':section,'x':x,'reason':'close ground target' if target else 'raised route'})
                    continue
            direction='d';wanted=['f'] if targets or section=='arena' else []
            arena_supply=False
            closed=any(g['closed'] and 0<=g['x']-x<180 for g in d['gates'])
            # The branch warden keeps the flag closed. When the firearm is empty,
            # walk back to punch it even if the hero already reached the end of the map.
            melee_warden=target and target['kind']=='warden' and d['ammunition']==0 and not d['mounted']
            if target and (closed or melee_warden or abs(target['x']-x)<320):
                facing=1 if target['x']>=x else -1;direction='d' if facing==1 else 'a'
                if target['y']<y-65 and abs(target['x']-x)<280 and d['facing']==facing:direction=''
            if section=='arena':
                desired=float(d.get('boss_x',1400))-285
                arena_supply=d.get('boss_engaged') and d.get('arena_sidearm',d['pistol_reserve'])<=3 and d['ammunition']<=3
                if d.get('arena_fan') or any(b[4]=='seed' and b[0]>x-100 for b in d['bullets']):
                    desired=min(desired,2090.)
                if arena_supply:
                    desired=d.get('arena_supply',[1670])[0]
                    wanted=[]
                elif not d.get('arena_vulnerable',True) and not target:
                    wanted=[]
                direction='d' if x<desired-35 else ('a' if x>desired+35 else ('d' if d['facing']<0 else ''))
                if target and not arena_supply and abs(target['x']-x)<325:
                    facing=1 if target['x']>=x else -1;direction='' if d['facing']==facing else ('d' if facing==1 else 'a')
                if d.get('boss_warning',0)>0 and abs(x-d.get('boss_beam_x',-999))<140:direction='a'
            if (a.observe_terrain or section=='arena') and (target or section=='arena') and not d['mounted']:
                # Pointer aiming is a real player control. Terrain puts targets
                # above and below the original zero-Y combat line.
                target_x,target_y=(target['x'],target['y']-34.) if target else d.get('arena_core',(d['boss_x'],d['boss_y']-119.))
                sx=target_x-d['camera']
                sy=target_y+d['ground']-d['camera_y']
                if 24<sx<d['view'][0]-24 and 57<sy<d['view'][1]-25:
                    page.mouse.move(*xy(sx,sy))
                    if section!='arena':wanted=['f']
            elif target and target['y']<y-65 and abs((y-46)-(target['y']-30))>34:
                wanted=[]
            if direction:wanted.append(direction)
            if section=='arena' and any(b[4]!='wave' and abs(b[0]-x)<140 and abs(b[1]-(y-37))<25 for b in d['bullets']):
                wanted.append('s')
            if a.sprint_open and direction=='d' and onfloor and not targets and section!='arena' and not any(0<p[0]-x<160 for p in d['pits']):
                wanted.append('Shift')
            if d['mounted'] and target and target['y']>=y-75 and 100<=abs(target['x']-x)<250:
                wanted=['f','s','d' if target['x']>x else 'a']
            preserve_target=a.observe_shooters and section=='shore' and target and target['kind'] in shooter_types and target['kind'] not in shooter_proof
            if a.observe_shooters:
                observing_scout='lantern_scout' in shooter_types and 'lantern_scout' not in shooter_proof and x>=1160.
                observing_lobber='cap_lobber' in shooter_types and not observing_scout and x>=2850.
                if observing_scout or observing_lobber:wanted=[key for key in wanted if key!='f']
            keys(wanted)
            if direction and direction in wanted and onfloor and abs(float(d['velocity'][0]))<.1 and now>=next_move_refresh:
                # After a transition the game may consume the previously held
                # action. Use a fresh physical key press in an open lane.
                blocked=any(g['closed'] and abs(g['x']-x)<50 for g in d['gates'])
                if not blocked:
                    with (a.evidence/'movement-refresh.jsonl').open('a') as log:
                        log.write(json.dumps({'section':section,'position':d['player'],'move_axis':d.get('move_axis'),'keyboard':d.get('keyboard_movement'),'stunned':d.get('vehicle_stunned'),'key':direction})+'\n')
                    page.keyboard.up(direction);page.keyboard.down(direction)
                    next_move_refresh=now+.8
            flyer=target and target['y']<y-65 and abs(target['x']-x)<450
            gap=any(0<p[0]-x<150 for p in d['pits'])
            object_gate=not targets and any(o['kind']=='gate' and not o['active'] and 0<o['x']-x<110 for o in d.get('objects',[]))
            danger=any(math.hypot(b[0]-x,b[1]-(y-37))<100 for b in d.get('bullets',[]))
            charge=section=='arena' and float(d.get('boss_dash',0))>0 and abs(float(d.get('boss_x',0))-x)<360
            if onfloor and (flyer or gap or danger or object_gate or charge) and now-last_jump>.85:
                page.keyboard.press('Space');last_jump=now
            near=any(abs(e['x']-x)<95 and abs(e['y']-y)<75 for e in targets)
            if near and not preserve_target and now-last_melee>.35:
                if a.observe_shooters:page.keyboard.press('f')
                else:page.keyboard.up('f');page.keyboard.down('f')
                last_melee=now
            if not a.observe_shooters and d['grenades']>0 and now-last_bomb>3 and (len([e for e in targets if 100<e['x']-x<440])>=3 or (target and target['hp']>1 and abs(target['x']-x)<400) or (section=='arena' and abs(float(d.get('boss_x',1400))-x)<430)):
                page.keyboard.press('g');last_bomb=now
            if a.expanded_rescue:
                unclaimed=next((n for n in d.get('npcs',[]) if n['freed'] and not n['secret'] and not d['awarded'].get(n['id']+':gift') and abs(n['x']-x)<180 and abs(n['y']-y)<20 and not d['mounted']),None)
                if unclaimed and onfloor and not any(abs(e['x']-x)<170 for e in targets):
                    keys([]);done=contact_and_claim(unclaimed)
                    page.screenshot(path=str(a.evidence/('rescue-'+str(len(rescues_tested))+'-thanks.png')))
                    rescues_tested.append({'id':unclaimed['id'],'gift':unclaimed['gift'],'method':'projectile-or-prior-freed-contact','weapon_after':done['weapon'],'ammo_after':done['ammunition']})
                    if a.rescue_only:break
                    continue
                # Fresh touch Fire near a captive, never a state setter or save injection.
                captive=next((n for n in d.get('npcs',[]) if not n['freed'] and not n['secret'] and 15<(n['x']-x)*d['facing']<95 and abs(n['y']-y)<20 and d.get('rescue_candidate',n['id'])==n['id']),None)
                if captive and onfloor and not any(abs(e['x']-x)<170 for e in targets):
                    keys([]);page.wait_for_timeout(150);fresh=data()
                    if fresh.get('rescue_candidate',captive['id'])!=captive['id']:continue
                    r=fresh['actions']['attack'];anchor=fresh['player'];shot_count=fresh['shots']
                    page.touchscreen.tap(*xy(r[0]+r[2]/2,r[1]+r[3]/2))
                    page.wait_for_function('id=>{const d=JSON.parse(document.querySelector("canvas").dataset.campaign);return d.rescue_time>0 || d.rescued.includes(id)}',arg=captive['id'],timeout=15000)
                    page.wait_for_timeout(160);mid=data()
                    check(mid['shots']==shot_count,'Contextual touch Fire cuts ropes without firing a shot')
                    check(abs(mid['player'][0]-anchor[0])<1,'Actual cut keeps the physical actor in place')
                    page.screenshot(path=str(a.evidence/('rescue-'+str(len(rescues_tested))+'-cut.png')))
                    page.wait_for_function('id=>JSON.parse(document.querySelector("canvas").dataset.campaign).rescued.includes(id)',arg=captive['id'],timeout=15000)
                    check(True,'Knife contact actually frees that captive')
                    done=contact_and_claim(captive)
                    page.screenshot(path=str(a.evidence/('rescue-'+str(len(rescues_tested))+'-thanks.png')))
                    rescues_tested.append({'id':captive['id'],'gift':captive['gift'],'method':'knife-then-contact','weapon_after':done['weapon'],'ammo_after':done['ammunition']})
                    if a.rescue_only:break
                    continue
            # Visible contextual button, never a hidden teleport or mount setter.
            if section in ['quay','water'] and not d['mounted'] and 280<x<420 and section not in board_attempts:
                board_attempts.add(section);keys([]);page.keyboard.press('e');page.wait_for_timeout(650)
                vehicle_inputs.append({'action':'board attempt','section':section,'x':x,'mounted_after':data()['mounted']})
            if now-last_report>15:
                (a.evidence/'latest-state.json').write_text(json.dumps(d,indent=2)+'\n')
                if a.browser=='chromium':
                    if 'cdp' not in globals():cdp=context.new_cdp_session(page)
                    sample={'elapsed':now-started,'heap':cdp.send('Runtime.getHeapUsage'),'dom':cdp.send('Memory.getDOMCounters')}
                    with (a.evidence/'browser-memory.jsonl').open('a') as log:log.write(json.dumps(sample)+'\n')
                print('PLAY',section,round(x),'y',round(y),'HP',d['hp'],'boss',d['boss_hp'],'retry',retries,flush=True);last_report=now
            page.wait_for_timeout(65)
        keys([])
        if a.observe_shooters:
            (a.evidence/'ground-shooters.json').write_text(json.dumps(shooter_proof,indent=2)+'\n')
            check(set(shooter_proof)==set(shooter_types),'Each requested Shore shooter prepares, releases and recovers in ordinary play')
            check(not errors,'No page exceptions during the ordinary-input encounters')
            print(f'RESULT: {len(checks)} route input checks, 0 failures');raise SystemExit(0)
        (a.evidence/'playthrough.json').write_text(json.dumps({'completed':completed,'stages':stages,'retries':retries,'elapsed_seconds':time.monotonic()-started,'rescues_tested':rescues_tested,'vehicle_inputs':vehicle_inputs,'physical_forks':fork_inputs,'rescue_story_inputs':rescue_presentations,'final':data()},indent=2)+'\n')
        if a.rescue_only:check(bool(rescues_tested),'An actual captive was reached, cut free and rewarded through ordinary controls')
        else:
            check(completed,'Mission 1 is completable with actual keyboard/mouse-equivalent gameplay')
            check(arena_phases=={1,2,3},'An ordinary run reaches all three distinct boss phases')
            if a.observe_terrain:
                check('shore' in terrain_samples and a.route in terrain_samples,'Actual controls cross non-zero supported ground on the opening route and chosen branch')
            check(a.route in data()['route'],'The chosen branch was actually recorded')
            check(len(fork_inputs)==(1 if a.route=='water' else 2),'Every required route fork was traversed through ordinary movement')
            if a.route=='water':check(any(f.get('crawled_under_pier') for f in fork_inputs),'Water entry includes actual crouched travel beneath the pier ceiling')
            if a.route=='roots':check(any(f.get('root_lock_broken') for f in fork_inputs),'Roots entry includes actually shooting open the root-lock hatch')
        if not a.rescue_only:
            saved=page.evaluate("JSON.parse(localStorage.getItem('aion.campaign.v1'))")
            check(saved['completed'] and saved['best_score']>=data()['score'],'Actual completed checkpoint and campaign best are persisted')
            button(text='Ana menü');page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]')
            check(canvas.get_attribute('data-campaign') is None,'Return to the original runner clears stale campaign observations')
            check(page.evaluate("JSON.parse(localStorage.getItem('aion.campaign.v1')).completed"),'Returning to main preserves the completed campaign')
            # Re-enter via the real semantic counterpart of the actual Godot button.
    if a.offline:
        if data()['state']=='playing':canvas.focus();page.keyboard.press('Escape');page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).menu==="paused"')
        before=page.evaluate("JSON.parse(localStorage.getItem('aion.campaign.v1'))")
        page.evaluate('navigator.serviceWorker.ready.then(()=>true)');context.set_offline(True);page.reload(timeout=120000);page.wait_for_selector('canvas[data-state="ready"][data-ui-ready="true"]',timeout=120000)
        if not before['completed']:
            enter_campaign(semantic=True,resume=True)
        after=page.evaluate("JSON.parse(localStorage.getItem('aion.campaign.v1'))")
        check(after['checkpoint']==before['checkpoint'] and after['score']==before['score'],'Offline reload starts the real game and preserves its separate campaign checkpoint')
        if not before['completed']:
            page.wait_for_function('JSON.parse(document.querySelector("canvas").dataset.campaign).state==="playing"')
            check(data()['score']==before['score'] and data()['section']==before['checkpoint'],'Actual Continue resumes saved checkpoint offline')
        page.screenshot(path=str(a.evidence/'offline-restored.png'));context.set_offline(False)
    (a.evidence/'console.json').write_text(json.dumps(console,indent=2)+'\n')
    check(not errors,'No browser or Godot script errors during the actual flow: '+str(errors[:3]))
    (a.evidence/'results.json').write_text(json.dumps({'checks':checks,'errors':errors,'browser':browser_info,'build':page.evaluate("fetch('build.json').then(r=>r.json()).then(x=>x.build)"),'final':data()},indent=2)+'\n')
    save_profile()
    context.close();browser.close()
