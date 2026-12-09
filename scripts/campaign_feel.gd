class_name CampaignFeel
extends RefCounted
## Campaign game feel: hit-stop, screen shake, haptics and the fading sprint
## hint. Presentation only. The world never reads any of this: hit-stop is the
## host skipping whole world steps on real time, shake is a draw offset inside
## AionCampaignView._draw, and haptics are output. Every timer stays on the
## AionCampaignGame host, like CampaignAudio.

## Hit-stop lengths in seconds of real time.
const STOP_KILL := .035
const STOP_HEAVY := .06
const STOP_HURT := .07
const STOP_BOSS := .11
## One freeze never holds the world longer than this, however many requests merge into it.
const STOP_MAX := .12
## After a freeze starts, ordinary requests wait at least this long (boss breaks do not).
const STOP_GAP := .18
## Shake: [amplitude in scene units, seconds]. Decays quadratically to exactly zero.
const SHAKE := {
	"grenade":[5.,.22],"hurt":[4.,.18],"big_kill":[4.5,.22],"wreck":[5.,.25],
	"boss_wave":[4.,.24],"boss_echo":[2.5,.2],"boss_attack":[3.,.2],"boss_eruption":[3.5,.25],
	"boss_break":[7.,.35],"boss_death":[8.,.45]
}
const SHAKE_MAX := 8.
## Haptics: [weak motor, strong motor, seconds, handheld milliseconds, handheld amplitude].
const RUMBLE := {
	"hurt":[.2,.35,.1,60,.5],"grenade":[.3,.25,.12,50,.4],"boss":[.35,.5,.18,90,.6]
}
const HAPTIC_GAP := .1
## The touch sprint hint leaves after the first sprint or this much play.
const HINT_SECONDS := 8.
const HINT_FADE := .6

## Hit-stop and shake follow the decorative-motion settings; reduced motion turns both off.
static func motion_on(host: AionCampaignGame) -> bool:
	return host.feel_enabled and host.motion_enabled and not host.options.reduced_motion

static func shake_on(host: AionCampaignGame) -> bool:
	return motion_on(host) and host.effects_enabled

static func reset(host: AionCampaignGame) -> void:
	host.impact_hold=0.;host.impact_cooldown=0.;host.impact_spent=0.
	host.shake_time=0.;host.shake_length=0.;host.shake_amp=0.

## Asks for a freeze of `seconds`. A stronger request while a freeze is held
## lengthens that freeze to its own length (never past STOP_MAX in total); any
## other request waits out STOP_GAP unless it is a boss break.
static func stop(host: AionCampaignGame,seconds: float) -> void:
	if not motion_on(host) or seconds<=0.:return
	if host.impact_hold>0.:
		# The held freeze grows to the strongest request; repeats do not stack.
		host.impact_hold=clampf(maxf(host.impact_hold,seconds-host.impact_spent),0.,maxf(0.,STOP_MAX-host.impact_spent))
		host.impact_cooldown=maxf(host.impact_cooldown,host.impact_hold+.1)
		return
	if host.impact_cooldown>0. and seconds<STOP_BOSS:return
	host.impact_spent=0.
	host.impact_hold=minf(seconds,STOP_MAX)
	host.impact_cooldown=maxf(STOP_GAP,seconds+.1)

## Consumes real time from a held freeze. True means this frame skips the world step.
## A remainder shorter than half a frame is dropped, so each world step keeps
## the frame's whole delta and the world sees the same step sizes with or without feel.
static func hold_frame(host: AionCampaignGame,dt: float) -> bool:
	if host.impact_hold<=0.:return false
	if not motion_on(host):
		host.impact_hold=0.;return false
	var real:=clampf(dt,0.,.1)
	if host.impact_hold<real*.5:
		host.impact_hold=0.;return false
	host.impact_hold=maxf(0.,host.impact_hold-real);host.impact_spent+=real
	return true

## Real-time timers that run every frame, paused or not.
static func tick(host: AionCampaignGame,dt: float) -> void:
	host.impact_cooldown=maxf(0.,host.impact_cooldown-dt)
	host.haptic_wait=maxf(0.,host.haptic_wait-dt)
	if host.shake_time>0.:
		host.shake_time=maxf(0.,host.shake_time-dt);host.shake_clock+=dt
		if host.shake_time<=0.:host.shake_amp=0.
		if is_instance_valid(host.view):host.view.queue_redraw()

static func shake(host: AionCampaignGame,kind: String) -> void:
	if not shake_on(host) or not SHAKE.has(kind):return
	var amplitude: float=minf(float(SHAKE[kind][0]),SHAKE_MAX)
	if amplitude<current_amplitude(host):return
	host.shake_amp=amplitude;host.shake_length=float(SHAKE[kind][1]);host.shake_time=host.shake_length

static func current_amplitude(host: AionCampaignGame) -> float:
	if host.shake_time<=0. or host.shake_length<=0.:return 0.
	var k: float=host.shake_time/host.shake_length
	return host.shake_amp*k*k

## Draw offset in scene units; exactly zero when no shake runs or motion is reduced.
static func offset(host: AionCampaignGame) -> Vector2:
	var amplitude:=current_amplitude(host)
	if amplitude<=0. or not shake_on(host):return Vector2.ZERO
	var c: float=host.shake_clock
	var wobble:=Vector2(sin(c*71.)+.5*sin(c*143.+1.3),cos(c*59.)+.5*sin(c*127.+.4))/1.5
	return wobble*amplitude

static func rumble(host: AionCampaignGame,kind: String) -> void:
	if not host.pad.haptics or host.haptic_wait>0. or not RUMBLE.has(kind):return
	var r: Array=RUMBLE[kind]
	host.haptic_wait=HAPTIC_GAP;host.haptic_pulses+=1
	for id in Input.get_connected_joypads():Input.start_joy_vibration(id,float(r[0]),float(r[1]),float(r[2]))
	if host.touch_mode and handheld(host):Input.vibrate_handheld(int(r[3]),float(r[4]))

## Phones vibrate; on the web only where navigator.vibrate exists (not iOS Safari),
## checked once so an unsupported browser never logs a warning per pulse.
static func handheld(host: AionCampaignGame) -> bool:
	if host.handheld_vibration<0:
		if OS.has_feature("web"):
			host.handheld_vibration=1 if bool(JavaScriptBridge.eval("typeof navigator.vibrate==='function'")) else 0
		else:host.handheld_vibration=1 if OS.has_feature("mobile") else 0
	return host.handheld_vibration==1

## Reacts to one frame of world events. `phase_before` is the boss phase before
## this frame's world step; `step_dt` is that step's delta (0 when none ran).
static func react(host: AionCampaignGame,events: Array,phase_before: int,step_dt: float) -> void:
	if events.is_empty():return
	var w:=host.world
	var freeze:=0.
	var kills:=events.count("enemy")
	if kills>0:
		var big:=big_kill(w,step_dt)
		freeze=STOP_HEAVY if kills>=2 or big or events.has("grenade_blast") else STOP_KILL
		if big:shake(host,"big_kill")
	if events.has("hurt") or events.has("vehicle_impact"):
		freeze=maxf(freeze,STOP_HURT);shake(host,"hurt");rumble(host,"hurt")
	if events.has("grenade_blast"):shake(host,"grenade");rumble(host,"grenade")
	if events.has("vehicle_wreck"):shake(host,"wreck")
	for pair in [["boss_wave","boss_wave"],["boss_wave_echo","boss_echo"],["boss_attack","boss_attack"],["boss_eruption","boss_eruption"]]:
		if events.has(pair[0]):shake(host,pair[1])
	if w.section=="arena":
		if events.has("complete"):
			freeze=maxf(freeze,STOP_BOSS);shake(host,"boss_death");rumble(host,"boss")
		elif phase_before>0 and int(w.boss.get("phase",phase_before))>phase_before:
			freeze=maxf(freeze,STOP_BOSS);shake(host,"boss_break");rumble(host,"boss")
	if freeze>0. and w.state in ["playing","victory","dying"]:stop(host,freeze)

## True when a heavy, mini or hive enemy fell during the last step.
static func big_kill(w: AionCampaignWorld,step_dt: float) -> bool:
	for e in w.enemies:
		if not bool(e.get("defeated",false)) or float(e.get("dead_age",99.))>step_dt+.0001:continue
		if bool(e.get("mini",false)) or bool(e.get("heavy",false)) or str(e.get("kind",""))==CampaignHive.KIND:return true
	return false

## Starts a new run's hint.
static func reset_hint(host: AionCampaignGame) -> void:
	host.hint_play=0.;host.hint_done=false;host.hint_alpha=1.
	apply_hint(host)

## Retires the touch sprint hint after the first real sprint or HINT_SECONDS of
## play (world time, so pauses and menus do not count). It never returns this run.
static func update_hint(host: AionCampaignGame,dt: float,step_dt: float) -> void:
	var w:=host.world
	if not host.hint_done and w.state=="playing" and host.menu_kind=="":
		host.hint_play+=step_dt
		var sprinting: bool=w.boost_held and absf(w.move_axis.x)>.5 and not bool(w.mount.ridden)
		if sprinting or host.hint_play>=HINT_SECONDS:host.hint_done=true
	if host.hint_done and host.hint_alpha>0.:
		var instant: bool=host.options.reduced_motion or not host.motion_enabled
		host.hint_alpha=0. if instant else maxf(0.,host.hint_alpha-dt/HINT_FADE)
		apply_hint(host)

static func apply_hint(host: AionCampaignGame) -> void:
	if not is_instance_valid(host.boost_hint):return
	host.boost_hint.modulate.a=host.hint_alpha
	# Hidden controls leave the accessibility tree and QA reads.
	host.boost_hint.visible=host.hint_alpha>0. and host.workshop==null
