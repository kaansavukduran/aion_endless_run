class_name RunnerLandscapeView
extends RefCounted
const SOURCE := "res://assets/aionverse-landscapes.png" # Path only: pixels come from RunnerSourcePixels.
const META=preload("res://assets/LANDSCAPE-PROVENANCE.json")
const BIOMES := ["desert","snow","swamp","city","forest","volcano"]
var recent_panels: Dictionary = {}

func panel(kind: int, running: bool) -> Texture2D:
	if running and RunnerDeferredArt.available():
		if recent_panels.has(kind):return recent_panels[kind]
		var path := "res://assets/runner-panorama-%s.png"%BIOMES[kind]
		var texture := load(path) as Texture2D
		if recent_panels.size()>=2:recent_panels.erase(recent_panels.keys()[0])
		recent_panels[kind]=texture
		return texture
	var crop: Array=META.data.panels[kind]
	return RunnerSourcePixels.render_cell(SOURCE,Rect2i(crop[0],crop[1],crop[2],crop[3]))

## One anchored painting per biome: a large tree or observatory can never reflect
## into itself at a tile seam. The longitudinal travel stays under 0.04 world px/px.
static func framing(source: Vector2,view_width: float,height: float,progress: float) -> Rect2:
	var scale:=maxf(height/source.y,view_width*1.14/source.x)
	var extent: Vector2=(source*scale).ceil()
	var excess:=maxf(0.,extent.x-view_width)
	var travel:=minf(excess,RunnerWorld.BIOME_DISTANCE*.04)
	var left: float=(excess-travel)*.5+travel*clampf(progress,0.,1.)
	return Rect2(Vector2(-roundf(left),height-extent.y),extent)

func panorama(host,kind: int,_scroll: float,night: float,alpha: float=1.0,minimum_height: float=0.) -> void:
	var running: bool=host.world.state!="ready"
	var texture:=panel(kind,running)
	var progress:=.5
	if running and host.decorative_motion():
		# An outgoing biome keeps its final framing through the crossfade.
		progress=1. if kind!=host.world.biome() else fposmod(host.world.distance,RunnerWorld.BIOME_DISTANCE)/RunnerWorld.BIOME_DISTANCE
	var bounds:=framing(texture.get_size(),host.scene_w,ceilf(maxf(host.ground,minimum_height)),progress)
	var tint:=Color.WHITE.lerp(Color("7580ae"),night*.62)
	tint.a=alpha
	host.draw_texture_rect(texture,bounds,false,tint)

func foreground(host,scroll: float,night: float,biome_override: int=-1) -> void:
	var spacing:=350.0
	var travel: float=scroll*.38
	var start: int=floori(travel/spacing)
	var offset: float=fposmod(travel,spacing)
	var kind: int=host.world.biome()
	if biome_override>=0:kind=biome_override
	var clock: float=host.animation_clock() if host.decorative_motion() else 0.0
	var poses:=[0,1,0,2]
	for n in range(-1,ceili(host.scene_w/spacing)+2):
		var seed_value: int=absi((start+n)*137+kind*79)
		var x: float=n*spacing-offset+seed_value%71
		var frame: int=poses[posmod(int(clock/0.65)+seed_value,4)] if host.decorative_motion() else 0
		var pose: Dictionary=host.frames.pose("flora",kind,frame)
		var tint:=Color.WHITE.lerp(Color("7b80a1"),night*.4)
		tint.a=.88
		host.draw_texture_rect(pose.texture,Rect2((Vector2(x,host.ground)+pose.offset*float(pose.scale)).round(),pose.texture.get_size()*float(pose.scale)),false,tint)
