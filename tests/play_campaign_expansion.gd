## Deterministic model playthrough via the same action API as UI.
## No teleport, damage injection, invulnerability or enemy removal.
extends SceneTree
var results: Array=[]
func _initialize() -> void:call_deferred("run")
func run_case(hero: String,leaf: String) -> Dictionary:
 var w:=AionCampaignWorld.new();w.begin(hero);w.run_seed=7719;w.load_section("shore")
 var retries:=0;var frames:=0;var last_jump:=-10.;var last_cut:=-10.;var last_bomb:=-10.;var release_jump:=-1.;var stalled:=0.;var previous_x:=0.;var last_stage:="";var stages: Array=[];var settled_until:=0.;var fire:=false
 var ignored:={};var focus_id:="";var focus_hp:=0;var focus_since:=0.
 while frames<120000:
  frames+=1
  if w.section!=last_stage:stages.append(w.section);print("STAGE ",hero,"/",leaf," ",w.section," HP ",w.hp);last_stage=w.section
  if w.state=="complete":break
  if w.state=="dying":w.step(.02);continue
  if w.state=="dead":break
  if w.state=="continue_offer":
   retries+=1
   if retries>8:break
   CampaignLives.confirm(w,hero)
  if w.state=="respawn_pending":
   CampaignLives.start_entry(w,Rect2(maxf(0.,w.player.x-400.),-420.,1152.,600.));fire=false;settled_until=0.;last_jump=-10.
  if w.state=="respawn":w.step(.02);continue
  if w.state=="travel":w.finish_travel();fire=false;continue
  if w.state=="victory":w.step(.02);continue
  # Same boss-intro acknowledgement boundary used by the UI.
  if w.section=="arena" and w.player.x>float(w.boss.x)-690.:w.boss.engaged=true
  if release_jump>=0. and w.time>=release_jump:w.jump_release();release_jump=-1.
  var x:=w.player.x;var y:=w.player.y;var direction:=1.;var want_fire:=true
  var targets: Array=w.enemies.filter(func(e):return not bool(e.defeated) and absf(float(e.x)-x)<680. and not ignored.has(str(e.get("id",""))))
  targets.sort_custom(func(a,b):return absf(float(a.x)-x)<absf(float(b.x)-x))
  var target: Dictionary=targets[0] if not targets.is_empty() else {}
  # A player walks past a flier they cannot reach; the bot does too after
  # twelve seconds on one target without wearing it down.
  if not target.is_empty():
   var tid:=str(target.get("id",""))
   if tid!=focus_id or int(target.hp)<focus_hp:focus_id=tid;focus_hp=int(target.hp);focus_since=w.time
   elif w.time-focus_since>12. and not bool(target.get("mini",false)) and float(target.x)<=w.length()-650.:ignored[tid]=true # Exit guards are never skipped.
  if not target.is_empty() and absf(float(target.x)-x)<320.:
   direction=signf(float(target.x)-x)
   if flyer_target(target) and absf(float(target.x)-x)<280.:direction=0. if w.facing==int(signf(float(target.x)-x)) else signf(float(target.x)-x)
  if w.section=="arena" and bool(w.boss.engaged):
   var desired: float=float(w.boss.x)-(210.+float(retries%3)*20.)
   direction=signf(desired-x) if absf(desired-x)>35. else (1. if w.facing<0 else 0.)
   if not target.is_empty() and absf(float(target.x)-x)<450.:direction=0. if w.facing==int(signf(float(target.x)-x)) else signf(float(target.x)-x)
   if float(w.boss.get("beam_warning",0.))>0. and absf(x-float(w.boss.beam_x))<95.:direction=-1.
   if target.is_empty() and w.facing<0. and direction==0.:direction=1.
   if int(w.boss.attack)%3==1:direction=-1.
  # Honeycomb passes mark their three landing zones; step out of them.
  var comb:=hive_zone(w,x)
  if comb!=0.:direction=comb
  var danger:=w.bullets.any(func(b):return b.owner=="enemy" and Vector2(b.p).distance_to(w.player+Vector2(0,-37.))<(230. if hero in ["rabbit","eren"] else 100.))
  var flyer: bool=not target.is_empty() and flyer_target(target) and absf(float(target.x)-x)<450.
  var gap: bool=w.pits.any(func(p):return p.x-x>0. and p.x-x<(90. if hero in ["rabbit","eren"] else 150.))
  var object_gate: bool=w.objects.any(func(o):return o.kind=="gate" and not bool(o.active) and float(o.x)-x>0. and float(o.x)-x<100.)
  var jump: bool=(danger or flyer or gap or (object_gate and target.is_empty()) or stalled>.8) and w.time-last_jump>.85
  if w.section=="arena" and int(w.boss.attack)%3==1:jump=false # Outrun the fan; charging would slow the rabbit into it.
  var n:=CampaignRescue.nearest(w)
  if not n.is_empty() and (target.is_empty() or absf(float(target.x)-x)>200.) and w.time-last_cut>1.5 and w.grounded():
   w.attack_release();fire=false;w.attack_press();last_cut=w.time;settled_until=w.time+1.3
  # Fliers are shot along the nearest of the eight aim directions, as a
  # player holding up or up-forward would; ground targets are shot level.
  var aim:=Vector2(w.facing,0.)
  if flyer:
   var to:=Vector2(float(target.x),float(target.y)-30.)-(w.player+w.muzzle_offset())
   aim=Vector2.from_angle(snappedf(to.angle(),PI/4.))
  w.steer_aim(aim,.02)
  if w.time<settled_until:direction=0.;want_fire=false;jump=false
  if w.rescue_time>0.:direction=0.;want_fire=false;jump=false
  # Walk off the approach ledge toward the exit guardian. Retreating at 140 px
  # while advancing at 141 px strands the test player above the Roots lane.
  if not target.is_empty() and not flyer_target(target) and float(target.y)>y+40. and absf(float(target.x)-x)<140.:
   if not bool(target.get("mini",false)):direction=-1. if float(target.x)>=x else 1.
  # The pier house is entered crouched, as its posture hint asks.
  var crawl: bool=w.section=="fork_one" and (CampaignRoutes.blocked_entry(w) or (CampaignRoutes.low_ceiling(w) and direction>0.))
  if CampaignRoutes.is_fork(w.section):
   var fork:=junction_inputs(w,leaf)
   direction=fork.x; crawl=fork.y>0.; jump=fork.z>0. and w.time-last_jump>.32 and not w.jump_held # a charge jump launches on release
   want_fire=true
   w.steer_aim(Vector2(-1. if direction<0. else 1.,0.),.02)
  w.move_axis=Vector2(direction,1. if crawl else 0.)
  if want_fire and not fire:w.attack_press();fire=true
  elif not want_fire and fire:w.attack_release();fire=false
  if not w.close_enemy().is_empty() and w.time-last_cut>.35 and fire:w.attack_release();w.attack_press();last_cut=w.time
  if jump and w.grounded():
   w.jump_press();release_jump=w.time+((.55 if flyer else .35) if hero in ["rabbit","eren"] else (.7 if hero=="owl" else .12));last_jump=w.time
  if hero=="owl" and flyer and not w.grounded() and w.velocity.y>0. and w.player.y>float(target.y)+45. and w.flap_count<3 and w.time-last_jump>.4:
   w.jump_release();w.jump_press();release_jump=w.time+.7;last_jump=w.time
  if w.grenades>0 and w.time-last_bomb>3. and ((not target.is_empty() and (bool(target.mini) or bool(target.get("heavy",false)))) or targets.size()>=3 or (w.section=="arena" and bool(w.boss.engaged) and (hero not in ["rabbit","eren"] or int(w.boss.phase)>=2) and absf(float(w.boss.x)-x)<430.)):
   w.throw_grenade();last_bomb=w.time
  var hp_before:=w.hp;var boss_before: int=w.boss.hp
  w.step(.02)
  if OS.get_environment("AION_PLAY_TRACE")=="1" and w.section=="arena" and (hp_before!=w.hp or (boss_before!=int(w.boss.hp) and int(w.boss.hp)%10==0)):
   print("TRACE ",w.time," p=",w.player," hp=",w.hp," boss=",w.boss.hp," phase=",w.boss.phase," vy=",w.velocity.y," fire=",fire," melee=",w.melee_time," enemy=",target," bullets=",w.bullets.filter(func(b):return b.owner=="enemy" and Vector2(b.p).distance_to(w.player)<120.))
  w.pending_events.clear()
  # Time without horizontal progress is a diagnostic, not a bypass.
  stalled=stalled+.02 if absf(w.player.x-previous_x)<.1 else 0.;previous_x=w.player.x
  if stalled>90.:print("STALL ",w.player," target ",target.get("kind",""),target.get("id","")," dir ",direction," ignored ",ignored.keys()," objects ",w.objects.filter(func(o):return absf(float(o.x)-x)<400.).map(func(o):return [o.kind,o.x,o.get("active")]));break
 var result: Dictionary={"hero":hero,"route":leaf,"completed":w.completed,"state":w.state,"section":w.section,"x":w.player.x,"y":w.player.y,"weapon":w.weapon,"objects":w.objects.filter(func(o):return not bool(o.active) and absf(float(o.x)-w.player.x)<150.),"hp":w.hp,"boss_hp":w.boss.hp,"seconds":w.time,"retries":retries,"rescues":w.rescued.size(),"stages":stages,"frames":frames,"remaining":w.enemies.filter(func(e):return not bool(e.defeated) and absf(float(e.x)-w.player.x)<800.)}
 print(JSON.stringify(result));return result
func flyer_target(e: Dictionary) -> bool:return float(e.y)<-65. and not CampaignWardens.applies(e) # A Warden on its deck is not a flier.
func hive_zone(w,x: float) -> float:
 for e in w.enemies:
  if str(e.get("kind",""))!=CampaignHive.KIND or bool(e.defeated):continue
  if float(e.windup)<=0. and int(e.get("drops_left",0))<=0:continue
  var pass_dir: float=float(e.get("pass_dir",1.))
  var start: float=float(e.x)
  var end: float=float(e.get("pass_end",start))
  var lo:=minf(start,end)+pass_dir*35.-CampaignHive.BLAST_RADIUS-28.
  var hi:=maxf(start,end)+pass_dir*35.+CampaignHive.BLAST_RADIUS+28.
  if x>lo and x<hi:return -pass_dir if absf(x-lo)>absf(hi-x) and pass_dir<0. else (1. if hi-x<x-lo else -1.)
 return 0.
func junction_inputs(w: AionCampaignWorld, leaf: String) -> Vector3:
 var foot:=CampaignRoutes.foot(w)
 var upper:=leaf in ["terrace","roots"] if w.section=="fork_one" else leaf=="terrace"
 var inputs:=Vector3(1.,0.,0.)
 if upper and w.grounded() and foot.y>CampaignRoutes.UPPER_FLOOR+1.:
  var next_step:=Rect2()
  var stairs:=CampaignRoutes.WALKWAYS if w.section=="fork_one" else CampaignRoutes.SERVICE_WALKWAYS
  for step: Rect2 in stairs:
   if foot.y-step.position.y>1. and foot.y-step.position.y<=105.:
    if next_step.size==Vector2.ZERO or step.position.y>next_step.position.y:next_step=step
  if next_step.size!=Vector2.ZERO:
   if foot.x>next_step.end.x-30.:inputs.x=-1.
   elif foot.x>=next_step.position.x-62.:inputs.z=1.
 elif not upper and w.section=="fork_two" and not CampaignRoutes.hatch_open(w) and foot.x>CampaignRoutes.HATCH_LOCK_X+150.:
  inputs.x=-1. # Ran past the root lock: turn back and shoot it open.
 elif not upper and w.section=="fork_one":
  inputs.y=1. if foot.x>620. and foot.x<1208. and foot.y>35. else 0.
  # Jump once clear of the crawlway; Down+Jump inside it is a drop, not a jump.
  if leaf=="causeway" and foot.x>=1212. and foot.y>2. and w.grounded():inputs.z=1.;inputs.y=0.
 return inputs

func expected_stages(leaf: String) -> Array:
 var path:=["shore","quay","fork_one"]
 if leaf in ["roots","terrace"]:path.append_array(["canopy","fork_two"])
 path.append_array([leaf,"relay","arena"])
 return path

func run() -> void:
 var heroes: Array=AionCampaignWorld.HEROES
 if OS.get_environment("AION_PLAY_HERO")!="":heroes=[OS.get_environment("AION_PLAY_HERO")]
 var leaves: Array=["water","causeway","terrace","roots"]
 if OS.get_environment("AION_PLAY_ROUTE")!="":leaves=[OS.get_environment("AION_PLAY_ROUTE")]
 for hero in heroes:
  for leaf in leaves:results.append(run_case(hero,leaf))
 var output:=OS.get_environment("AION_PLAY_RESULTS")
 if output!="":var file:=FileAccess.open(output,FileAccess.WRITE);file.store_string(JSON.stringify(results,"  "))
 var failed:=results.filter(func(r):return not bool(r.completed) or r.stages!=expected_stages(r.route)).size()
 print("RESULT: %d model route completions, %d failures" % [results.size(),failed]);quit(1 if failed else 0)
