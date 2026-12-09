class_name CampaignSave
extends RefCounted
## Campaign checkpoint and preference I/O: user://campaign.json with its
## localStorage mirror, the profile merge and records, and user://save.cfg.
## The loaded profile stays in AionCampaignGame.saved.

const PROFILE_KEYS := ["best_score","medals","berries","sections","daily_best","daily_streak","rank_s","cosmetic","cosmetics_seen","performance"]

static func load_checkpoint(host: AionCampaignGame) -> void:
	var content: String=FileAccess.get_file_as_string("user://campaign.json") if FileAccess.file_exists("user://campaign.json") else ""
	if OS.has_feature("web"):
		var mirror = JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('aion.campaign.v1')||''}catch(_){return ''}})()")
		if mirror is String and not mirror.is_empty():content=mirror
	if content.is_empty():return
	var parsed=JSON.parse_string(content)
	if parsed is Dictionary:
		var probe:=AionCampaignWorld.new()
		if probe.restore(parsed):
			if not parsed.get("performance",{}) is Dictionary:parsed.performance={}
			host.saved=parsed;host.restore_cosmetic();return
		# A rejected mission must not take the lifetime profile with it.
		var profile:={"phase":"dead"}
		for key in PROFILE_KEYS:
			if parsed.has(key):profile[key]=parsed[key]
		if not profile.get("performance",{}) is Dictionary:profile.performance={}
		if profile.size()>1:host.saved=profile;host.restore_cosmetic()
	host.checkpoint_invalid=true

static func save_checkpoint(host: AionCampaignGame) -> void:
	if host.workshop!=null:return
	# Practice never writes a mission snapshot; only earned medals and strawberries.
	if host.practice_section!="":CampaignPractice.save_profile(host);return
	var data:=host.world.snapshot()
	var previous_best:=int(host.saved.get("best_score",0))
	data.best_score=maxi(previous_best,host.world.score if host.world.completed else 0)
	# "New best" sits next to the overall Best line, so only that record counts.
	if host.world.completed and host.world.score>previous_best:host.new_best=true
	var records: Dictionary=Dictionary(host.saved.get("performance",{})).duplicate(true)
	if host.world.completed:
		var route_key: String="/".join(host.world.route)
		for key in ["hero:"+host.world.character,"route:"+route_key]:
			var record: Dictionary=Dictionary(records.get(key,{}))
			record.score=maxi(host.world.score,int(record.get("score",0)))
			record.time=minf(host.world.time,float(record.get("time",host.world.time)))
			record.rescues=maxi(host.world.life_rescues(),int(record.get("rescues",0)))
			record.losses=mini(host.world.losses,int(record.get("losses",host.world.losses)))
			records[key]=record
	data.performance=records
	CampaignProgress.merge_profile(host.saved,host.world,data)
	host.save_ok=write_save(JSON.stringify(data))
	if host.save_ok:host.saved=data.duplicate(true)

static func write_save(content: String) -> bool:
	var file:=FileAccess.open("user://campaign.tmp",FileAccess.WRITE)
	var disk_ok:=false
	if file!=null:
		file.store_string(content);file.flush();disk_ok=file.get_error()==OK;file.close()
		if disk_ok:disk_ok=DirAccess.rename_absolute("user://campaign.tmp","user://campaign.json")==OK
	var mirror_ok:=false
	if OS.has_feature("web"):
		var quoted:=JSON.stringify(content)
		var script:="(()=>{try{localStorage.setItem('aion.campaign.v1',"+quoted+");"
		script+="return localStorage.getItem('aion.campaign.v1')==="+quoted+"}catch(_){return false}})()"
		mirror_ok=bool(JavaScriptBridge.eval(script))
		JavaScriptBridge.force_fs_sync()
	return disk_ok or mirror_ok

## Writes profile-only changes (style choice, announced styles) into the saved
## checkpoint as it is, without touching the mission state it holds.
static func persist_profile(host: AionCampaignGame) -> bool:
	if host.saved.is_empty() or host.workshop!=null:return false
	return write_save(JSON.stringify(host.saved))

static func persist_preferences(cfg: ConfigFile) -> bool:
	# Use the same revisioned browser recovery channel as the main menu, so a
	# quick reload cannot lose a language choice before asynchronous IDBFS sync.
	var revision:=maxi(int(cfg.get_value("meta","revision",0))+1,int(Time.get_unix_time_from_system()*1000.))
	cfg.set_value("meta","schema",1);cfg.set_value("meta","revision",revision)
	var mirror:=RunnerBrowserSave.persist(cfg,revision)
	var result:=cfg.save("user://campaign-prefs.tmp")
	if result==OK:result=DirAccess.rename_absolute("user://campaign-prefs.tmp","user://save.cfg")
	if OS.has_feature("web"):JavaScriptBridge.force_fs_sync()
	return result==OK or mirror

## Announces newly earned styles once: they are marked as seen right away and
## stay listed on this screen until the next mission starts.
static func collect_style_news(host: AionCampaignGame) -> void:
	if not host.style_news.is_empty() or host.saved.is_empty():return
	var fresh:=CampaignCosmetics.fresh(host.saved)
	if fresh.is_empty():return
	host.style_news=fresh
	host.saved["cosmetics_seen"]=CampaignCosmetics.seen(host.saved)+fresh
	host.persist_profile()
