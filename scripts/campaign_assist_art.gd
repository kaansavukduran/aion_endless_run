class_name CampaignAssistArt
extends RefCounted

const DATA := preload("res://assets/MISSION1-ASSIST-ART.json")
const SHEET := preload("res://assets/mission1-assists.png")
static var frames: Dictionary={}

static func owl_drop_frame(phase_age: float) -> int:
	return clampi(int(phase_age/CampaignAssists.DROP_FRAME_SECONDS),0,5)

static func owl_stone_origin(assist: Dictionary, frame: int) -> Vector2:
	var talon: Array=DATA.data.drop_stone_centers[frame]
	var origin: Array=DATA.data.anchors[1]
	var offset:=Vector2((float(talon[0])-float(origin[0]))*int(assist.facing),float(talon[1])-float(origin[1]))
	return Vector2(float(assist.x),float(assist.y))+offset*float(DATA.data.scale[1])

static func pose(assist: Dictionary, animated: bool, reduced: bool = false) -> Dictionary:
	var row:=4
	var frame:=0
	var phase: String=assist.phase
	if assist.kind=="owl":
		row=1 if phase in ["drop","drop_recover"] else 0
		if row==1:
			frame=owl_drop_frame(float(assist.phase_age))
		else:
			# The downstroke flows into a level glide before the next recovery.
			var beat:=fposmod(float(assist.age),1.56)
			if beat<.92:
				frame=floori(beat/.92*int(DATA.data.counts[0]))
			else:
				row=5
				frame=mini(3,floori((beat-.92)/.16))
	elif phase in ["bite","bite_recover"]:
		row=3
		frame=clampi(int(float(assist.phase_age)/CampaignAssists.BITE_DURATION*6.),0,5)
	elif phase in ["run","depart"]:
		row=2
		var cycle:=fposmod(float(assist.get("stride",0.)),132.)/132.
		frame=floori(cycle*int(DATA.data.counts[row]))
	else:
		frame=posmod(int(float(assist.age)*2.5),int(DATA.data.counts[row]))
	if reduced and animated:
		if row==2:frame-=frame%3
		elif row==0 or row==5:row=0;frame=0
		elif row==1:frame=CampaignAssists.DROP_RELEASE_FRAME
		elif row==3:frame=2
		else:frame=0
	if not animated and row==5:row=0
	if not animated:frame=CampaignAssists.DROP_RELEASE_FRAME if row==1 else (2 if row==3 else 0)
	var key:=Vector2i(frame,row)
	if not frames.has(key):
		var cell: Array=DATA.data.cell
		var size:=Vector2(float(cell[0]),float(cell[1]))
		var origin: Array=DATA.data.anchors[row]
		var scale: float=DATA.data.scale[row]
		var texture:=AtlasTexture.new()
		texture.atlas=SHEET
		var index:=int(DATA.data.starts[row])+frame
		var columns:=int(DATA.data.columns)
		texture.region=Rect2(Vector2(index%columns,floori(float(index)/columns))*size,size)
		texture.filter_clip=true
		frames[key]={"texture":texture,"offset":-Vector2(float(origin[0]),float(origin[1]))*scale,
			"size":size*scale,"source_row":row,"source_frame":frame}
	return frames[key]
