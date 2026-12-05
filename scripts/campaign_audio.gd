class_name CampaignAudio
extends RefCounted
## Campaign sound playback: region music, weapon and chain voices, synthesized
## and authored effects, and the world-event to sound dispatch. Every player
## node, cache and timer stays on the AionCampaignGame host, so tests and the
## browser bridge keep reading them there.

const SYNTH_PITCH := {
	"melee":210.,"grenade":350.,"blast":75.,"pickup":880.,"rescue":660.,"hurt":140.,"cut":1050.,
	"rescue_gift":990.,"gift_drop":780.,"npc_contact":920.,"secret":740.,"mechanism":320.,
	"enemy_shot":280.,"guardian":190.,"boss_attack":110.,"boss_port":310.,"boss_wave":68.,
	"boss_beam":424.,"complete":1040.,"menu_focus":440.,"menu_confirm":730.,"mission_start":620.,
	"victory":1180.,"checkpoint":820.,"continue_tick":385.
}
## World events that play the effect of the same name.
const NAMED_EVENTS := [
	"melee","grenade","grenade_bounce","grenade_blast","hero_roll","hero_tongue","hero_contact",
	"sprint_ignite","blast","pickup","rescue","hurt","cut","rescue_gift","gift_drop","npc_contact",
	"secret","mechanism","enemy_shot","scout_shot","lob_throw","guardian","boss_attack","boss_port",
	"boss_wave","boss_beam","boss_charge_warning","complete","checkpoint","enemy","armour_hit",
	"shield_hit"
]

## Plays the sound a pending world event asks for.
static func dispatch(host: AionCampaignGame,event: String) -> void:
	if event in ["vehicle_impact","vehicle_wreck"]:
		if event=="vehicle_impact":host.release_all()
		host.sound("hurt" if event=="vehicle_impact" else "blast")
	if event.begins_with("chain:"):sound_chain(host,int(event.trim_prefix("chain:")))
	elif event.begins_with("shot:"):sound_weapon(host,event.trim_prefix("shot:"))
	elif event=="medal":host.sound("secret")
	elif event=="rocket_impact" or AionCampaignGame.ENCOUNTER_SOUNDS.has(event):host.sound(event)
	elif event in NAMED_EVENTS:host.sound(event)

static func update_ambient(host: AionCampaignGame) -> void:
	var world:=host.world
	if not host.audio_enabled:
		if host.ambient_started and is_instance_valid(host.ambient):host.ambient.stop()
		if is_instance_valid(host.weapon_voice) and host.weapon_voice.playing:host.weapon_voice.stop()
		host.ambient_started=false
		return
	var key: String="workshop" if host.workshop!=null else AionCampaignGame.REGION_MUSIC.get(world.section,"forest")
	if world.section=="arena" and bool(world.boss.get("engaged",false)):key="boss-battle"
	if not is_instance_valid(host.ambient):
		host.ambient=AudioStreamPlayer.new()
		host.ambient.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		host.add_child(host.ambient)
	if host.ambient_key!=key:
		host.ambient.stop();host.ambient_started=false
		if not AionCampaignGame.ambient_cache.has(key):
			var track: AudioStreamOggVorbis=load("res://assets/audio/mission1-"+key+".ogg").duplicate()
			track.loop=true
			AionCampaignGame.ambient_cache[key]=track
		host.ambient.stream=AionCampaignGame.ambient_cache[key];host.ambient_key=key
	var music_gain:=.23 if key=="boss-battle" else (.16 if key=="workshop" else .20)
	if world.completed:music_gain*=1.-smoothstep(0.,CampaignBossPressure.VICTORY_SECONDS,world.victory_time)
	host.ambient.volume_db=linear_to_db(maxf(.001,host.audio_volume*music_gain))
	# Web sample playback does not provide a reliable frame-by-frame playing
	# signal for a paused/looping source. Start once at a track/unmute boundary.
	if not host.ambient_started:
		host.ambient.play();host.ambient_started=true;host.ambient_starts+=1
	var held_back: bool=world.state in ["briefing","paused","dead","complete"]
	host.ambient.stream_paused=not host.application_active or host.menu_kind!="" or held_back

static func sound_weapon(host: AionCampaignGame,kind: String) -> void:
	if not host.audio_enabled:return
	if not is_instance_valid(host.weapon_voice):
		host.weapon_voice=AudioStreamPlayer.new()
		host.weapon_voice.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
		host.add_child(host.weapon_voice)
	host.weapon_voice.stream=AionCampaignGame.WEAPON_SOUNDS.get(kind,AionCampaignGame.WEAPON_SOUNDS.pistol)
	host.weapon_voice.volume_db=linear_to_db(maxf(.001,host.audio_volume*.75))
	host.weapon_voice.play()

## A short two-note chime whose pitch rises a whole tone per chain step.
static func sound_chain(host: AionCampaignGame,step: int) -> void:
	if not host.audio_enabled:return
	var key:="chain_%d"%clampi(step,2,CampaignStyle.CHIME_STEPS+1)
	if not host.sound_cache.has(key):
		var base: float=660.*pow(2.,float(clampi(step,2,CampaignStyle.CHIME_STEPS+1)-2)*2./12.)
		var count:=1900;var bytes:=PackedByteArray();bytes.resize(count*2)
		for i in count:
			var phase: float=float(i)/22050.;var envelope: float=pow(1.-float(i)/count,2.)
			var pitch: float=base if i<count*.4 else base*1.5
			bytes.encode_s16(i*2,int(sin(phase*pitch*TAU)*envelope*.16*32700.))
		host.sound_cache[key]=wav(bytes)
	if host.voices.is_empty():return
	for voice in host.voices:
		if not voice.playing:
			voice.stream=host.sound_cache[key];voice.volume_db=linear_to_db(maxf(.001,host.audio_volume));voice.play()
			break

static func wav(bytes: PackedByteArray) -> AudioStreamWAV:
	var stream:=AudioStreamWAV.new();stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.mix_rate=22050;stream.data=bytes
	return stream

static func sound(host: AionCampaignGame,event: String) -> void:
	if not host.audio_enabled:return
	if event in ["enemy","armour_hit"]:
		if host.defeat_sound_wait>0.:return
		host.defeat_sound_wait=.055
	if host.voices.is_empty():
		for i in 6:
			var voice:=AudioStreamPlayer.new();voice.playback_type=AudioServer.PLAYBACK_TYPE_STREAM
			host.add_child(voice);host.voices.append(voice)
	if not host.sound_cache.has(event):
		if AionCampaignGame.GRENADE_SOUNDS.has(event):host.sound_cache[event]=AionCampaignGame.GRENADE_SOUNDS[event]
		elif AionCampaignGame.ENCOUNTER_SOUNDS.has(event):host.sound_cache[event]=load(AionCampaignGame.ENCOUNTER_SOUNDS[event])
		else:
			var bytes:=PackedByteArray();var count:=3600 if event in ["blast","hurt"] else (2400 if event in ["enemy","armour_hit"] else 1400)
			var pitch: float=SYNTH_PITCH.get(event,660.)
			if event.begins_with("boss_"):count=4500 if event=="boss_wave" else 2800
			if event=="enemy":pitch=180.
			elif event=="armour_hit":pitch=1140.
			elif event=="scout_shot":pitch=410.;count=1400
			elif event=="lob_throw":pitch=155.;count=2800
			elif event=="tally_tick":pitch=990.;count=850
			elif event=="shield_hit":pitch=875.;count=2600
			bytes.resize(count*2)
			for i in count:
				var phase: float=float(i)/22050.;var envelope: float=pow(1.-float(i)/count,2.)
				var sample:=sin(phase*pitch*TAU*(1.-float(i)/count*.4))*envelope*.22
				if event=="enemy":sample=(sin(phase*180.*TAU)*.6+sin(phase*73.*TAU)*.4)*envelope*.26
				elif event=="armour_hit":sample=(sin(phase*1140.*TAU)*.6+sin(phase*1733.*TAU)*.4)*envelope*.20
				bytes.encode_s16(i*2,int(sample*32700.))
			host.sound_cache[event]=wav(bytes)
	for voice in host.voices:
		if not voice.playing:
			voice.stream=host.sound_cache[event];voice.volume_db=linear_to_db(maxf(.001,host.audio_volume));voice.play()
			break
	if event=="hurt" and host.pad.haptics:
		for id in Input.get_connected_joypads():Input.start_joy_vibration(id,.2,.35,.1)
