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
	if effects==null:
		effects=CampaignEffectsArt.new()
		catalogue=CampaignCatalog.new()
		heroes=M1HeroArt.new()
		items=ForgeItemBank.new()
	if w.section == "arena":M1FinaleForgeArt.prewarm()
	var kinds:={}
	for e in w.enemies:
		if not bool(e.mini) and str(e.kind) in CampaignEffectsArt.LEGACY:kinds[str(e.kind)]=true
		if e.kind == CampaignHive.KIND:kinds[CampaignHive.KIND] = true
	if kinds.erase(CampaignHive.KIND):
		for frame in 12:CampaignHive.death_pose(frame)
	for kind in kinds:
		for frame in 6:effects.death(kind,frame)
	# Icons for this section's pickups and crate contents (crates break into
	# their kind), so the first one on screen does not decode the item sheet.
	var item_kinds:={}
	for item in w.pickups:item_kinds[str(item.kind)]=true
	for crate in w.crates:item_kinds[str(crate.kind)]=true
	for kind in item_kinds:
		if ForgeItemBank.DATA.data.frames.has(kind) or ForgeItemBank.SUPPLY_CELLS.has(kind):items.pose(kind)
	var variants:={}
	for npc in w.npcs:variants[int(npc.get("variant",0))]=true
	if w.section=="fork_one":variants[CampaignRoutes.DRY_KEEPER_VARIANT]=true
	for variant in variants:
		for frame in 12:catalogue.pose("rescue-npcs",variant,frame)
	var actions: Array=M1HeroActionArt.CONTACT_ACTIONS.duplicate()
	if str(w.section)=="fork_one":actions.append_array(M1HeroActionArt.TUNNEL_ACTIONS)
	if w.character=="aion":
		# Decode the shared low sheet during the travel fade, before the first duck.
		for action in ["crouch_walk","crouch_fire"]:
			for frame in int(M1HeroArt.clip_spec("aion",action).frames):heroes.pose("aion",action,frame)
		actions.append_array(M1HeroActionArt.LOW_ACTIONS)
	# The first step back, grenade or hit reads the hero's redraw sheet.
	actions.append_array(M1HeroActionArt.ACTIONS);actions.append_array(M1HeroActionArt.REACTION_ACTIONS)
	for action in actions:
		if not M1HeroActionArt.supports(str(w.character),action):continue
		for frame in int(M1HeroActionArt.clip_spec(str(w.character),action).frames):M1HeroActionArt.pose(str(w.character),action,frame)
