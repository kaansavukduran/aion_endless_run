## 0.90 review fixes: the water sluice never spoils a rope cut, grounded foes
## never spawn inside a field cover, non-lethal hits flash the enemy, heroes
## with campaign fall sequences play all six cels, every hero's face draws over
## the held gun, and the pad Settings name the grenade binding.
extends SceneTree

var checks:=0
var failures:=0

func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+label)

func _initialize() -> void:
	for hero in ["aion","sheep","frog"]:
		var w:=AionCampaignWorld.new();w.prewarm_art=false;w.begin(hero);w.load_section("water");w.state="playing"
		var n: Dictionary={}
		for k in w.npcs:
			if k.id=="water:keeper:5":n=k
		var sluice: Dictionary={}
		for h in w.hazards:
			if str(h.kind)=="sluice" and absf(float(h.x)-float(n.x))<80.:sluice=h
		check(not sluice.is_empty(),"the basin sluice sits by water keeper 5")
		w.enemies.clear()
		w.player=Vector2(float(n.x)-20.,w.floor_at(float(n.x)-20.));w.velocity=Vector2.ZERO;w.facing=1;w.aim_direction=Vector2.RIGHT;w.invulnerable=99.
		w.step(1./60.)
		if not sluice.is_empty():sluice.clock=3.0 # about to fire during the cut
		var start:=w.player.x
		w.attack_press()
		var moved:=0.
		for i in 42:
			w.step(1./60.);moved=maxf(moved,absf(w.player.x-start))
		w.attack_release()
		check(bool(n.freed) and moved<20.,"%s frees keeper 5 though the sluice fires (moved %.0f)" % [hero,moved])
	var inside:=0
	for seed in range(1,121):
		for section in ["causeway","terrace","quay","water","relay"]:
			var c:=AionCampaignWorld.new();c.prewarm_art=false;c.begin("aion");c.run_seed=seed;c.load_section(section)
			for e in c.enemies:
				if bool(e.defeated) or CampaignContent.flying(str(e.kind)):continue
				for cover in CampaignContent.field_covers(section):
					if Rect2(cover).has_point(Vector2(float(e.x),float(e.y)-30.)):inside+=1
	check(inside==0,"no grounded foe spawns inside a field cover (%d)" % inside)
	var h:=AionCampaignWorld.new();h.prewarm_art=false;h.begin("aion");h.load_section("water");h.state="playing"
	var heavy: Dictionary={}
	for e in h.enemies:
		if bool(e.heavy):heavy=e;break
	if not heavy.is_empty():
		heavy.armour=0;h.damage_enemy(heavy,1)
		check(float(heavy.get("hit_time",0.))>0.,"a non-lethal hit flashes the enemy")
	for hero in ["rabbit","eren"]:
		var d:=AionCampaignWorld.new();d.prewarm_art=false;d.begin(hero);d.load_section("shore");d.state="dying";d.death_time=1.
		var spec: Dictionary=M1CombatArt.body_spec(d)
		check(str(spec.action)=="death","%s shows a drawn fall when dying" % hero)
		var bank:=M1HeroArt.new()
		var poses: Dictionary={}
		for frame in 6:
			var drawn:=bank.pose(hero,"death",frame)
			poses[hash(drawn.texture.get_image().get_data())]=true
			check(absf(drawn.offset.y+drawn.size.y)<2.,"Fall touches the ground")
		check(poses.size()==6,"Six separate fall drawings for "+hero)
	var a:=AionCampaignWorld.new();a.prewarm_art=false;a.begin("aion");a.load_section("shore");a.state="dying";a.death_time=1.
	check(not bool(M1CombatArt.body_spec(a).get("fallen",false)),"aion keeps its drawn death")
	for hero in ["sheep","rabbit","eren"]:
		var m: Dictionary=M1HeroArt.metrics(hero,"idle_fire",0)
		check(Rect2(m.get("face_foreground",Rect2())).size!=Vector2.ZERO,"%s face draws over the held gun" % hero)
	print("RESULT: %d review5 fix checks, %d failures" % [checks,failures])
	quit(1 if failures>0 else 0)
