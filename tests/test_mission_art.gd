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
				if action=="death" and hero in ["rabbit","eren"]:
					var fall:=heroes.pose(hero,action,frame)
					var image: Image=fall.texture.get_image()
					check(image.get_size()==Vector2i(fall.texture.get_size())*2,"Double-density fall: %s/%d"%[hero,frame])
					check(heroes.pose(hero,action,frame).texture==fall.texture,"Fall textures survive redraws")
					var bottom: float=fall.offset.y+image.get_used_rect().end.y*fall.source_scale*.5
					check(absf(bottom)<.01,"Fall rests on the registered ground: %s/%d"%[hero,frame])
			var cel:=heroes.pose(hero,action,0)
			var tex: Texture2D=cel.texture
			check(tex.get_image().get_size()==Vector2i(tex.get_size())*2,"Double density: "+hero+" "+action)
	# A planted step borrows its airborne drawing. Only the three
	# superseded step drawings may remain unused in the material atlas.
	var registered := 0
	for row in MissionCostumeArt.REGISTER.data:
		var slots: Array=MissionCostumeArt.REGISTER.data[row]
		for index in slots.size():
			if slots[index]==null:continue
			registered+=1
			var replaced: bool = index==3 and row in ["m1-body-rabbit-0","m1-body-eren-0","m1-body-sheep-0"]
			check(seen.has([row,index])!=replaced,"Combat material usage: %s/%d"%[row,index])
	check(registered==546 and seen.size()==543,"534 original materials plus 12 falls, with three shared contacts")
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
