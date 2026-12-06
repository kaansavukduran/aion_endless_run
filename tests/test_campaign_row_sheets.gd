## Exact source and lazy-load contracts, not ordinary-input/browser evidence.
extends SceneTree
const Rows=preload("res://scripts/campaign_row_sheets.gd")
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL: "+message)
func expected_pixels(sheet: Image,f: Dictionary) -> Image:
	var b: Array=f.bounds
	var result:=Image.create_empty(int(b[2]-b[0])+4,int(b[3]-b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):result.blit_rect(sheet,Rect2i(int(f.rect[0])+int(run[1]),int(f.rect[1])+int(run[0]),int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	return result
func _initialize() -> void:call_deferred("run")
func run() -> void:
	var catalogue:=CampaignCatalog.new();var effects:=CampaignEffectsArt.new()
	var banks: Dictionary={"legacy-deaths":CampaignEffectsArt.DATA.data.banks["legacy-deaths"]}
	check(Rows.DATA.data.groups.has("legacy-deaths"),"The original enemy death art retains its mask-registered rows")
	for key in banks:
		var atlas: Dictionary=banks[key];var source: Image=RunnerSourcePixels.image("res://"+str(atlas.path));source.convert(Image.FORMAT_RGBA8)
		var group: Dictionary=Rows.DATA.data.groups[key]
		check(FileAccess.get_sha256("res://"+str(atlas.path))==str(group.source_sha256),"Original approved source is preserved byte for byte: "+key)
		check(group.rows.size()==atlas.frames.size(),"Every original source row has exactly one strip: "+key)
		for row in atlas.frames.size():
			var strip: Dictionary=Rows.entry(key,row)
			check(FileAccess.get_sha256("res://"+str(strip.path))==str(strip.sha256),"The actual lazy strip matches its recorded source hash")
			var pixels: Image=RunnerSourcePixels.image("res://"+str(strip.path));pixels.convert(Image.FORMAT_RGBA8)
			var c: Array=strip.source_crop
			check(pixels.get_data()==source.get_region(Rect2i(int(c[0]),int(c[1]),int(c[2]),int(c[3]))).get_data(),"Every unscaled RGBA byte in this source row is unchanged")
			check(pixels.get_width()==int(c[2]) and pixels.get_height()==int(c[3]) and pixels.get_data_size()<=source.get_data_size()/7.,"A requested row decodes a small strip instead of the full 8/9-row source")
			for frame in atlas.frames[row].size():
				var f: Dictionary=atlas.frames[row][frame]
				var actual: Dictionary=effects.death(CampaignEffectsArt.LEGACY[row],frame)
				check(RunnerSourcePixels.logical_image(actual.texture).get_data()==expected_pixels(source,f).get_data(),"Actual bank output preserves every registered masked RGBA pixel, including gutters")
				var b: Array=f.bounds;var scale: float=atlas.scales[row]
				check(Vector2(actual.offset).is_equal_approx(Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale),"Runtime actor offset and original anatomical scale are unchanged")
	# The keeper walk and jog directly sample GPU-resident art regions. Verify
	# the actual imported RGBA, public frame mapping, and runtime registration.
	var grounded_contacts:=0
	var aerial_frames:=0
	var meta: Dictionary=CampaignCatalog.KEEPER_GAITS.data
	check(meta.variants.size()==8 and meta.frames_per_gait==12,"Every keeper has two twelve-cel gait registrations")
	for row in 8:
		var variant: Dictionary=meta.variants[row]
		for gait in ["walk","jog"]:
			var clip: Dictionary=variant[gait]
			var path: String="res://"+str(clip.path)
			check(FileAccess.get_sha256(path)==str(clip.sha256),"The authored gait is the hash-registered production asset")
			var source:=RunnerSourcePixels.image(path)
			var base:=CampaignCatalog.WALK_START if gait=="walk" else CampaignCatalog.JOG_START
			for frame in CampaignCatalog.GAIT_LENGTH:
				var pose:=catalogue.pose("rescue-npcs",row,base+frame)
				var slot: AtlasTexture=pose.texture
				var b: Array=clip.frames[frame].bounds
				var tile:=Vector2i(frame%int(meta.columns),floori(float(frame)/int(meta.columns)))*int(meta.cell)
				var crop:=Rect2i(int(b[0]),int(b[1]),int(b[2]-b[0]),int(b[3]-b[1])).grow(2)
				var region:=Rect2i(tile+crop.position,crop.size)
				check(slot.filter_clip and Rect2i(slot.region)==region and slot.atlas.resource_path==path,"The gait references its own registered GPU atlas slice")
				var drawn:=slot.get_image()
				drawn.convert(Image.FORMAT_RGBA8)
				var expected:=source.get_region(region)
				expected.convert(Image.FORMAT_RGBA8)
				check(drawn.get_data()==expected.get_data(),"The drawn gait cel matches every registered RGBA texel")
				var plant: Dictionary=clip.frames[frame]
				if plant.support=="air":
					aerial_frames+=1
					check(not plant.has("contact"),"An airborne boot has no registered support point")
				else:
					grounded_contacts+=1
					var contact:=Vector2i(roundi(plant.contact[0]),roundi(plant.contact[1]))-crop.position
					var visible:=false
					for dy in range(-1,2):
						for dx in range(-1,2):
							var sample:=contact+Vector2i(dx,dy)
							if Rect2i(Vector2i.ZERO,drawn.get_size()).has_point(sample) and drawn.get_pixelv(sample).a8>=128:
								visible=true
					check(visible,"Every registered support foot lands on visible boot ink within one source pixel")

				check(pose.source_frame==base+frame and pose.gait==gait and pose.gait_frame==frame,"Public pose indices select the corresponding gait and phase")
				var origin:=Vector2(meta.origin[0],meta.origin[1])
				check(Vector2(pose.offset).is_equal_approx((Vector2(crop.position)-origin)*float(variant.scale)),"All cels keep their fixed body scale and full-canvas registration")

	check(grounded_contacts+aerial_frames==8*2*CampaignCatalog.GAIT_LENGTH and grounded_contacts>0 and aerial_frames>0,"Support and flight cover every registered production pose")
	CampaignCatalog.keeper_strips.clear()
	CampaignEffectsArt.cache.clear()
	RunnerSourcePixels.sheets.clear()
	RunnerSourcePixels.recent.clear()
	RunnerSourcePixels.section_paths.clear()
	RunnerSourcePixels.current_section=""
	var before:=RunnerSourcePixels.decodes
	var walk:=catalogue.pose("rescue-npcs",3,6)
	var next:=catalogue.pose("rescue-npcs",3,7)
	check(RunnerSourcePixels.decodes==before and CampaignCatalog.keeper_strips.size()==1 and walk.texture.atlas==next.texture.atlas,"A walk loads one borrowed row texture with no CPU image decoding per pose")
	var jog:=catalogue.pose("rescue-npcs",3,18)
	check(jog.texture.atlas!=walk.texture.atlas and CampaignCatalog.keeper_strips.size()==2,"Jogging loads only the second gait for this identity")
	catalogue.pose("rescue-npcs",5,6)
	CampaignCatalog.keep_gait_rows({5:true})
	check(CampaignCatalog.keeper_strips.size()==1 and CampaignCatalog.keeper_strips.has(Vector2i(5,6)),"Changing section releases offstage identities from the gait cache")
	effects.death("gnome",0)
	check(RunnerSourcePixels.decodes==before+1 and RunnerSourcePixels.sheets.has("res://"+str(Rows.entry("legacy-deaths",1).path)),"First enemy defeat loads exactly its original death row")
	check(not RunnerSourcePixels.sheets.has("res://assets/keepers-walk.png") and not RunnerSourcePixels.sheets.has("res://assets/legacy-deaths.png"),"The runtime banks never decode either retired master sheet")
	print("RESULT: %d exact campaign row-strip checks, %d failures"%[checks,failures]);quit(1 if failures else 0)
