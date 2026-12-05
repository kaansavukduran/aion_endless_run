class_name CampaignGrenadeArt
extends RefCounted

## Original sheet: one grenade and seven authored ignition/fire/smoke cels.
## A bounded process-wide cache; visual playback never changes fuse or damage.
const SHEET: Texture2D=preload('res://assets/m1_grenade_fx.png')
const LIFE := .72
const OBJECT_CELL_SIZE := CampaignGrenade.PROP_DISPLAY_CELL
const GRENADE_PIVOT := CampaignGrenade.PROP_CENTER_PIXEL/CampaignGrenade.PROP_SOURCE_CELL
const CEL_ENDS := [.045,.095,.18,.28,.41,.56,.72]
static var cells: Dictionary={}

static func _cell(index: int) -> AtlasTexture:
 if cells.has(index):return cells[index]
 var texture:=AtlasTexture.new();texture.atlas=SHEET
 var side: float=float(SHEET.get_width())/4.
 texture.region=Rect2(Vector2(index%4,index/4)*side,Vector2(side,side))
 texture.filter_clip=true;cells[index]=texture;return texture

static func draw_bomb(view,bomb: Dictionary) -> void:
 var p: Vector2=view.at(Vector2(bomb.p))
 var reduced: bool=view.host.options.reduced_motion or not view.host.motion_enabled
 var angle: float=0. if reduced else float(bomb.get('angle',0.))
 # The same held/flying dimensions prevent a size pop at release.
 view.draw_set_transform(p,angle,Vector2.ONE)
 view.draw_texture_rect(_cell(0),Rect2(-GRENADE_PIVOT*OBJECT_CELL_SIZE,Vector2.ONE*OBJECT_CELL_SIZE),false)
 view.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
 for contact in bomb.get('contacts',[]):
  if Vector2(contact.normal)!=Vector2.UP:continue
  var age: float=float(contact.age);var fade: float=1.-age/.24
  var center: Vector2=view.at(Vector2(contact.p))
  # Grounded chips spread only from an observed physical floor contact.
  for i in 5:
   var side: float=-1. if i%2 else 1.
   var offset:=Vector2(side*(4.+float(i)*2.+age*35.),-4.-sin(age/.24*PI)*(3.+i))
   view.draw_rect(Rect2((center+offset).round(),Vector2(3,2)),Color(.67,.60,.49,fade*.7))

static func draw_held(view) -> void:
 var w=view.world
 if w.grenade_throw.is_empty() or bool(w.grenade_throw.get('released',false)):return
 if M1HeroArt.has(str(w.character)):
  var metrics: Dictionary=M1CombatArt.metrics(w)
  if bool(metrics.get('grenade_embedded',false)):return
 # Same anchor feeds this image and the simulation release object.
 var p: Vector2=view.at(Vector2(w.player)+CampaignGrenade.hand_offset(w))
 view.draw_texture_rect(_cell(0),Rect2(p-GRENADE_PIVOT*OBJECT_CELL_SIZE,Vector2.ONE*OBJECT_CELL_SIZE),false)

static func draw_aim(view,trajectory: Dictionary) -> void:
 var ink:=Color("281e2c")
 var chalk:=Color("fff1d2")
 var accent:=Color(view.world.COLORS[view.world.character]).lerp(chalk,.54)
 # A visual style may tint the player's own aim line; outlines stay dark.
 if view.has_method("cosmetic"):accent=CampaignCosmetics.arc_tint(view.cosmetic(),accent)
 var points: PackedVector2Array=trajectory.points
 var end: Vector2=view.at(trajectory.blast)
 var origin: Vector2=view.at(points[0])
 # The radius shows the ordinary affected lane. Armoured turrets and the
 # Root Engine use their own damage rules and share the target indicators.
 view.draw_circle(end,CampaignGrenade.ENEMY_BLAST_RADIUS,Color(accent,.075))
 view.draw_arc(end,CampaignGrenade.ENEMY_BLAST_RADIUS,0.,TAU,64,Color(ink,.91),5.)
 view.draw_arc(end,CampaignGrenade.ENEMY_BLAST_RADIUS,0.,TAU,64,Color(chalk,.69),2.)
 for target in CampaignGrenade.blast_targets(view.world,trajectory.blast):
  var p: Vector2=view.at(target)
  if not Rect2(Vector2.ZERO,Vector2(view.scene_w,view.scene_h)).has_point(p):continue
  for side in [-1.,1.]:
   var tick:=p+Vector2(side*18.,-11.)
   var marks:=PackedVector2Array([tick+Vector2(-side*6.,0.),tick,tick+Vector2(0.,7.)])
   view.draw_polyline(marks,ink,5.)
   view.draw_polyline(marks,chalk,2.)
 var previous:=Vector2.INF
 for index in range(1,points.size()-1):
  var p: Vector2=view.at(points[index])
  if previous.distance_squared_to(p)<121. or p.distance_squared_to(end)<430.:continue
  previous=p
  var fade:=lerpf(1.,.70,float(index)/points.size())
  view.draw_rect(Rect2(p-Vector2(5,5),Vector2(10,10)),Color(ink,.96))
  view.draw_rect(Rect2(p-Vector2(3,3),Vector2(6,6)),Color(accent,fade))
 var play_edge:=Rect2(Vector2(26.,104.),Vector2(maxf(1.,view.scene_w-52.),maxf(1.,view.scene_h-160.)))
 var marker:=end.clamp(play_edge.position,play_edge.end)
 if marker!=end:
  var outward:=marker.direction_to(end)
  var cross:=outward.orthogonal()
  var tail:=marker-outward*14.
  var arrow:=PackedVector2Array([tail+cross*10.,marker+outward*4.,tail-cross*10.])
  view.draw_polyline(arrow,ink,8.)
  view.draw_polyline(arrow,chalk,3.)
 else:
  view.draw_arc(end,17.,0.,TAU,20,ink,7.)
  view.draw_arc(end,17.,0.,TAU,20,accent,3.)
  for direction in [Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT]:
   view.draw_line(end+direction*11.,end+direction*20.,chalk,2.)
 var contact: Vector2=trajectory.contact
 if contact.is_finite() and play_edge.has_point(view.at(contact)):
  var p: Vector2=view.at(contact)
  if p.distance_to(marker)<21.:p+=Vector2(0.,-24.)
  diamond(view,p,9.,ink)
  diamond(view,p,5.,chalk)
 draw_gauge(view,origin,trajectory,ink,chalk,accent)

static func diamond(view,p: Vector2,span: float,color: Color) -> void:
 view.draw_colored_polygon(PackedVector2Array([p+Vector2(0.,-span),p+Vector2(span,0.),p+Vector2(0.,span),p+Vector2(-span,0.)]),color)

static func draw_gauge(view,origin: Vector2,trajectory: Dictionary,ink: Color,chalk: Color,accent: Color) -> void:
 if view.font==null:return
 var size: int=clampi(view.host.font_size(16),16,32)
 var angle:="%d°"%roundi(rad_to_deg(float(trajectory.angle)))
 var text_w: float=ceilf(view.font.get_string_size(angle,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x)
 var height: float=ceilf(view.font.get_height(size))+12.
 var width: float=text_w+76.
 var scale: float=view.scene_h/view.host.view_h
 var area:=Rect2(Vector2(10.,view.host.camera_hud_edge()+18.),Vector2(view.scene_w-20.,view.scene_h-24.-view.host.camera_hud_edge()-18.))
 if area.size.x<width or area.size.y<height:return
 var top:=origin+Vector2(-width*.5,-height-48.)
 if top.y<area.position.y:top=origin+Vector2(42.,10.)
 top=top.clamp(area.position,area.end-Vector2(width,height)).round()
 var capsule:=Rect2(top,Vector2(width,height))
 for button in view.host.actions.values():
  if not is_instance_valid(button) or not button.visible:continue
  var blocked:=Rect2(button.position*scale,button.size*scale).grow(6.)
  if capsule.intersects(blocked):
   capsule.position.y=maxf(area.position.y,blocked.position.y-height-6.)
 view.draw_rect(capsule,Color(ink,.97))
 view.draw_rect(capsule,Color(chalk,.76),false,1.)
 view.draw_string(view.font,capsule.position+Vector2(7.,6.+view.font.get_ascent(size)),angle,HORIZONTAL_ALIGNMENT_LEFT,-1,size,chalk)
 var filled:=clampi(ceili(inverse_lerp(CampaignGrenade.FORCE_MIN,CampaignGrenade.FORCE_MAX,float(trajectory.force))*4.)+1,1,5)
 for index in 5:
  var segment:=Rect2(capsule.position+Vector2(text_w+14.+index*11.,floorf((height-11.)*.5)),Vector2(8.,11.))
  view.draw_rect(segment,Color(chalk,.38),false,1.)
  if index<filled:view.draw_rect(segment.grow(-1.),accent)

static func draw_blast(view,blast: Dictionary) -> void:
 var age: float=float(blast.age)
 var cel:=6
 for i in CEL_ENDS.size():
  if age<float(CEL_ENDS[i]):cel=i;break
 var reduced: bool=view.host.options.reduced_motion or not view.host.motion_enabled
 # Remain a recognizable impact and smoke cue with less brightness/motion.
 # Fire reads as an impact; smoke must leave threats and support legible.
 var opacity: float=[1.,.95,.80,.52,.40,.28,.18][cel]
 var tint:=Color(1,1,1,opacity*(.68 if reduced else 1.))
 var size:=Vector2(320,320)
 view.draw_texture_rect(_cell(cel+1),Rect2(view.at(Vector2(blast.p))-size*.5,size),false,tint)
