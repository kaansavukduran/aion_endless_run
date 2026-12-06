extends SceneTree

var checks:=0
var failures:=0

func check(ok: bool,what: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: ",what)

func _initialize() -> void:
	var heroes:=M1HeroArt.new()
	var seen: Dictionary={}
	for hero in AionCampaignWorld.HEROES:
		var actions:=MissionHeroArt.actions(hero) if MissionHeroArt.owns(hero) else M1HeroArt.ACTIONS.duplicate()
		if hero in M1HeroArt.HEROES:
			for group in [M1HeroActionArt.ACTIONS,M1HeroActionArt.TUNNEL_ACTIONS,M1HeroActionArt.REACTION_ACTIONS,M1HeroActionArt.CONTACT_ACTIONS]:
				for action in group:
					if M1HeroActionArt.supports(hero,action):actions.append(action)
		for action in actions:
			var spec:=M1HeroArt.clip_spec(hero,action)
			for frame in int(spec.frames):
				var m:=M1HeroArt.metrics(hero,action,frame)
				var row:="%s-%d"%[m.source_key,m.source_row]
				var slots: Array=MissionCostumeArt.REGISTER.data.get(row,[])
				check(slots.size()>m.source_frame and slots[m.source_frame] is Array,"Authored material row and cel: "+row)
				seen[[row,m.source_frame]]=true
			var cel:=heroes.pose(hero,action,0)
			var tex: Texture2D=cel.texture
			check(tex.get_image().get_size()==Vector2i(tex.get_size())*2,"Double density: "+hero+" "+action)
	check(seen.size()==534,"Every distinct combat body is registered")
	var w:=AionCampaignWorld.new()
	w.prewarm_art=false
	w.begin("aion")
	for variant in 8:
		for point in [400.,2900.]:
			for sign_x in [-1,1]:
				var n:={"variant":variant,"x":point,"y":w.floor_at(point)}
				var poses: Dictionary={}
				for tick in 60:
					var x: float=n.x+sign_x
					check(CampaignRescue.walk_to(w,n,x,sign_x) and is_equal_approx(n.y,w.floor_at(x)),"Keeper stays on the local ground")
					poses[CampaignRescue.walk_frame(n,true)]=true
				check(poses.size()==12 and n.facing==sign_x,"Twelve walking poses in both directions")
	for fruit in 8:
		var pose:=MissionOrchardArt.pose(fruit)
		check((Vector2(pose.offset)*float(pose.scale)+Vector2(pose.size)*.5).length()<1.,"Fruit retains pickup center")
	print("RESULT: %d Mission art checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
