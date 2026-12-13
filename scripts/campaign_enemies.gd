class_name CampaignEnemies
extends RefCounted

const CROW_WARNING_SECONDS := .90
const CROW_DIVE_SECONDS := .95
const CROW_WARNING_GAP := .45
const CROW_DIVE_OFFSET := Vector2(0., -25.)
const CROW_DIVE_RADIUS := 35.
const CROW_VISIBLE_MARGIN := 12.
const CROW_FIXTURE_RANGE := Vector2(520., 285.)
const CROW_REJOIN_SECONDS := .28

static func crow_descending(e: Dictionary) -> bool:
	return float(e.get("dive", 0.)) > float(e.get("dive_duration", CROW_DIVE_SECONDS)) * .5

static func crow_committed(e: Dictionary) -> bool:
	return not bool(e.defeated) and (float(e.windup) > 0. or float(e.get("dive", 0.)) > 0.)

static func crow_visible(w, e: Dictionary) -> bool:
	var bird := Vector2(float(e.x), float(e.y))
	var mark: Vector2 = w.player + CROW_DIVE_OFFSET
	if w.recovery_view.has_area():
		var readable: Rect2 = w.recovery_view.grow(-CROW_VISIBLE_MARGIN)
		return readable.has_area() and readable.has_point(bird) and readable.has_point(mark)
	# Model tests and initial demo ticks have no live camera yet.
	var offset := (bird - mark).abs()
	return offset.x <= CROW_FIXTURE_RANGE.x and offset.y <= CROW_FIXTURE_RANGE.y

static func cancel_crow_commit(e: Dictionary) -> void:
	if float(e.get("dive", 0.)) > 0. and not bool(e.defeated):
		e.crow_rejoin = Vector3(float(e.x), float(e.y), float(e.age))
	e.windup = 0.
	e.dive = 0.
	e.flash = 0.
	e.erase("dive_aim")
	e.erase("dive_last")

static func step_crow_schedule(w, dt: float) -> void:
	var lead: Dictionary = {}
	var commitments := 0
	var lead_priority := -1
	for e: Dictionary in w.enemies:
		if e.kind != "crow": continue
		if e.has("crow_gap"):
			e.crow_gap = maxf(0., float(e.crow_gap) - dt)
			if float(e.crow_gap) <= .000001: e.erase("crow_gap")
		if bool(e.defeated):
			if crow_descending(e): e.crow_gap = CROW_WARNING_GAP
			if float(e.windup) > 0. or float(e.get("dive", 0.)) > 0.: cancel_crow_commit(e)
			continue
		if not crow_committed(e): continue
		commitments += 1
		# Legacy snapshots can contain a whole flock already committed. Keep
		# the committed strike over a return, then a return over a preparation.
		var priority := 2 if crow_descending(e) else int(float(e.get("dive", 0.)) > 0.)
		if priority > lead_priority:
			lead_priority = priority
			lead = e
	if commitments <= 1: return
	for e: Dictionary in w.enemies:
		if e.kind == "crow" and e.id != lead.id and crow_committed(e): cancel_crow_commit(e)

static func crow_can_warn(w, e: Dictionary) -> bool:
	if w.state != "playing" or not crow_visible(w, e): return false
	if w.section=="fork_one" and (w.player.x<CampaignRoutes.UPPER_CROW_APPROACH or w.player.y> -62.):return false
	for other: Dictionary in w.enemies:
		if other.kind != "crow": continue
		if float(other.get("crow_gap", 0.)) > 0. or (other.id != e.id and crow_committed(other)): return false
	return true

static func aim_crow_dive(w, e: Dictionary) -> void:
	e.dive_aim = w.player + CROW_DIVE_OFFSET
	e.facing = -1 if Vector2(e.dive_aim).x < float(e.x) else 1

static func start_crow_dive(w, e: Dictionary) -> void:
	e.dive = CROW_DIVE_SECONDS
	e.dive_duration = CROW_DIVE_SECONDS
	e.dive_start = Vector2(float(e.x), float(e.y))
	e.dive_target = e.get("dive_aim", w.player + CROW_DIVE_OFFSET)
	e.erase("dive_aim")

static func crow_set_position(e: Dictionary, point: Vector2) -> void:
	var dx := point.x - float(e.x)
	if absf(dx) > .05: e.facing = -1 if dx < 0. else 1
	e.x = point.x
	e.y = point.y

static func flight_height(e: Dictionary) -> float:
	return float(e.home.y) + sin(float(e.age) * 2.2) * 20.

static func step_crow(w, e: Dictionary, dt: float) -> void:
	if float(e.get("dive", 0.)) > 0.:
		e.wait = float(e.wait) - dt
		step_crow_dive(w, e, dt)
		return
	if step_crow_rebound(e):
		e.wait = float(e.wait) - dt
		return
	if e.has("crow_rejoin"):
		var root: Vector3 = e.crow_rejoin
		var progress := clampf((float(e.age) - root.z) / CROW_REJOIN_SECONDS, 0., 1.)
		e.y = lerpf(root.y, flight_height(e), smoothstep(0., 1., progress))
		if progress >= 1.: e.erase("crow_rejoin")
		return
	if float(e.windup) > 0.:
		if not e.has("dive_aim"):
			# An older unmarked warning gets its full readable tell on resume.
			aim_crow_dive(w, e)
			e.windup = CROW_WARNING_SECONDS
		e.windup = maxf(0., float(e.windup) - dt)
		if float(e.windup) <= .000001:
			e.windup = 0.
			w.enemy_shot(e)
			e.attacks = int(e.attacks) + 1
			e.wait = 2.2 + float(int(e.attacks) % 3) * .25
		return
	var dx: float = w.player.x - float(e.x)
	e.facing = -1 if dx < 0. else 1
	e.y = flight_height(e)
	if absf(dx) > 240.: e.x = float(e.x) + signf(dx) * 82. * dt
	e.wait = maxf(0., float(e.wait) - dt)
	if float(e.wait) <= 0. and absf(dx) < 600. and crow_can_warn(w, e):
		e.windup = CROW_WARNING_SECONDS
		aim_crow_dive(w, e)

static func step_crow_rebound(e: Dictionary) -> bool:
	var contact: Vector2 = e.get("roof_deflection", Vector2.INF)
	var elapsed := float(e.age) - float(e.get("roof_deflection_age", -10.))
	if not contact.is_finite() or elapsed > CampaignRoutes.ROOF_DEFLECTION_SECONDS: return false
	var progress := clampf(elapsed / CampaignRoutes.ROOF_DEFLECTION_SECONDS, 0., 1.)
	var from := contact - Vector2(0., 14.)
	var direction := -1. if Vector2(e.dive_target).x > Vector2(e.dive_start).x else 1.
	var retreat := Vector2(contact.x + direction * 56., flight_height(e))
	crow_set_position(e, from.lerp(retreat, smoothstep(0., 1., progress)))
	return true

static func step_crow_dive(w, e: Dictionary, dt: float) -> void:
	var duration: float = e.get("dive_duration", CROW_DIVE_SECONDS)
	var inbound := crow_descending(e)
	var from: Vector2 = e.get("dive_last", e.dive_start)
	var target: Vector2 = e.dive_target
	e.dive = maxf(0., float(e.dive) - dt)
	var phase := 1. - float(e.dive) / duration
	var direction := -1. if target.x > Vector2(e.dive_start).x else 1.
	var retreat := Vector2(target.x + direction * 65., flight_height(e))
	var hit_end := Vector2(e.dive_start).lerp(target, minf(1., phase * 2.))
	var point := hit_end if phase < .5 else target.lerp(retreat, (phase - .5) * 2.)
	if inbound and CampaignRoutes.stop_crow_dive_at_roof(w, e, hit_end):
		var contact: Vector2 = e.roof_deflection
		hit_end = contact - Vector2(0., 14.)
		point = hit_end
		e.dive = 0.
		e.wait = maxf(float(e.wait), 1.35)
	if inbound and not crow_descending(e): e.crow_gap = CROW_WARNING_GAP
	crow_set_position(e, point)
	if e.dive > 0.: e.dive_last = point
	else: e.erase("dive_last")
	if inbound and w.state == "playing" and not CampaignRoutes.crow_sheltered(w, w.player):
		var centre: Vector2 = w.player + CROW_DIVE_OFFSET
		var closest := Geometry2D.get_closest_point_to_segment(centre, from, hit_end)
		if closest.distance_squared_to(centre) < CROW_DIVE_RADIUS * CROW_DIVE_RADIUS:
			w.enemy_body_hit(e)

static func crow_strike_remaining(w, e: Dictionary) -> PackedVector2Array:
	var bird := Vector2(float(e.x), float(e.y))
	var target: Vector2
	if crow_descending(e):
		bird = e.get("dive_last", bird)
		target = e.get("dive_target", bird)
	elif float(e.windup) > 0.:
		target = e.get("dive_aim", w.player + CROW_DIVE_OFFSET)
	else:
		return PackedVector2Array()
	var roof := CampaignRoutes.crow_roof_contact(w, bird, target)
	if roof.is_finite(): target = roof - Vector2(0., 14.)
	return PackedVector2Array([bird, target])

## New roles retain one normal HP. Armoured machines and guardians are separate.
## 0.32.0: Explicit 4-stage readability cycle (telegraph -> active -> recovery -> reposition).
## Timings are rule constants; Sol 6.2 art must match these windows rather than alter them.
const ROLE_TIMING := {
	"leech":{"windup":0.75,"recover":0.55},
	"hopper":{"windup":0.70,"recover":0.50},
	"siphon":{"windup":0.90,"recover":0.60},
	"kite":{"windup":0.80,"recover":0.55},
	"mirror":{"windup":0.95,"recover":0.70},
	"vine":{"windup":0.95,"recover":0.65},
	"burrow":{"windup":0.65,"recover":0.55},
	"conductor":{"windup":0.95,"recover":0.65},
	"mimic":{"windup":0.80,"recover":0.60},
	"sweeper":{"windup":1.00,"recover":0.75},
	"glider":{"windup":0.95,"recover":0.70},
	"borer":{"windup":1.00,"recover":0.80},
	"patrol":{"windup":0.95,"recover":0.70}
}

static func timing_for(e: Dictionary) -> Dictionary:
	if CampaignWardens.applies(e):return CampaignWardens.TIMING[CampaignWardens.role(e)]
	if bool(e.get("mini",false)):return {"windup":0.90,"recover":0.55}
	return ROLE_TIMING.get(str(e.get("kind","")),{"windup":0.85,"recover":0.55})

static func hidden(e: Dictionary) -> bool:
	# Once surfaced for an attack, the burrow commits through the complete
	# readable attack and punish interval. Its age/ambush clock keeps running.
	return e.kind=="burrow" and fmod(float(e.age),4.)<1.4 and float(e.get("windup",0.))<=0. and active_time(e)<=0. and float(e.get("recover",0.))<=0.

static func shot(w,e: Dictionary,offset: float=0.,height: float=-35.,speed: float=220.) -> void:
	var origin:=Vector2(float(e.x),float(e.y)+height)
	var direction: Vector2=(w.player+Vector2(0,-36)-origin).normalized().rotated(offset)
	w.bullets.append({"p":origin,"v":direction*speed,"owner":"enemy","age":0.,"kind":"seed","damage":1,"pierce":0,"hit":[]})

static func vine_sweep(e: Dictionary) -> Rect2:
	return Rect2(float(e.x)-210.,float(e.y)-85.,420.,140.)

const RELEASE_SECONDS := .45
const LUNGES := {"leech": .65, "burrow": .55, "mimic": .6, "borer": .9}

static func attack(w,e: Dictionary) -> void:
	if CampaignWardens.applies(e):
		CampaignWardens.release(w,e)
		return
	var timing: Dictionary=timing_for(e)
	e.flash=RELEASE_SECONDS;e.attacks=int(e.attacks)+1;e.recover=float(timing.recover)
	w.pending_events.append("guardian" if bool(e.mini) else "enemy_shot")
	var kind: String=e.kind
	if bool(e.mini):
		var role: String=e.get("mini_role","current_guard")
		if role=="current_guard":
			if int(e.attacks)%2==0:
				for angle in [-.25,0.,.25]:shot(w,e,angle)
			else:w.bullets.append({"p":Vector2(float(e.x),-18.),"v":Vector2(-260.,0.),"owner":"enemy","age":0.,"kind":"wave","damage":1,"pierce":0,"hit":[]})
		elif role=="terrace_guard":
			for surface in w.platforms:
				if absf(surface.position.x-float(e.x))<450.:w.platform_timers[surface.position.x]=1.5;break
			if int(e.attacks)%2==0:
				for angle in [-.35,0.,.35]:shot(w,e,angle,-90.)
			else:
				w.hazards.append({"id":str(e.id)+":vine:"+str(e.attacks),"kind":"vines","x":w.player.x,"clock":2.7,"phase":2.7,"warn":true,"once":true})
		else:
			var high: bool=int(e.attacks)%2==0
			w.bullets.append({"p":Vector2(float(e.x),-115. if high else -16.),"v":Vector2(-280.,0.),"owner":"enemy","age":0.,"kind":"wave","damage":1,"pierce":0,"hit":[]})
		return
	match kind:
		"leech", "burrow", "borer":e.lunge=LUNGES[kind]
		"hopper":e.leap=.8;e.leap_duration=.8
		"siphon":
			for o in w.objects:
				if o.kind=="lamp" and absf(float(o.x)-float(e.x))<300.:o.active=false;w.activated.erase(str(o.id))
			shot(w,e,0.,-15.,170.)
		"kite":
			shot(w,e,-.20,-12.,245.);shot(w,e,.20,-12.,245.)
		"mirror":shot(w,e,0.,-25.,185.)
		"vine":
			e.sweep=.45
			if vine_sweep(e).has_point(CampaignRoutes.foot(w)):w.damage_player()
		"conductor":
			e.buff_pulse=.5
			for other in w.enemies:
				if other!=e and not bool(other.defeated) and absf(float(other.x)-float(e.x))<300.:other.energised=2.
			shot(w,e)
		"mimic":e.leap=LUNGES[kind];e.leap_duration=e.leap;e.lunge=e.leap
		"sweeper":
			for angle in [-.18,0.,.18]:shot(w,e,angle,-40.,210.)
		"glider":shot(w,e,-.25);shot(w,e,.25)
		"patrol":
			shot(w,e,0.,-95. if int(e.attacks)%2==0 else -20.,260.)

static func active_time(e: Dictionary) -> float:
	if e.has("warden"):return CampaignWardens.active_time(e)
	return maxf(float(e.get("lunge",0.)),maxf(float(e.get("leap",0.)),float(e.get("sweep",0.))))

static func step(w,e: Dictionary,dt: float) -> bool:
	if CampaignWardens.applies(e):
		CampaignWardens.step(w,e,dt)
		return true
	var kind: String=e.kind
	if not CampaignContent.NEW_ENEMIES.has(kind) and kind not in CampaignContent.HEAVIES and not bool(e.mini):return false
	var spec: Dictionary=CampaignContent.NEW_ENEMIES.get(kind,{"speed":45.,"range":500.})
	var timing: Dictionary=timing_for(e)
	var dx: float=w.player.x-float(e.x)
	var flying: bool=CampaignContent.flying(kind)
	var is_hidden: bool=hidden(e)
	if kind=="burrow":
		var cycle: float=fmod(float(e.age),4.)
		e.emerge_warn=is_hidden and cycle>=0.95 and cycle<1.4
	# Recovery is reserved by attack(), but its clock starts only once the
	# longest active action ends. Spend a boundary-crossing tick once only.
	var active_before: float=active_time(e)
	var lunge_before: float=float(e.get("lunge",0.))
	var recovery_before: float=float(e.get("recover",0.))
	for key in ["lunge","leap","sweep","energised","buff_pulse"]:
		e[key]=maxf(0.,float(e.get(key,0.))-dt)
	e.recover=maxf(0.,recovery_before-maxf(0.,dt-active_before))
	var recovering: bool=recovery_before>0. and active_time(e)<=0.
	var active_dt: float=minf(dt,active_before)
	if flying:
		e.y=float(e.home.y)+sin(float(e.age)*(3. if kind=="kite" else 1.5))*28.
	if absf(dx)>180. and kind not in ["mirror","vine","conductor"] and not is_hidden and not recovering:
		var candidate: float=float(e.x)+signf(dx)*float(spec.speed)*dt
		if flying or CampaignGround.has_floor(w.floor_at(candidate)):e.x=candidate
	if lunge_before>0.:
		var next: float=float(e.x)+signf(dx)*(230. if kind!="borer" else 270.)*minf(active_dt,lunge_before)
		if CampaignGround.has_floor(w.floor_at(next)):e.x=next
	var support: float=w.floor_at(float(e.x))
	if not flying and CampaignGround.PROFILES.has(w.section) and CampaignGround.has_floor(support):e.y=support
	if kind=="hopper" and not recovering:e.y=support-absf(sin(float(e.age)*3.))*85.
	if float(e.leap)>0.:
		var leap_duration: float=float(e.get("leap_duration",.6 if kind=="mimic" else .8))
		var leap_phase: float=clampf(1.-float(e.leap)/leap_duration,0.,1.)
		e.y=(support if CampaignGround.has_floor(support) else float(e.home.y))-sin(leap_phase*PI)*100.
	if recovering and not flying:e.y=support if CampaignGround.has_floor(support) else float(e.home.y)
	if is_hidden:e.y=support if CampaignGround.has_floor(support) else float(e.home.y)
	# Prevent instant spawn-frame contact hits and reward attacking during recovery.
	var active_contact: bool=float(e.age)>0.45 and (not recovering or float(e.get("lunge",0.))>0. or float(e.get("leap",0.))>0.)
	if w.state=="playing" and active_contact and absf(w.player.x-float(e.x))<38. and absf(w.player.y-float(e.y))<55. and not is_hidden:
		var hurt_before: float=w.hurt_time
		w.enemy_body_hit(e)
		# Only a bite that lands slows; i-frames, a shield or a sprint keep pace.
		if kind=="leech" and float(w.hurt_time)>hurt_before:w.buffs.slow=2.
	# The attack and punish interval own their full ticks, including the
	# final recovery tick. Reposition/windup cannot run concurrently.
	if active_before>0. or recovery_before>0.:return true
	if float(e.windup)>0.:
		e.windup=maxf(0.,float(e.windup)-dt)
		if float(e.windup)==0.:attack(w,e);e.wait=2.1 if not bool(e.mini) else 1.8
	elif not recovering:
		e.wait=float(e.wait)-dt*(1.4 if float(e.energised)>0. else 1.)
		# Keep telegraph starts within readable onscreen distance.
		if float(e.wait)<=0. and absf(dx)<minf(float(spec.range),520.) and not is_hidden:
			e.windup=float(timing.windup)
	return true
