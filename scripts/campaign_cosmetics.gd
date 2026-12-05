class_name CampaignCosmetics
extends RefCounted

## 0.73.0 visual styles earned from lifetime profile totals. A style recolours
## the chain badge and score pop-ups, tints the player's own grenade aim line,
## or adds a short sparkle trail while sprinting. Only the view reads them: the
## world, hitboxes, speed, damage, score, rank and enemy art never change, and
## the sparkle trail is not drawn with reduced motion.

const DEFAULT := "lantern"
## Light inks only, so every chain caption keeps its contrast on dark outlines.
const ITEMS := [
	{"id":"lantern","need":"","goal":0},
	{"id":"berry_ink","need":"berries","goal":3,"chain":["ffe6ec","ffcdd8","ffb0c2","ff95ae","ff7b9a"]},
	{"id":"leaf_ink","need":"medals","goal":10,"chain":["eef9df","d9f2bd","c0e899","a6dd78","8fd35e"]},
	{"id":"berry_trail","need":"berries","goal":8,"trail":"ff8aa8"},
	{"id":"frost_arc","need":"medals","goal":20,"arc":"a8ecff"},
	{"id":"royal","need":"rank_s","goal":1,"chain":["f5ecff","e7d5ff","d6bcff","c6a3ff","b78cff"],"arc":"d2b6ff"},
	{"id":"beacon","need":"complete","goal":100,"chain":["e9fffb","cbfbf1","a9f4e4","8debd6","72e0c8"],"arc":"9ff3df","trail":"fff0a6"},
]

static func item(id: String) -> Dictionary:
	for entry in ITEMS:
		if entry.id==id:return entry
	return ITEMS[0]

static func known(id: String) -> bool:
	return ITEMS.any(func(entry):return entry.id==id)

static func ids() -> Array:
	return ITEMS.map(func(entry):return str(entry.id))

## [have, goal] of the lifetime total a style asks for.
static func progress(profile: Dictionary,id: String) -> Array:
	var entry:=item(id)
	var have:=0
	match str(entry.need):
		"berries":have=count(profile,"berries")
		"medals":have=count(profile,"medals")
		"rank_s":have=1 if bool(profile.get("rank_s",false)) else 0
		"complete":have=int(CampaignProgress.completion(safe(profile)).percent)
	return [have,int(entry.goal)]

static func count(profile: Dictionary,key: String) -> int:
	var value=profile.get(key,{})
	return value.size() if value is Dictionary else 0

## Profile with malformed record maps replaced by empty ones.
static func safe(profile: Dictionary) -> Dictionary:
	var clean:={}
	for key in ["sections","medals","berries"]:
		clean[key]=profile.get(key,{}) if profile.get(key,{}) is Dictionary else {}
	return clean

static func unlocked(profile: Dictionary,id: String) -> bool:
	if not known(id):return false
	var have:=progress(profile,id)
	return int(have[0])>=int(have[1])

## The saved choice when it exists and is earned; otherwise the default.
static func resolve(profile: Dictionary,id) -> String:
	var choice:=str(id) if id is String else ""
	return choice if unlocked(profile,choice) else DEFAULT

static func seen(profile: Dictionary) -> Array:
	var list=profile.get("cosmetics_seen",[])
	return Array(list).map(func(id):return str(id)) if list is Array else []

## Styles earned but not yet announced.
static func fresh(profile: Dictionary) -> Array:
	var told:=seen(profile)
	return ids().filter(func(id):return id!=DEFAULT and unlocked(profile,id) and not id in told)

static func parts(id: String) -> Array:
	var entry:=item(id)
	return ["chain","arc","trail"].filter(func(part):return entry.has(part))

## Five chain inks, shortest chain first.
static func chain_ink(id: String,fallback: Array) -> Array:
	var entry:=item(id)
	if not entry.has("chain"):return fallback
	return Array(entry.chain).map(func(hex):return Color(hex))

static func arc_tint(id: String,fallback: Color) -> Color:
	var entry:=item(id)
	return Color(entry.arc) if entry.has("arc") else fallback

static func trail(id: String) -> Color:
	var entry:=item(id)
	return Color(entry.trail) if entry.has("trail") else Color.TRANSPARENT

static func need_text(host,profile: Dictionary,id: String) -> String:
	var have:=progress(profile,id)
	var entry:=item(id)
	match str(entry.need):
		"rank_s":return host.t("style_need_rank_s")
		"complete":return host.t("style_need_complete")%mini(int(have[0]),int(have[1]))
	return host.t("style_need_"+str(entry.need))%[mini(int(have[0]),int(have[1])),int(have[1])]

static func describe(host,id: String) -> String:
	if parts(id).is_empty():return host.t("style_"+id)+" · "+host.t("style_part_default")
	return host.t("style_"+id)+" · "+", ".join(parts(id).map(func(part):return host.t("style_part_"+part)))

## A small colour swatch drawn at runtime (no image asset).
static func swatch(id: String,size: int,dim: bool) -> ImageTexture:
	var entry:=item(id)
	var inks: Array=[Color("ffd77f"),Color("ffc35a"),Color("ffad3d")]
	if entry.has("chain"):inks=[Color(entry.chain[1]),Color(entry.chain[2]),Color(entry.chain[4])]
	if entry.has("arc"):inks[1]=Color(entry.arc)
	if entry.has("trail"):inks[2]=Color(entry.trail)
	if entry.has("trail") and not entry.has("chain"):inks[0]=Color(entry.trail).lightened(.35)
	if entry.has("arc") and not entry.has("chain"):inks[0]=Color(entry.arc).lightened(.35);inks[2]=Color(entry.arc).darkened(.2)
	var image:=Image.create(size,size,false,Image.FORMAT_RGBA8)
	image.fill(Color("2a1b2e"))
	var band:=maxi(1,(size-4)/3)
	for i in 3:
		var ink: Color=inks[i]
		if dim:ink=ink.darkened(.55)
		image.fill_rect(Rect2i(2+i*band,2,band,size-4),ink)
	return ImageTexture.create_from_image(image)

static func choose(host,id: String) -> void:
	if not unlocked(host.saved,id):return
	host.cosmetic=id
	host.saved["cosmetic"]=id
	host.persist_profile()
	host.build_ui()

## Briefing page: every style, locked ones with the total they need.
static func build_page(host) -> void:
	var profile: Dictionary=host.saved
	var note: Label=host.paragraph(describe(host,host.cosmetic)+". "+host.t("style_note"),17)
	note.name="CampaignStyleNote"
	host.column.add_child(note)
	var grid:=GridContainer.new()
	grid.name="CampaignStyleGrid"
	grid.columns=1 if host.portrait else 2
	grid.add_theme_constant_override("h_separation",8)
	grid.add_theme_constant_override("v_separation",8)
	host.column.add_child(grid)
	var icon_size: int=maxi(18,roundi(host.font_size(20)*.8))
	for entry in ITEMS:
		var id: String=entry.id
		var open:=unlocked(profile,id)
		var caption: String=host.t("style_"+id)+("" if open else " · "+need_text(host,profile,id))
		var button: Button=host.action(caption,func():choose(host,id),id==host.cosmetic)
		button.name="CampaignStyle_"+id
		button.disabled=not open
		button.icon=swatch(id,icon_size,not open)
		button.alignment=HORIZONTAL_ALIGNMENT_LEFT
		button.accessibility_name=caption+(" · "+host.t("style_selected") if id==host.cosmetic else "")
		button.reparent(grid,false)
		button.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	var back: Button=host.action(CampaignFieldUI.text(host,"back"),func():host.menu_kind="briefing";host.build_ui())
	back.name="CampaignStyleBack"
	back.reparent(grid,false)
	back.size_flags_horizontal=Control.SIZE_EXPAND_FILL
