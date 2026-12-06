class_name CampaignPrewarm
extends RefCounted
## Runs inside load_section, behind the travel fade. Cuts the frames a section
## is about to need for the first time (first kill of each enemy kind, the
## hero's knife and rescue cut, captives and their walk-away, the fork tunnel
## crawl) so those moments do not decode a whole source sheet mid-play.
## Cut frames live in each bank's process-wide cache, so this is paid once per
## session; frames already cut cost a dictionary lookup.
static var effects: CampaignEffectsArt
static var catalogue: CampaignCatalog
static var heroes: M1HeroArt
static var items: ForgeItemBank

static func section(w) -> void:
	var window:=DisplayServer.window_get_size()
	CampaignEnvironmentView.prepare_panorama(str(w.section),window.y>window.x)
	if effects==null:
		effects=CampaignEffectsArt.new()
		catalogue=CampaignCatalog.new()
		heroes=M1HeroArt.new()
		items=ForgeItemBank.new()
		# The re-inked pickup atlas and calibrated held weapons use separate
		# source grids. Cache held silhouettes before the first weapon swap.
		for kind in M1HeldWeaponBank.DATA.data.weapons:
			M1HeldWeaponBank.texture(items,kind)
		for kind in ForgeItemBank.COLOR_PASS.data.pickups:
			items.pose(kind)
	if w.section == "arena":M1FinaleForgeArt.prewarm()
	if w.section in ["fork_one","water","relay"]:M1FinaleForgeArt.prewarm_hardware()
	var painted: Dictionary={}
	for enemy in w.enemies:
		var kind:=str(enemy.kind)
		if CampaignContent.NEW_ENEMIES.has(kind):
			var entry: Dictionary=CampaignContent.NEW_ENEMIES[kind]
			painted[Vector2i(["water-enemies","garden-enemies","root-enemies"].find(str(entry.atlas)),int(entry.row))]=str(entry.atlas)
		elif kind in CampaignContent.HEAVIES:
			painted[Vector2i(3,CampaignContent.HEAVIES.find(kind)*4)]="heavy-machines"
		elif bool(enemy.mini):
			var role:=["current_guard","terrace_guard","drill_guard"].find(str(enemy.get("mini_role","current_guard")))
			if role>=0:painted[Vector2i(4,role*4)]="mini-bosses"
	for group in painted:catalogue.pose(painted[group],group.y,0)
	var kinds:={}
	for e in w.enemies:
		if not bool(e.mini) and str(e.kind) in CampaignEffectsArt.LEGACY:kinds[str(e.kind)]=true
		if e.kind == CampaignHive.KIND:kinds[CampaignHive.KIND] = true
	if kinds.erase(CampaignHive.KIND):
		for frame in 12:CampaignHive.death_pose(frame)
	for kind in kinds:
		for frame in 6:effects.death(kind,frame)
	var variants:={}
	for npc in w.npcs:variants[int(npc.get("variant",0))]=true
	if w.section=="fork_one":variants[CampaignRoutes.DRY_KEEPER_VARIANT]=true
	CampaignCatalog.keep_gait_rows(variants)
	for variant in variants:
		for frame in CampaignCatalog.WALK_START:catalogue.pose("rescue-npcs",variant,frame)
		# Loading once per gait primes its entire GPU atlas.
		for start in [CampaignCatalog.WALK_START,CampaignCatalog.JOG_START]:
			catalogue.pose("rescue-npcs",variant,start)
	var actions: Array=M1HeroActionArt.CONTACT_ACTIONS.duplicate()
	if str(w.section)=="fork_one":actions.append_array(M1HeroActionArt.TUNNEL_ACTIONS)
	if str(w.character) in M1HeroArt.HEROES:
		# Every base clip frame (30 cels), so a pose first reached mid-play does
		# not decode the hero sheet after a warm-up released it.
		for action in M1HeroArt.ACTIONS:
			for frame in int(M1HeroArt.clip_spec(str(w.character),action).frames):heroes.pose(str(w.character),action,frame)
	if w.character=="aion":actions.append_array(M1HeroActionArt.LOW_ACTIONS)
	# The first step back, grenade or hit reads the hero's redraw sheet.
	actions.append_array(M1HeroActionArt.ACTIONS);actions.append_array(M1HeroActionArt.REACTION_ACTIONS)
	for action in actions:
		if not M1HeroActionArt.supports(str(w.character),action):continue
		for frame in int(M1HeroActionArt.clip_spec(str(w.character),action).frames):M1HeroActionArt.pose(str(w.character),action,frame)
