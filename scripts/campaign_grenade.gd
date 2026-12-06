class_name CampaignGrenade
extends RefCounted

## Simulation owns release, fuse, contacts and damage. Drawing never emits events.
const WINDUP := .16
const DURATION := .42
const FUSE := 1.15
const RADIUS := 9.
const ENEMY_BLAST_RADIUS := 150.
const TURRET_BLAST_RADIUS := 135.
const BOSS_BLAST_RADIUS := 200.
const GRAVITY := 780.
const PHYSICS_SLICE := 1. / 120.
const THROW_SPEED := 310.
const UPWARD_SPEED := 430.
const HOLD_TIME := .18
const DEFAULT_ANGLE := atan2(UPWARD_SPEED,THROW_SPEED)
const FORCE_MIN := .60
const FORCE_MAX := 1.30
const ANGLE_MIN := deg_to_rad(15.)
const ANGLE_MAX := deg_to_rad(75.)
const THROW_INHERITANCE := .075
const THROW_INHERITANCE_LIMIT := 25.
# First atlas cell source pixels: the palm grasps the lower opaque shell.
# One rigid registration feeds held rendering and the released physics center.
const PROP_SOURCE_CELL := 443.5
const PROP_DISPLAY_CELL := 52.
const PROP_CENTER_PIXEL := Vector2(238.,241.5)
const PROP_GRIP_PIXEL := Vector2(238.,327.)
const PALM_TO_CENTER := (PROP_CENTER_PIXEL-PROP_GRIP_PIXEL)/PROP_SOURCE_CELL*PROP_DISPLAY_CELL

static func can_press(w) -> bool:
 if w.state!='playing' or w.grenades<=0 or w.grenade_time>0. or w.mount_transition!='' or not w.grenade_throw.is_empty():return false
 if w.hurt_time>0. or w.rescue_time>0. or w.melee_time>0.:return false
 return not MissionHeroAbilities.compact(w)

static func press(w) -> bool:
 if not can_press(w):return false
 var direction: int=(-1 if w.aim_direction.x<0. else 1) if absf(w.aim_direction.x)>.15 else int(w.facing)
 w.grenade_throw={'elapsed':0.,'phase':'windup','direction':direction,'released':false,
  'held':false,'hold_age':0.,'angle':DEFAULT_ANGLE,'force':1.}
 return true

static func prepare(w) -> bool:
 if not press(w):return false
 w.grenade_throw.held=true
 return true

static func aiming(w) -> bool:
 return bool(w.grenade_throw.get('held',false)) and float(w.grenade_throw.hold_age)>=HOLD_TIME

static func choose_aim(w,direction: int,angle: float,force: float) -> void:
 if not aiming(w):return
 w.grenade_throw.direction=direction
 w.grenade_throw.angle=clampf(angle,ANGLE_MIN,ANGLE_MAX)
 w.grenade_throw.force=clampf(force,FORCE_MIN,FORCE_MAX)

static func confirm(w) -> void:
 if not bool(w.grenade_throw.get('held',false)):return
 if w.state!='playing' or w.grenades<=0 or w.hurt_time>0. or w.mount_transition!='' or MissionHeroAbilities.compact(w):
  cancel(w)
  return
 var aimed:=aiming(w)
 w.grenade_throw.held=false
 if aimed or float(w.grenade_throw.elapsed)>=WINDUP:
  w.grenade_throw.elapsed=WINDUP
  _release(w)

static func cancel(w,clear_projectiles: bool=false) -> void:
 # Unreleased grenades were never consumed. A released object remains independent.
 w.grenade_throw.clear()
 if clear_projectiles:w.bombs.clear()

static func frame_at(elapsed: float) -> int:
 var starts: Array=M1HeroActionArt.DATA.data.playback.grenade_throw.frame_starts
 var frame:=0
 for i in starts.size():
  if elapsed>=starts[i]:frame=i
 return frame

static func hand_offset(w,release_pose: bool=false) -> Vector2:
 var throw_state: Dictionary=w.grenade_throw
 var facing: int=int(throw_state.get('direction',w.facing))
 var elapsed: float=WINDUP if release_pose else float(throw_state.get('elapsed',0.))
 var frame: int=frame_at(elapsed)
 # Shared authored hand anchors; hero metadata can supply the exact body grip.
 var anchors: Array[Vector2]=[Vector2(-13,-53),Vector2(-8,-71),Vector2(26,-65),Vector2(34,-51),Vector2(21,-47),Vector2(21,-47)]
 var offset: Vector2=anchors[frame]
 if M1HeroArt.has(str(w.character)):
  # The actual body selector also owns route-specific low tunnel variants.
  # Physics samples that same pose instead of maintaining a second clip map.
  var spec: Dictionary=M1CombatArt.body_spec(w,elapsed)
  var body: Dictionary=M1HeroArt.metrics(str(w.character),str(spec.action),int(spec.frame))
  offset=Vector2(body.get('grenade_hand_local',body.grip_local))
 elif w.crouching():offset.y+=28.
 return (offset+PALM_TO_CENTER)*Vector2(facing,1.)

static func _launch(w) -> Dictionary:
 var action: Dictionary=w.grenade_throw
 var direction: int=int(action.direction)
 var angle: float=action.angle
 var magnitude:=Vector2(THROW_SPEED,UPWARD_SPEED).length()*float(action.force)
 var inheritance:=clampf(w.velocity.x*THROW_INHERITANCE,-THROW_INHERITANCE_LIMIT,THROW_INHERITANCE_LIMIT)
 var velocity:=Vector2(direction*cos(angle)*magnitude+inheritance,-sin(angle)*magnitude)
 return {'kind':'grenade','p':Vector2(w.player)+hand_offset(w,true),'v':velocity,
  'age':0.,'color':w.COLORS[w.character],'angle':0.,'spin':direction*7.,
  'contacts':[],'contact_wait':0.,'exploded':false}

static func _release(w) -> Dictionary:
 var bomb:=_launch(w)
 w.grenade_throw.released=true
 w.grenade_throw.phase='release'
 w.grenades-=1
 w.grenade_time=.55
 w.bombs.append(bomb)
 w.pending_events.append('grenade')
 return bomb

static func step(w,dt: float) -> void:
 if dt<=0. or w.state not in ['playing','continue_offer']:return
 # Existing bombs get this entire tick; a newly released one gets only the
 # portion after release. A coarse update cannot advance its fuse too early.
 for bomb in w.bombs.duplicate():
  if w.completed:break
  _advance_bomb(w,bomb,dt)
 if not w.bombs.is_empty():w.bombs=w.bombs.filter(func(b):return not bool(b.get('exploded',false)))
 if w.state!='playing':cancel(w);return
 if not w.grenade_throw.is_empty() and MissionHeroAbilities.compact(w):cancel(w)
 if w.grenade_throw.is_empty():return
 var action: Dictionary=w.grenade_throw
 if bool(action.held):
  action.hold_age=float(action.hold_age)+dt
  # Hold on the last wind-up cel. The object belongs to the hand until release.
  action.elapsed=minf(float(action.elapsed)+dt,WINDUP-.0001)
  return
 var old_elapsed: float=float(action.elapsed)
 action.elapsed=old_elapsed+dt
 if not bool(action.released) and float(action.elapsed)>=WINDUP:
  if w.grenades<=0:cancel(w);return
  var bomb:=_release(w)
  _advance_bomb(w,bomb,maxf(0.,float(action.elapsed)-maxf(old_elapsed,WINDUP)))
  if bool(bomb.exploded):w.bombs.erase(bomb)
 action.phase='windup' if float(action.elapsed)<WINDUP else ('release' if float(action.elapsed)<.24 else 'recover')
 if float(action.elapsed)>=DURATION:w.grenade_throw.clear()

static func _solid_platforms(w) -> Array[Rect2]:
 var solids: Array[Rect2]=[]
 for platform in w.platforms:
  if not w.disabled_platforms.has(platform.position.x):solids.append(platform.grow(RADIUS))
 if str(w.section)=='fork_one':solids.append(CampaignRoutes.PIER.grow(RADIUS))
 return solids

static func enemy_center(enemy: Dictionary) -> Vector2:
 return Vector2(float(enemy.x),float(enemy.y)-30.)

static func reaches_enemy(enemy: Dictionary,point: Vector2) -> bool:
 return not bool(enemy.defeated) and point.distance_squared_to(enemy_center(enemy))<ENEMY_BLAST_RADIUS*ENEMY_BLAST_RADIUS

static func reaches_boss(w,point: Vector2) -> bool:
 return bool(w.boss.active) and point.distance_squared_to(CampaignBossPressure.body_point(w))<BOSS_BLAST_RADIUS*BOSS_BLAST_RADIUS

static func blast_targets(w,point: Vector2) -> PackedVector2Array:
 var targets:=PackedVector2Array()
 if w.state!="playing":return targets
 for enemy in w.enemies:
  if not reaches_enemy(enemy,point):continue
  if bool(enemy.get("swallowed",false)) or bool(enemy.get("trapped",false)):continue
  if bool(enemy.get("practice",false)) and str(enemy.get("practice_style",""))!="practice_grenade":continue
  if CampaignWardens.applies(enemy) and not CampaignWardens.exposed(enemy):continue
  targets.append(enemy_center(enemy))
 if reaches_boss(w,point) and bool(w.boss.engaged) and CampaignBossPressure.vulnerable(w):
  targets.append(CampaignBossPressure.core_point(w))
 for object in w.objects:
  var contact:=CampaignContent.blast_turret_contact(w,object,point,TURRET_BLAST_RADIUS)
  if contact.is_finite():targets.append(contact)
 return targets

static func preview(w,previous: Dictionary={}) -> Dictionary:
 if not aiming(w):return {}
 var bomb:=_launch(w)
 var solids:=_solid_platforms(w)
 # Compare actual launch and collision inputs. Camera and moving targets are
 # presentation data, so neither invalidates the cached physical path.
 var route_state:=Vector2i.ZERO
 if CampaignRoutes.is_fork(str(w.section)):
  route_state=Vector2i(int(CampaignRoutes.hatch_open(w)),int(CampaignRoutes.pump_open(w)))
 var key: Array=[bomb.p,bomb.v,w.section,solids,w.pits.duplicate(),route_state,w.grenade_throw.angle,w.grenade_throw.force]
 if previous.get("key") == key:return previous
 var points:=PackedVector2Array([bomb.p])
 var first_contact:=Vector2.INF
 var first_normal:=Vector2.ZERO
 for index in roundi(FUSE/PHYSICS_SLICE):
  var normal:=_flight_tick(w,bomb,PHYSICS_SLICE,solids)
  if normal!=Vector2.ZERO and not first_contact.is_finite():
   first_contact=Vector2(bomb.p)-normal*RADIUS
   first_normal=normal
  if index%6==5:points.append(bomb.p)
 if points[-1]!=bomb.p:points.append(bomb.p)
 return {'key':key,'points':points,'contact':first_contact,'normal':first_normal,'blast':bomb.p,
  'angle':float(w.grenade_throw.angle),'force':float(w.grenade_throw.force)}

static func _flight_tick(w,bomb: Dictionary,tick: float,solids: Array[Rect2]) -> Vector2:
 var old: Vector2=bomb.p
 var velocity: Vector2=Vector2(bomb.v)+Vector2(0,GRAVITY*tick)
 var next: Vector2=old+velocity*tick
 var normal:=Vector2.ZERO
 for grown in solids:
  if old.x>grown.position.x+.0001 and old.x<grown.end.x-.0001 and old.y>grown.position.y+.0001 and old.y<grown.end.y-.0001:
   # An extended throw hand can meet a nearby wall. Resolve its nearest
   # solid face instead of letting a just-released bomb cross that wall.
   var distances: Array[float]=[absf(old.x-grown.position.x),absf(old.x-grown.end.x),absf(old.y-grown.position.y),absf(old.y-grown.end.y)]
   var face: int=distances.find(distances.min())
   normal=[Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN][face]
   if face==0:next.x=grown.position.x
   elif face==1:next.x=grown.end.x
   elif face==2:next.y=grown.position.y
   else:next.y=grown.end.y
   break
  if grown.has_point(next):
   if old.y<=grown.position.y:next.y=grown.position.y;normal=Vector2.UP
   elif old.y>=grown.end.y:next.y=grown.end.y;normal=Vector2.DOWN
   elif old.x<=grown.position.x:next.x=grown.position.x;normal=Vector2.LEFT
   else:next.x=grown.end.x;normal=Vector2.RIGHT
   break
 # Real ground support follows route floors, including pits and lower channels.
 if normal==Vector2.ZERO:
  var floor: float=w.floor_at(next.x,old.y+RADIUS)
  var floor_normal:=CampaignGround.normal(w,next.x)
  if CampaignGround.has_floor(floor) and velocity.dot(floor_normal)<0.:
   var previous_floor: float=w.floor_at(old.x,old.y+RADIUS)
   var previous_normal:=CampaignGround.normal(w,old.x)
   var centre_y:=floor+RADIUS/floor_normal.y
   if old.y<=previous_floor+RADIUS/previous_normal.y+.01 and next.y>=centre_y:
    next.y=centre_y;normal=floor_normal
 # Return edge of the lower channel is a real vertical ledge.
 if normal==Vector2.ZERO and CampaignRoutes.is_fork(str(w.section)) and (str(w.section)=='fork_one' or CampaignRoutes.hatch_open(w)):
  var ledge: float=CampaignRoutes.lower_start(w)+RADIUS
  if old.x>=ledge and next.x<ledge and old.y+RADIUS>0.:
   next.x=ledge;normal=Vector2.RIGHT
 if normal!=Vector2.ZERO:
  bomb.impact=absf(velocity.dot(normal))
  if velocity.dot(normal)<0.:velocity=velocity.bounce(normal)*.51
  if normal.y<-.7:
   velocity.x*=.76
   if absf(velocity.y)<62.:velocity.y=0.
  bomb.spin=float(bomb.get('spin',7.))*.72
 bomb.p=next
 bomb.v=velocity
 return normal

static func _advance_bomb(w,bomb: Dictionary,dt: float) -> void:
 if bool(bomb.get('exploded',false)):return
 var remaining:=float(bomb.get('flight_remainder',0.))+dt
 var tick:=minf(PHYSICS_SLICE,FUSE-float(bomb.age))
 if tick<=0. or remaining+.000001<tick:
  bomb.flight_remainder=remaining
  return
 var solids:=_solid_platforms(w)
 while tick>.000001 and remaining+.000001>=tick:
  remaining=maxf(0.,remaining-tick)
  bomb.age=float(bomb.age)+tick
  bomb.contact_wait=maxf(0.,float(bomb.get('contact_wait',0.))-tick)
  for contact in bomb.contacts:contact.age=float(contact.age)+tick
  if not bomb.contacts.is_empty():bomb.contacts=bomb.contacts.filter(func(c):return float(c.age)<.24)
  var normal:=_flight_tick(w,bomb,tick,solids)
  bomb.angle=float(bomb.get('angle',0.))+float(bomb.get('spin',7.))*tick
  if normal!=Vector2.ZERO and float(bomb.impact)>90. and float(bomb.contact_wait)<=0.:
   bomb.contacts.append({'p':Vector2(bomb.p)-normal*RADIUS,'normal':normal,'age':0.,'strength':minf(1.,float(bomb.impact)/430.)})
   bomb.contact_wait=.09
   w.pending_events.append('grenade_bounce')
  tick=minf(PHYSICS_SLICE,FUSE-float(bomb.age))
 bomb.flight_remainder=remaining
 if float(bomb.age)>=FUSE-.00001:
  bomb.exploded=true
  var before: int=w.blasts.size()
  w.explode(bomb)
  # Existing explode remains the only damage owner and retains its balance.
  if w.blasts.size()>before:
   var blast: Dictionary=w.blasts[before]
   blast.kind='grenade';blast.life=.72
  if not w.pending_events.is_empty() and w.pending_events.back()=='blast':w.pending_events[w.pending_events.size()-1]='grenade_blast'
