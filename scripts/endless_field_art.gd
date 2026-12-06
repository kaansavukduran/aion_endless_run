extends RefCounted
## Endless-only atlases use strings so their imports can stay in the optional web pack.
const DEFEATS := "res://assets/runner-creature-defeats.png"
const LEDGES := "res://assets/runner-biome-ledges.png"
const DETAILS := "res://assets/runner-field-details.png"
const DEFEAT_CELL := Vector2i(320,320)
const DETAIL_CELL := Vector2i(192,192)
# Pivot matches the live species' eye and the grounded species' contact sole.
const PIVOTS := [Vector2(164,236),Vector2(161,290),Vector2(182,290),Vector2(157,223)]
const SCALES := [.315,.237,.270,.271]
const LEDGE_FLOOR := [5.,9.,41.,8.,10.,6.]
const LEDGE_WIDTH := [448.,448.,372.,448.,448.,448.]
const SHAFT_DARK := [Color("29202b"),Color("172032"),Color("172328"),Color("251e29"),Color("1c2027"),Color("231b27")]

static func defeat_frame(age: float,motion: bool) -> int:
	if not motion:return 3
	if age<.09:return 0
	if age<.24:return 1
	if age<.43:return 2
	return 3

static func draw_defeat(canvas: Node2D,row: int,anchor: Vector2,floor_y: float,age: float,motion: bool) -> void:
	var frame:=defeat_frame(age,motion)
	var texture:=RunnerSourcePixels.render_cell(DEFEATS,Rect2i(Vector2i(frame,row)*DEFEAT_CELL,DEFEAT_CELL))
	var phase:=clampf(age/.65,0.,1.) if motion else 1.
	if row==0:anchor.y+=minf(maxf(0.,floor_y-anchor.y-17.),phase*phase*100.)
	if row==1:anchor.y=lerpf(anchor.y,floor_y,smoothstep(0.,.7,phase))
	if row==3:anchor.y-=phase*5.
	var factor: float=SCALES[row]
	canvas.draw_texture_rect(texture,Rect2((anchor-PIVOTS[row]*factor).round(),Vector2(DEFEAT_CELL)*factor),false)

static func draw_ledge(canvas: Node2D,biome: int,feet: Vector2) -> void:
	var size:=Vector2i(512,128)
	var texture:=RunnerSourcePixels.render_cell(LEDGES,Rect2i(Vector2i(0,biome)*size,size))
	var scale: float=136./LEDGE_WIDTH[biome]
	var pivot:=Vector2(256.,LEDGE_FLOOR[biome])
	canvas.draw_texture_rect(texture,Rect2((feet-pivot*scale).round(),Vector2(size)*scale),false)

static func detail(row: int,column: int) -> Texture2D:
	return RunnerSourcePixels.render_cell(DETAILS,Rect2i(Vector2i(column,row)*DETAIL_CELL,DETAIL_CELL))

static func draw_pit(canvas: Node2D,biome: int,opening: Rect2) -> void:
	canvas.draw_rect(opening,SHAFT_DARK[biome])
	var width:=minf(44.,floorf(opening.size.x*.32))
	var height:=minf(84.,opening.size.y)
	var region:=Rect2(0.,0.,192.,height*192./84.)
	var surface:=detail(0,biome)
	var extent:=Vector2(width,height)
	canvas.draw_texture_rect_region(surface,Rect2(opening.position.round(),extent),region)
	canvas.draw_set_transform(Vector2(opening.end.x,opening.position.y).round(),0.,Vector2(-1.,1.))
	canvas.draw_texture_rect_region(surface,Rect2(Vector2.ZERO,extent),region)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_pennant(canvas: Node2D,base: Vector2,clock: float) -> void:
	var texture:=detail(2,posmod(int(clock*5.),3))
	canvas.draw_texture_rect(texture,Rect2((base-Vector2(10,40)).round(),Vector2(40,40)),false)

static func draw_ember(canvas: Node2D,point: Vector2,direction: Vector2,clock: float) -> void:
	var texture:=detail(1,posmod(int(clock*12.),4))
	canvas.draw_set_transform(point.round(),direction.angle(),Vector2.ONE)
	# The cream contact head lies at the projectile centre. The red wake trails behind.
	canvas.draw_texture_rect(texture,Rect2(-38.,-22.,48.,44.),false)
	canvas.draw_set_transform(Vector2.ZERO)

static func draw_flock_badge(canvas: Node2D,center: Vector2) -> void:
	canvas.draw_texture_rect(detail(2,3),Rect2(center.round()-Vector2.ONE*14.,Vector2.ONE*28.),false)

static func draw_shadow(canvas: Node2D,feet: Vector2,width: float) -> void:
	var left:=roundf(feet.x-width*.5)
	var top:=roundf(feet.y-2.)
	var shade:=Color(.09,.06,.11,.32)
	canvas.draw_rect(Rect2(left+10.,top,width-20.,1.),shade)
	canvas.draw_rect(Rect2(left+3.,top+1.,width-6.,1.),shade)
	canvas.draw_rect(Rect2(left,top+2.,width,2.),shade)
	canvas.draw_rect(Rect2(left+6.,top+4.,width-12.,1.),shade)
	canvas.draw_rect(Rect2(left+15.,top+5.,width-30.,1.),shade)
