extends SceneTree

# Collision fixtures deliberately remove combat. Movement, jump/release,
# landing, one-way decks and save/restore still use the real campaign world.
var checks:=0
var failures:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)

func _initialize() -> void:call_deferred("run")

func fresh(hero: String,stage: String) -> AionCampaignWorld:
	var w:=AionCampaignWorld.new();w.begin(hero);w.run_seed=7719;w.load_section(stage);w.state="playing"
	w.enemies.clear();w.npcs.clear();w.objects.clear();w.gates.clear();w.hazards.clear();w.zones.clear();w.crates.clear();w.pickups.clear()
	w.mount.ridden=false;w.mount.available=false
	return w

func walk(w: AionCampaignWorld,x: float,ticks: int=500) -> void:
	for tick in ticks:
		if absf(w.player.x-x)<2. or w.state!="playing":break
		w.move_axis=Vector2(signf(x-w.player.x),0.);w.step(1./120.)
	w.move_axis=Vector2.ZERO

func safe_main_lanes() -> void:
	var passages: Array=[
		["shore",5150.,5795.],["quay",2700.,6210.],["canopy",780.,3440.],
		["causeway",625.,3250.],["water",3420.,6300.],["terrace",4900.,6000.],
		["terrace",6600.,8680.],["roots",5100.,8780.],["relay",2700.,5120.]]
	for hero in AionCampaignWorld.HEROES:
		for route: Array in passages:
			for direction in [-1,1]:
				var w:=fresh(hero,str(route[0]))
				var start:=float(route[1] if direction==1 else route[2])
				var finish:=float(route[2] if direction==1 else route[1])
				w.player=Vector2(start,w.floor_at(start));w.velocity=Vector2.ZERO
				var planted:=true
				for tick in ceili(absf(finish-start)/235.*60.)+25:
					if absf(w.player.x-finish)<2.:break
					w.move_axis=Vector2(signf(finish-w.player.x),0.);w.step(1./60.)
					planted=planted and absf(w.player.y-w.floor_at(w.player.x))<.1 and w.grounded()
				check(planted and absf(w.player.x-finish)<2. and w.hp==1 and w.attempts_remaining==3,
					"Actual ground lane stays planted in both directions: %s/%s/%d"%[hero,route[0],direction])

func upper_routes() -> void:
	for hero in AionCampaignWorld.HEROES:
		for stage in ["shore","quay","canopy","causeway","water","terrace","roots","relay"]:
			var w:=fresh(hero,stage)
			var decks: Array=CampaignGround.ROUTE_WALKWAYS.get(stage,[]).duplicate()
			if stage=="water":decks=CampaignGround.BRANCH_WALKWAYS.water.duplicate()
			if stage=="terrace" or stage=="roots":decks.append_array(CampaignGround.BRANCH_WALKWAYS[stage])
			if stage=="relay":decks.append_array(CampaignGround.RELAY_WALKWAYS)
			if stage=="quay":decks.append(CampaignRhythm.SIDE_DECKS.quay[1])
			if stage=="causeway":
				decks.push_front(w.platforms.filter(func(p):return p.position.x==1105.)[0])
				decks.push_front(w.platforms.filter(func(p):return p.position.x==940.)[0])
				decks.append(w.platforms.filter(func(p):return p.position.x==1799.)[0])
			var start:=float(decks[0].position.x)-85.
			w.player=Vector2(start,w.floor_at(start));w.velocity=Vector2.ZERO
			var complete:=true
			for deck: Rect2 in decks:
				var target:=deck.position.x+26.
				w.jump_press();w.jump_release();walk(w,target,180)
				for tick in 180:
					if w.grounded():break
					w.step(1./120.)
				if not w.grounded() or w.player.y>deck.position.y+.1:
					complete=false
					printerr("ROUTE DETAIL: ",hero,"/",stage," intended ",deck," actual ",w.player," grounded ",w.grounded())
					break
				walk(w,deck.end.x-18.,160)
			check(complete and w.hp==1,"Optional upper corridor and overlapping real shelves use ordinary tap jumps: "+hero+"/"+stage)

func bridge_and_skimmer() -> void:
	for hero in AionCampaignWorld.HEROES:
		var w:=fresh(hero,"shore");w.player=Vector2(5710.,w.floor_at(5710.))
		walk(w,6650.,650)
		check(w.hp==1 and w.attempts_remaining==3 and absf(w.player.x-6650.)<2. and w.grounded(),"Protected bridge approach reaches both permanent decks without a blind fall: "+hero)
		check(not CampaignGround.has_floor(w.floor_at(6100.)),"The real void beneath the bridge stays a void: "+hero)
	var w:=fresh("aion","quay")
	w.mount={"available":true,"ridden":true,"hp":1,"type":"skimmer","x":2700.}
	w.player=Vector2(2700.,w.floor_at(2700.)-42.);w.velocity=Vector2.ZERO
	var planted:=true
	for tick in 2200:
		w.move_axis=Vector2.RIGHT;w.step(1./120.)
		planted=planted and absf(w.player.y+42.-w.floor_at(w.player.x))<.1
		if w.player.x>=6210.:break
	check(planted and w.player.x>=6210. and w.hp==1 and int(w.mount.hp)==1,"Quay grades keep the real Skimmer saddle planted")
	var roof: Rect2=CampaignRoutes.SHELTERS.quay[0]
	check(w.floor_at(roof.get_center().x)-roof.end.y>=maxf(CampaignRoutes.MOUNTED_HEIGHT,float(ForgeVehicleArt.DATA.data.target_height)),"Quay cover has enough visible clearance for the mounted body")

func camera_and_cover() -> void:
	var w:=fresh("aion","water")
	check(CampaignGround.camera_drop_preview(w,Vector2(4970.,0.),180.)==Vector2(5520.,88.),"First Water drop ends at the new real recovery shelf")
	check(CampaignGround.camera_drop_preview(w,Vector2(5570.,88.),180.)==Vector2(5840.,208.),"Second Water drop reveals the deep basin independently")
	check(CampaignGround.camera_drop_preview(w,Vector2(5870.,32.),180.)==Vector2.INF,"An upper deck cannot preview a fictitious fall to the lower floor")
	w.pits.append(Vector2(5400.,5410.))
	check(CampaignGround.camera_drop_preview(w,Vector2(4970.,0.),180.)==Vector2.INF,"A hidden void invalidates a continuous descent preview")
	w=fresh("aion","roots")
	check(CampaignGround.camera_drop_preview(w,Vector2(8200.,w.floor_at(8200.)),-100.)==Vector2(7920.,76.),"Backtracking previews the actual opposite basin shelf")
	for stage in CampaignRoutes.SHELTERS:
		w=fresh("aion",stage)
		for roof: Rect2 in CampaignRoutes.SHELTERS[stage]:
			var from:=Vector2(roof.get_center().x,roof.position.y-90.)
			var to:=from+Vector2(0.,180.)
			var hit:=CampaignContent.cover_contact(w,from,to)
			check(hit.is_finite() and is_equal_approx(hit.y,roof.position.y),"Fast incoming shot hits the drawn roof, including its thin top: "+stage)
			var below:=Vector2(roof.position.x-10.,roof.end.y+15.)
			check(not CampaignRoutes.cover_contact(w,below,below+Vector2(roof.size.x+20.,0.)).is_finite(),"The visible opening below the roof remains open: "+stage)
			w.disabled_platforms[roof.position.x]=true
			check(not CampaignRoutes.cover_contact(w,from,to).is_finite(),"A disabled roof has no invisible projectile collision: "+stage)

func saved_revision() -> void:
	for stage in ["shore","quay","canopy","water","terrace","roots","relay"]:
		var x: float={"shore":5390.,"quay":2990.,"canopy":1060.,"water":5560.,"terrace":5140.,"roots":5380.,"relay":2990.}[stage]
		var w:=fresh("aion",stage)
		var previous:=CampaignGround.profile_height(CampaignGround.LEGACY_V3_PROFILES[stage],x)
		w.player=Vector2(x,previous);w.score=728;w.attempts_remaining=2;w.ammunition=9;w.awarded["terrain:earned"]=true
		w.spawn_enemy("gnome",x,previous,9990)
		w.pickups.append({"id":"terrain:waiting","kind":"pistol_ammo","x":x,"y":previous-32.})
		for deck in CampaignGround.ROUTE_WALKWAYS.get(stage,[]):w.platforms.erase(deck)
		var data:=w.snapshot();data.ground_revision=3
		var restored:=AionCampaignWorld.new()
		check(restored.restore(data) and restored.player==Vector2(x,restored.floor_at(x)),"Revision-3 supported feet migrate without changing X: "+stage)
		check(restored.score==728 and restored.attempts_remaining==2 and restored.ammunition==9 and restored.awarded.has("terrain:earned"),"Terrain migration preserves score, reserves, ammo and claims: "+stage)
		check(is_equal_approx(float(restored.enemies[0].y),restored.floor_at(x)) and restored.pickups.any(func(item):return item.id=="terrain:waiting" and is_equal_approx(float(item.y),restored.floor_at(x)-32.)),"Actors and reachable waiting loot share the migrated support: "+stage)
		check(CampaignGround.ROUTE_WALKWAYS.get(stage,[]).all(func(deck):return restored.platforms.count(deck)==1),"Older snapshots receive each new deck exactly once: "+stage)
		var again:=AionCampaignWorld.new()
		check(again.restore(restored.snapshot()) and again.player==restored.player and again.pickups==restored.pickups,"Current snapshots never accumulate another terrain offset: "+stage)
	var w:=fresh("aion","water");w.player=Vector2(5600.,-45.);w.velocity=Vector2(35.,-120.)
	var data:=w.snapshot();data.ground_revision=3
	var restored:=AionCampaignWorld.new()
	check(restored.restore(data) and restored.player==w.player and restored.velocity==w.velocity,"Migrating a truly airborne actor preserves its position and momentum")
	w=fresh("aion","canopy");w.player=Vector2(1090.,-99.);data=w.snapshot();data.ground_revision=3
	check(restored.restore(data) and restored.player==w.player,"A saved actor on an established upper roof stays on that roof")

func material_support() -> void:
	var terrain:=RunnerTerrainView.new()
	for stage in ["shore","quay","canopy","water","terrace","roots","relay"]:
		var w:=fresh("aion",stage)
		for width in [393.,750.,1280.]:
			var scroll:=float(CampaignGround.PROFILES[stage][0].x)-20.3
			var columns:=terrain.campaign_surface_strips(w,scroll,width)
			var accurate:=not columns.is_empty()
			for column: Dictionary in columns:
				var x:=float(column.world_x)+float(column.width)*.5
				accurate=accurate and CampaignGround.has_floor(w.floor_at(x)) and absf(float(column.y)-w.floor_at(x))<=1.001
			check(accurate,"Pixel material follows real collision within one native texel: %s/%d"%[stage,int(width)])
	var w:=fresh("aion","shore")
	var columns:=terrain.campaign_surface_strips(w,5810.,700.)
	check(columns.all(func(column):return float(column.world_x)+float(column.width)<=5840. or float(column.world_x)>=6440.),"Neither terrain material nor a decorative crest paints a bridge across the real void")
	var before:=terrain.campaign_surface_strips(w,5300.,200.)
	var after:=terrain.campaign_surface_strips(w,5301.7,200.)
	check(before[1].world_x==after[1].world_x and before[1].y==after[1].y,"Camera subpixel movement cannot reshape a hillside column")

func panorama_support() -> void:
	var atlas: Image=load("res://assets/m1-environment-cues.png").get_image()
	var accents: Dictionary={}
	for window: Rect2 in [CampaignEnvironmentView.FOAM,CampaignEnvironmentView.LEAVES,CampaignEnvironmentView.LANTERN_POOL]:
		var cel:=atlas.get_region(Rect2i(window))
		var marks:=cel.get_used_rect()
		check(marks.has_area() and marks.size.x>=100 and marks.size.y>=45,"Environmental cue has a natively drawn transparent silhouette")
		accents[hash(cel.get_data())]=true
	check(accents.size()==3,"Current, updraft and lantern reflection use individual drawings")
	for stage: String in AionCampaignWorld.STAGES:
		check(CampaignEnvironmentView.PANORAMA_FOCUS.has(stage),"Every stage has a registered original painting: "+stage)
		var spec: Dictionary=AionCampaignWorld.STAGES[stage]
		var landscape_path:=CampaignEnvironmentView.panorama_path(stage,false)
		var portrait_path:=CampaignEnvironmentView.panorama_path(stage,true)
		check((landscape_path!=portrait_path)==(stage in CampaignEnvironmentView.TALL_PAINTINGS),"Portrait bookends resolve to their own composition: "+stage)
		var focus: float=CampaignEnvironmentView.PANORAMA_FOCUS.get(stage,.52)
		for viewport in [Vector2(750,1666),Vector2(1403,648),Vector2(1152,648),Vector2(1296,648),Vector2(1536,648),Vector2(2350,648)]:
			var limit:=maxf(0.,float(spec.length)-viewport.x)
			var texture:=load(CampaignEnvironmentView.panorama_path(stage,viewport.y>viewport.x)) as Texture2D
			var source:=texture.get_size()
			check(source.x>=1024. and source.y>=1024.,"The visible painting carries its native detail in both orientations: "+stage)
			var bough:=CampaignEnvironmentView.overhang_art_rect(viewport,0.,limit,true,false)
			check(bough.size.x<=CampaignEnvironmentView.OVERHANG_CELL.x and absf(bough.size.aspect()-CampaignEnvironmentView.OVERHANG_CELL.aspect())<.02,"The overhead drawing keeps its native size and aspect: "+stage)
			var start:=CampaignEnvironmentView.panorama_rect(source,viewport,focus,0.,limit)
			var prev:=start
			var near_start:=CampaignEnvironmentView.overhang_rect(viewport,0.,limit)
			var prev_near:=near_start
			var static_frame:=CampaignEnvironmentView.panorama_rect(source,viewport,focus,0.,limit,false)
			var static_near:=CampaignEnvironmentView.overhang_rect(viewport,0.,limit,false)
			var valid:=true
			for step in range(1,24):
				var x:=limit*step/23.
				var bounds:=CampaignEnvironmentView.panorama_rect(source,viewport,focus,x,limit)
				var near:=CampaignEnvironmentView.overhang_rect(viewport,x,limit)
				var moved:=prev.position.x-bounds.position.x
				var near_moved:=prev_near.position.x-near.position.x
				valid=valid and bounds.encloses(Rect2(Vector2.ZERO,viewport)) and near.position.x<=0. and near.end.x>=viewport.x
				valid=valid and moved>=0. and moved<=limit/23.*.08+1. and near_moved>=0. and near_moved<=limit/23.*.18+1.
				valid=valid and CampaignEnvironmentView.panorama_rect(source,viewport,focus,x,limit,false)==static_frame
				valid=valid and CampaignEnvironmentView.overhang_rect(viewport,x,limit,false)==static_near
				prev=bounds;prev_near=near
			check(valid,"Far and near layers remain bounded, covered, forward, and stationary in reduced motion: %s %s"%[stage,viewport])
			check(start.position.x-prev.position.x<=limit*.08+1. and near_start.position.x-prev_near.position.x<=limit*.18+1.,"Full scroll preserves the distance budget")
			if stage in ["fork_one","canopy","fork_two"] and limit>=100.:
				var forward:=CampaignEnvironmentView.panorama_rect(source,viewport,focus,100.,limit)
				var back:=CampaignEnvironmentView.panorama_rect(source,viewport,focus,0.,limit)
				check(start.position.x-forward.position.x>=4. and back==start,"Affected sections retain subtle and reversible depth")

func run() -> void:
	safe_main_lanes();upper_routes();bridge_and_skimmer();camera_and_cover();saved_revision();material_support()
	panorama_support()
	print("RESULT: %d campaign terrain-variety checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
