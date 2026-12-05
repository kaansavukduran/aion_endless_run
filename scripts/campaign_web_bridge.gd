class_name CampaignWebBridge
extends RefCounted
## Browser bridge for the campaign: the data-campaign QA mirror and the
## accessibility tree. Both only run in web builds.

static func metadata(host: AionCampaignGame) -> void:
	if not OS.has_feature("web"):return
	accessible_update(host)
	if not host.web_qa:return
	var data: Dictionary=host.world.snapshot(false)
	data.merge({"state":host.world.state,"menu":host.menu_kind,"section":host.world.section,
		"player":[host.world.player.x,host.world.player.y],"facing":host.world.facing,"hp":host.world.hp,
		"shots":host.world.shots,"grenades":host.world.grenades,"melee":host.world.melee_time,
		"mounted":host.world.mount.ridden,"boss_hp":host.world.boss.hp,"save_ok":host.save_ok,
		"view":[host.view_w,host.view_h],"camera":host.view.camera_x,"pose":host.view.hero_marker,"actions":{},
		"transform":[host.screen_transform.x.x,host.screen_transform.origin.x,host.screen_transform.origin.y],
		"world_zoom":host.view.transform.x.x/maxf(.01,host.screen_transform.x.x),
		"enemies":[],"platforms":[],"gates":[],"pits":[]})
	for key in host.actions:
		if key!="context" or host.actions[key].visible:data.actions[key]=[host.actions[key].position.x,host.actions[key].position.y,host.actions[key].size.x,host.actions[key].size.y]
	if is_instance_valid(host.stick):data.stick=[host.stick.position.x,host.stick.position.y,host.stick.size.x,host.stick.size.y]
	for e in host.world.enemies:
		if not bool(e.defeated):data.enemies.append({"kind":e.kind,"x":e.x,"y":e.y,"hp":e.hp,"windup":e.windup,"recover":e.get("recover",0.),"attacks":e.attacks})
	for p in host.world.platforms:data.platforms.append([p.position.x,p.position.y,p.size.x,p.size.y])
	for p in host.world.pits:data.pits.append([p.x,p.y])
	var rects: Dictionary={}
	if host.ui_ready:
		for b in host.buttons:
			if is_instance_valid(b) and b.is_inside_tree() and b.is_visible_in_tree():rects[b.name]=[b.global_position.x,b.global_position.y,b.size.x,b.size.y,b.text]
	data.buttons=rects
	data.context_action={"visible":false}
	if host.workshop!=null:data.workshop={"lesson":host.workshop.lesson,"hint":host.workshop.hint_key(host.world),
		"marker":[host.workshop.marker.x,host.workshop.marker.y],"replay":host.workshop_return!=null,
		"advanced":host.workshop.advanced,"advanced_finished":host.workshop.advanced_finished,"music":host.ambient_key}
	var context: AionCampaignTouch=host.actions.get("context")
	if is_instance_valid(context) and context.is_visible_in_tree():
		data.context_action={"rect":[context.position.x,context.position.y,context.size.x,context.size.y],"visible":true,"disabled":context.disabled,"text":context.caption,"icon":context.action}
	data.ui_generation=host.ui_generation
	data.ui_ready=host.ui_ready
	data.raw=[host.get_viewport_rect().size.x,host.get_viewport_rect().size.y]
	data.velocity=[host.world.velocity.x,host.world.velocity.y]
	data.move_axis=[host.world.move_axis.x,host.world.move_axis.y]
	data.keyboard_movement=[host.left_down,host.right_down,host.up_down,host.down_down]
	data.vehicle_stunned=CampaignVehicles.stunned(host.world)
	data.npcs=[]
	for n in host.world.npcs:data.npcs.append({"id":n.id,"x":n.x,"y":n.y,"freed":n.freed,"age":n.free_age,"gift":n.gift,"secret":n.secret,"phase":n.get("phase","bound"),"facing":n.get("facing",-1),"thank_age":n.get("thank_age",0.)})
	data.continue_remaining=host.world.continue_remaining;data.continue_hero=host.world.continue_hero
	data.boss_y=host.world.boss.y;data.boss_engaged=host.world.boss.engaged
	data.boss_warning=host.world.boss.get("beam_warning",0.)
	data.boss_beam_x=host.world.boss.get("beam_x",-999.)
	data.boss_x=host.world.boss.x
	data.boss_phase=host.world.boss.phase
	data.mount_type=CampaignVehicles.kind(host.world)
	data.music_starts=host.ambient_starts
	data.native_memory=Performance.get_monitor(Performance.MEMORY_STATIC)
	data.node_count=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	data.rescue_candidate=CampaignRescue.cut_target(host.world).get("id","")
	data.rescue_time=host.world.rescue_time
	data.weapon=host.world.weapon
	data.ammunition=host.world.ammunition
	data.objects=host.world.objects
	data.rooms=host.world.rooms
	data.bullets=[]
	for bullet in host.world.bullets:
		if bullet.owner=="enemy":data.bullets.append([bullet.p.x,bullet.p.y,bullet.v.x,bullet.v.y,bullet.kind])
	data.camera_y=host.view.camera_y;data.ground=host.view.ground
	data.travel_active=host.fade>=0. or host.world.state=="travel";data.travel_target=host.world.travel_target
	data.grounded=host.world.grounded();data.invulnerable=host.world.invulnerable;data.aim=[host.world.aim_direction.x,host.world.aim_direction.y]
	data.shield_charge=host.world.shield_charge;data.shield_ready=host.world.shield_ready()
	data.presentation=host.presentation_stage
	data.presentation_time=host.presentation_time
	data.help_step=host.help_step
	data.hud_summary=host.hud_panel.summary
	data.report_lines=host.report_lines()
	data.input_kind=host.active_input
	data.mount_transition=host.world.mount_transition
	data.mount_transition_time=host.world.mount_transition_time
	# Passive acceptance observations: these mirror real state, never mutate it.
	data.engine_process_frames=Engine.get_process_frames();data.engine_physics_frames=Engine.get_physics_frames()
	data.engine_process_seconds=Performance.get_monitor(Performance.TIME_PROCESS);data.engine_physics_seconds=Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	data.crouching=host.world.crouching()
	data.charging=host.world.charging;data.charge_ratio=host.world.charge_ratio();data.jumps=host.world.jumps
	data.waiting_to_charge=host.world.waiting_to_charge
	data.auto_walk=host.auto_walk;data.auto_walk_moving=host.auto_walk_moving
	data.ammunition=host.world.ammunition;data.pistol_reserve=host.world.pistol_reserve
	data.sprint_fire=host.world.sprint_fire;data.sprint_recovery=host.world.sprint_recovery
	data.roll_charges=host.world.roll_charges;data.roll_cooldown=host.world.roll_cooldown
	data.rally=host.world.rally;data.retry_count=host.world.retry_count;data.chain=host.world.chain;data.chain_time=host.world.chain_time;data.best_chain=host.world.best_chain
	data.bridge_timers=host.world.bridge_timers;data.boss_ports=host.world.boss.get("ports",[]);data.boss_dash=host.world.boss.get("dash",0.)
	if host.world.section=="arena":
		var core:=CampaignBossPressure.core_point(host.world)
		var supply:=CampaignBossPressure.supply_point(host.world)
		data.arena_core=[core.x,core.y]
		data.arena_supply=[supply.x,supply.y]
		data.arena_sidearm=CampaignWeapons.sidearm_stock(host.world)
		data.arena_vulnerable=host.world.boss_vulnerable()
		data.arena_fan=float(host.world.boss.windup)>0. and int(host.world.boss.phase)==1
	var hit: Vector2=host.world.player_hit_center()
	data.player_hit_center=[hit.x,hit.y];data.player_hit_radius=host.world.player_hit_radius()
	data.assist_attacks=host.world.assist_attacks;data.assists=[]
	for assist in host.world.assists:
		var stones:=[]
		for stone in assist.stones:stones.append({"x":stone.x,"y":stone.y,"age":stone.age})
		data.assists.append({"kind":assist.kind,"remaining":assist.remaining,"age":assist.age,"phase":assist.phase,"x":assist.x,"y":assist.y,"stones":stones})
	data.pickups=[]
	for item in host.world.pickups:
		if not host.world.taken.has(str(item.id)):data.pickups.append(item.duplicate(true))
	data.hero_projectiles=[]
	var mouth: Vector2=MissionHeroAbilities.mouth(host.world)
	var tongue_tip: Vector2=MissionHeroAbilities.tongue_tip(host.world)
	data.hero_skill={"phase":host.world.hero_skill.get("phase",""),"clock":host.world.hero_skill.get("clock",0.),"hits":host.world.hero_skill.get("hits",[]).duplicate(),"extent":host.world.hero_skill.get("extent",0.),"mouth":[mouth.x,mouth.y],"tongue_tip":[tongue_tip.x,tongue_tip.y]}
	data.grenade_throw={"phase":host.world.grenade_throw.get("phase",""),"elapsed":host.world.grenade_throw.get("elapsed",0.),"released":host.world.grenade_throw.get("released",false)}
	data.grenade_aim=[]
	if not host.view.grenade_preview.is_empty():
		var target: Vector2=host.view.grenade_preview.blast
		var contact: Vector2=host.view.grenade_preview.contact
		data.grenade_aim={"target":[target.x,target.y],"first_contact":[contact.x,contact.y] if contact.is_finite() else [],
			"angle":rad_to_deg(host.view.grenade_preview.angle),"power":host.view.grenade_preview.force}
	data.bombs=[]
	for bomb in host.world.bombs:data.bombs.append({"p":[bomb.p.x,bomb.p.y],"v":[bomb.v.x,bomb.v.y],"age":bomb.age})
	data.grenade_blasts=[]
	for blast in host.world.blasts:
		if str(blast.get("kind",""))=="grenade":data.grenade_blasts.append({"p":[blast.p.x,blast.p.y],"age":blast.age})
	for bullet in host.world.bullets:
		if bullet.owner=="hero":data.hero_projectiles.append({"p":[bullet.p.x,bullet.p.y],"v":[bullet.v.x,bullet.v.y],"kind":bullet.kind,"age":bullet.age})
	data.spiders=CampaignWeapons.spider_snapshot(host.world)
	JavaScriptBridge.eval("document.getElementById('canvas')?.setAttribute('data-campaign',"+JSON.stringify(JSON.stringify(data))+");")

static func accessible_update(host: AionCampaignGame) -> void:
	if not host.ui_ready:return
	var entries:=[]
	for item in host.ui.find_children("*","Button",true,false):
		if item.is_visible_in_tree():entries.append({"id":str(item.get_instance_id()),"label":item.tooltip_text if item.text in ["II","‹","›"] else item.text,"disabled":item.disabled,"toggle":false,"pressed":false})
	var summary: String=host.menu_title() if host.menu_kind!="" else (host.workshop_word("title") if host.workshop!=null else host.hud_panel.summary)
	if host.menu_kind=="confirm_restart":summary+=" · "+host.t("confirm_restart_body")
	if host.menu_kind in ["map","equipment"]:summary+=" · "+CampaignFieldUI.screen_summary(host)
	if host.menu_kind=="" and host.presentation_stage=="":
		summary+=" · "+(CampaignFieldUI.objective(host) if host.workshop==null else host.workshop_word(host.workshop.hint_key(host.world)))
	if host.menu_kind=="continue_offer":summary+=" · %d · "%ceili(host.world.continue_remaining)+host.old("name_"+host.world.continue_hero)
	if host.menu_kind=="" and host.world.section=="arena" and bool(host.world.boss.active):summary+=" · "+host.t("arena")+" %d/%d"%[host.world.boss.hp,host.world.boss.max_hp]+" · "+host.t("phase")+" "+str(host.world.boss.phase)
	if host.presentation_stage=="boss_reveal":summary=host.t("arena")
	elif host.presentation_stage=="victory":summary=host.t("won")+" · "+host.t("lights_restored")
	var payload:=JSON.stringify({"items":entries,"language":host.language,"page":host.menu_kind,"summary":summary})
	if payload==host.accessibility_stamp:return
	host.accessibility_stamp=payload
	var api=JavaScriptBridge.get_interface("AionAccessibility")
	if api!=null:api.update(payload)
