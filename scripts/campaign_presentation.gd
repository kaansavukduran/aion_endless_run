class_name CampaignPresentation
extends Control

## Shows the same registered poses used by the playable actor.
var host
var tutorial_topic := ""
var frames := RunnerFrameBank.new()
var clock := 0.0
var topic_index := 0
var rendered_source := ""
var rendered_frame := -1

func _ready() -> void:
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	frames=host.view.frames
	if tutorial_topic!="":return
	var stack:=VBoxContainer.new();stack.position=Vector2(16,size.y*.22);stack.size.x=size.x-32.;stack.add_theme_constant_override("separation",12);add_child(stack)
	for row in [[host.t("won"),26,"ffcf8c"],[host.t("lights_restored"),17,"f5ebd9"]]:
		var line:=Label.new();line.text=row[0];line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER;line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;line.add_theme_font_override("font",host.view.font);line.add_theme_font_size_override("font_size",host.font_size(int(row[1])));line.add_theme_color_override("font_color",Color(row[2]));stack.add_child(line)

func _process(dt: float) -> void:
	if not is_visible_in_tree():return
	clock+=minf(dt,.05)
	queue_redraw()

# The controls page uses the same cast as the level, including the
# last example. Never substitute an old Endless character on that page.
func lesson_action(hero: String) -> String:
	if topic_index < 4:return ["walk","air_fire","idle_fire","grenade_throw"][topic_index]
	match hero:
		"rabbit", "eren":return "crouch_fire"
		"aion":return "air_fire"
		"sheep":return "walk"
		_:return "skill"

func lesson_pose(progress: float) -> Dictionary:
	var hero: String=host.world.character
	var action := lesson_action(hero)
	var clip := M1HeroArt.clip_spec(hero,action)
	var count := int(clip.frames)
	var fps := float(count) if action=="crouch_fire" else float(clip.fps)
	return host.view.m1_heroes.pose(hero, action, posmod(int(progress*fps), count))

var lesson_heights := {}
func lesson_height(hero: String) -> float:
	# Reserve space for the full cycle, including folded legs and raised ears.
	# Read only registration metadata. Do not load the other textures.
	var action := lesson_action(hero)
	var key := hero + "/" + action
	if not lesson_heights.has(key):
		var height := 1.
		for index in int(M1HeroArt.clip_spec(hero, action).frames):
			var pose := M1HeroArt.metrics(hero, action, index)
			height = maxf(height, -float(pose.offset.y))
		lesson_heights[key] = height
	return lesson_heights[key]

func _draw() -> void:
	if host==null:return
	var motion: bool=host.motion_enabled and not host.options.reduced_motion
	var progress:=clock if motion else 0.
	if tutorial_topic!="":
		# Each topic demonstrates the same action family as the real player.
		var hero: String=host.world.character
		var center:=Vector2(size.x*.5,size.y-12.).round()
		var jump := lesson_action(hero)=="air_fire"
		var rise := minf(34., size.y*.20) if jump else 0.
		var ratio := clampf((size.y-16.-rise)/lesson_height(hero), .01, 1.)
		draw_line(Vector2(20,size.y-10),Vector2(size.x-20,size.y-10),Color("a67e56"),3.)
		if jump:center.y-=roundf(absf(sin(progress*2.))*rise)
		var pose:=lesson_pose(progress)
		rendered_source=str(pose.source_key);rendered_frame=int(pose.source_frame)
		if topic_index==4 and hero=="sheep":
			var follower := lesson_pose(maxf(0.,progress-.16))
			var lead := center-Vector2(55.*ratio,0.)
			draw_texture_rect(follower.texture, Rect2(lead+follower.offset*ratio*.67,follower.size*ratio*.67), false)
		draw_texture_rect(pose.texture,Rect2(center+pose.offset*ratio,pose.size*ratio),false)
		if topic_index in [2,3]:
			var x:=center.x+35.*ratio+fmod(progress*110.,maxf(1.,size.x*.5-35.*ratio-10.))
			draw_rect(Rect2(Vector2(x,center.y-38.*ratio),Vector2(8,3)),Color("ffcf8c"))
		if topic_index==3:
			var angle:=progress*3.
			draw_circle(center+Vector2(65.,-30.-absf(sin(angle))*32.)*ratio,7.,Color(AionCampaignWorld.COLORS[host.world.character]))
		return
	if host.presentation_stage!="victory":return
	draw_rect(Rect2(Vector2.ZERO,size),Color("171320b8"))
	var color:=Color("ffcf8c")
	var pose: Dictionary
	if M1HeroArt.has(host.world.character):
		var action: String="idle_fire"
		var clip: Dictionary=M1HeroArt.clip_spec(host.world.character,action)
		pose=host.view.m1_heroes.pose(host.world.character,action,posmod(int(progress*float(clip.fps)),int(clip.frames)))
	else:
		var row:=frames.hero_row(host.world.character)
		pose=frames.pose("heroes",row,frames.cycle("heroes",row,progress,1.))
	rendered_source=str(pose.get("source_key",""));rendered_frame=int(pose.get("source_frame",0))
	var center:=Vector2(size.x*.5,size.y*.76)
	var dimensions: Vector2=pose.get("size",pose.texture.get_size()*float(pose.get("scale",1.)))
	draw_texture_rect(pose.texture,Rect2(center+Vector2(pose.offset)*float(pose.get("scale",1.)),dimensions),false)
	for i in 8:
		var angle:=TAU*float(i)/8.
		var p:=center+Vector2.from_angle(angle)*(65.+(sin(progress*3.+i)*5. if motion else 0.))
		draw_rect(Rect2(p.round(),Vector2(4,4)),color)
