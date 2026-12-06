extends SceneTree

var checks:=0
var failures:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL: "+label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var w:=AionCampaignWorld.new()
	w.begin("aion")
	var npc: Dictionary=w.npcs[0]
	w.rescue(npc)
	check(w.life_rescues()==1 and w.score>0,"Rescue awards this life before death")
	var score:=w.score
	var snapshot:=w.snapshot()
	check(w.restore(snapshot) and w.score==score and w.life_rescues()==1,"A same-life reload preserves its rescue and score")
	w.state="playing";w.invulnerable=0.;w.damage_player("shot")
	check(w.score==0 and w.life_rescues()==0 and w.rescued.size()==1,"Fatal damage immediately clears only the life tally")
	var fallen:=w.snapshot()
	check(w.restore(fallen) and w.score==0 and w.life_rescues()==0,"The life tally remains clear across offline Continue")
	w.state="playing"
	var next: Dictionary=w.npcs[1]
	w.rescue(next)
	check(w.life_rescues()==1 and w.rescued.size()==2,"A new life can rescue a new NPC without replaying the previous gift")
	w.boss.active=true;w.boss.engaged=true;w.boss.hp=1;w.boss.phase=3;w.boss.wait=1.8
	var field_score:=w.score
	w.damage_boss(1)
	check(w.completed and w.score==field_score+3300,"Only the finishing life's rescue earns the completion bonus")

	var catalog:=CampaignCatalog.new()
	for row in 8:
		var hashes: Dictionary={}
		for phase in ["free","departed"]:
			var jogging: bool=phase=="departed"
			var start:=CampaignCatalog.JOG_START if jogging else CampaignCatalog.WALK_START
			var distance:=CampaignRescue.JOG_CYCLE_DISTANCE if jogging else CampaignRescue.WALK_CYCLE_DISTANCE
			var spans: Array[int]=[]
			var lifts: Array[int]=[]
			var head_centres: Array[float]=[]
			for j in CampaignCatalog.GAIT_LENGTH:
				var index:=CampaignRescue.walk_frame({"phase":phase,"stride_distance":float(j)*distance/CampaignCatalog.GAIT_LENGTH+.001},true)
				check(index==start+j,"Distance selects each chronological pose in the correct gait")
				var pose:=catalog.pose("rescue-npcs",row,index)
				var cell: Image=pose.texture.get_image()
				var ink:=cell.get_used_rect()
				var foot: float=pose.offset.y+float(ink.end.y)*pose.size.y/cell.get_height()
				var lift:=int(pose.foot_lift)
				lifts.append(lift)
				# Measure the drawn head silhouette against the registered pivot;
				# a different crop per cel must not drag the face back and forth.
				var head:=cell.get_region(Rect2i(ink.position,Vector2i(ink.size.x,ceili(ink.size.y*.48)))).get_used_rect()
				head_centres.append(ink.position.x+head.get_center().x-int(pose.body_anchor.x))
				check(absf(foot+float(lift)*pose.size.y/cell.get_height())<.01,"Sole clearance matches actual registered pixels")
				hashes[cell.get_data().hex_encode().sha256_text()]=true
				var left:=ink.end.x;var right:=ink.position.x
				for y in range(ink.end.y-10,ink.end.y):
					for x in range(ink.position.x,ink.end.x):
						if cell.get_pixel(x,y).a>.7:
							left=mini(left,x);right=maxi(right,x)
				spans.append(right-left)
			for j in head_centres.size():
				var adjacent: float=head_centres[(j+1)%head_centres.size()]
				check(absf(head_centres[j]-adjacent)<14.,"The drawn head tracks continuously across adjacent poses and the loop seam")
			if jogging:
				check(lifts.min()<=1 and lifts.max()>=4,"Jogging shows contact and a visible suspension interval")
			else:
				check(lifts.min()>=-1 and lifts.max()<=1,"Walking retains ground contact throughout both steps")
				check(spans.max()>spans.min()+8,"The planted boot silhouette differs between stride and passing phases")
			check(CampaignRescue.walk_frame({"phase":phase,"stride_distance":distance},true)==start,"The gait wraps at its next contact")
		check(hashes.size()==24,"The keeper has 24 distinct rendered walk and jog poses")
	for action in ["walk_back","crouch_walk_back","tunnel_walk_back"]:
		for frame in 6:check(M1CombatArt.backstep_frame(action,frame)==5-frame,"Backpedal runs the registered stride in reverse")

	for section in CampaignHive.SECTIONS:
		w.begin("aion");w.load_section(section);w.state="playing"
		var candidates:=w.enemies.filter(func(e):return e.kind==CampaignHive.KIND)
		check(candidates.size()==1,"Optional hive lives in "+section)
		var hive: Dictionary=candidates[0]
		w.enemies.assign(candidates);w.bullets.clear();w.invulnerable=0.
		w.player=Vector2(float(hive.x)-170.,w.floor_at(float(hive.x)-170.))
		hive.wait=0.
		w.step_enemies(.01)
		check(hive.windup==CampaignHive.WINDUP and w.bullets.is_empty(),"Hive telegraphs before dropping anything")
		for tick in 170:w.step_enemies(.01)
		check(w.bullets.size()==3,"Hive emits exactly three sequential bombs on the first pass")
		check(absf(float(w.bullets.front().p.x)-float(w.bullets.back().p.x))>120.,"The pass bombards three distinct parts of the lane")
		for b in w.bullets:
			check(b.kind=="honeycomb" and b.v.y>0.,"Bombs travel downward without auto-aim")
		var at_x: float=w.player.x
		var floor: float=w.floor_at(at_x)
		var comb: Dictionary={"p":Vector2(at_x,floor-50.),"v":Vector2(0.,250.),"age":0.}
		CampaignHive.step_comb(w,comb,.01)
		check(float(comb.age)<99.,"A comb remains in flight before touching the surface")
		for tick in 25:
			if float(comb.age)>=99.:break
			CampaignHive.step_comb(w,comb,.01)
		check(w.blasts.any(func(b):return b.get("kind")=="honeycomb" and is_equal_approx(b.p.y,floor)),"A bomb splashes on actual support")
		check(w.hp==0,"Standing in the honey blast causes real damage")
		w.state="playing";w.hp=1;w.invulnerable=0.;w.bullets.clear()
		w.enemies.assign(candidates);w.platforms.clear();w.objects.clear()
		var shot_x: float=hive.x
		w.player=Vector2(shot_x,w.floor_at(shot_x))
		w.aim_direction=Vector2.UP
		w.fire_time=0.
		CampaignWeapons.fire(w)
		for tick in 45:w.step_bullets(.01)
		check(hive.hp==CampaignHive.HP-1,"A real upward pistol shot hits the hive's visible body")

	print("RESULT: %d hive, keeper and tally checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
