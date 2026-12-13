## 0.58.7 audit fixes: the relay opening check before the scout has woken,
## and every rescue gift has art for its hand-over arc.
extends SceneTree

class GiftProbe extends AionCampaignView:
	var draws: Array=[]
	func draw_pose(pose: Dictionary, p: Vector2, _direction: int=1, _growth: float=1., _tint: Color=Color.WHITE) -> void:
		draws.append([pose.texture,pose.offset,pose.size,p])
var checks:=0
var failures:=0
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var w:=AionCampaignWorld.new();w.begin("aion");w.run_seed=7719;w.load_section("relay")
	var drone: Dictionary={};var scout: Dictionary={}
	for e in w.enemies:
		if e.id==CampaignContent.RELAY_DRONE:drone=e
		if e.id==CampaignContent.RELAY_SCOUT:scout=e
	check(not drone.is_empty() and not scout.is_empty(),"Relay drone and scout exist")
	scout.erase("flash");scout.windup=0.;scout.erase("recover")
	check(CampaignContent.relay_opening_blocked(w,drone)==false,"The drone's opening check works before the scout has ever flashed")
	scout.flash=.2
	check(CampaignContent.relay_opening_blocked(w,drone)==true,"A flashing scout still blocks the drone's opening")
	# Every rescue gift must be drawable by the hand-over animation.
	var kinds:={}
	for section in AionCampaignWorld.STAGES:
		w.load_section(section)
		for npc in w.npcs:
			if npc.has("gift"):kinds[str(npc.gift)]=section
	for kind in kinds:
		var drawable: bool=kind=="relay_part" or kind in ["rocket","pistol_ammo"] or ForgeItemBank.SUPPLY_CELLS.has(kind) or ForgeItemBank.DATA.data.frames.has(kind)
		check(drawable,"Rescue gift has hand-over art: %s (%s)"%[kind,kinds[kind]])
	check(kinds.has("relay_part"),"The technician's relay part gift is covered")
	# Observe the final handoff and the pickup through the renderer's pose API.
	var view:=GiftProbe.new()
	view.world=w
	var technician:={"gift":"relay_part","variant":1,"x":400.,"y":w.floor_at(400.)}
	var pose:=view.catalogue.gift_pose(1,7)
	view.draw_handoff(technician,pose,1.,1,CampaignRescue.PRESENT_GIFT-.18)
	check(view.draws.is_empty(),"The coupler stays hidden before the keeper reaches into the bag")
	view.draw_handoff(technician,pose,1.,1,CampaignRescue.DROP_GIFT-.001)
	var landing:=CampaignRescue.gift_landing(w,technician)
	CampaignRoutes.draw_part(view,landing)
	check(view.draws.size()==2,"The relay part is drawn during handover and on the ground")
	if view.draws.size()==2:
		check(view.draws[0][0]==CampaignRoutes.RELAY_COUPLER and view.draws[0].slice(0,3)==view.draws[1].slice(0,3),"The hand and pickup use the same coupler texture, scale and pivot")
		check(view.draws[0][3].distance_to(landing)<1.,"The handoff reaches the pickup without a visible jump")
	view.free()
	print("RESULT: %d audit checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
