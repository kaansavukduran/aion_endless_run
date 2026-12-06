extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String) -> void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL: "+message)
func largest_body(image: Image) -> Rect2i:
 var width:=image.get_width();var height:=image.get_height()
 var visited:=PackedByteArray();visited.resize(width*height)
 var largest:=0;var bounds:=Rect2i()
 for y in height:
  for x in width:
   var index:=y*width+x
   if visited[index] or image.get_pixel(x,y).a<.75:continue
   var queue:=PackedInt32Array([index]);visited[index]=1;var cursor:=0;var low:=Vector2i(x,y);var high:=low
   while cursor<queue.size():
    var at:=queue[cursor];cursor+=1;var xx:=at%width;var yy:=int(at/width)
    low=Vector2i(mini(low.x,xx),mini(low.y,yy));high=Vector2i(maxi(high.x,xx),maxi(high.y,yy))
    for offset in [Vector2i(-1,0),Vector2i(1,0),Vector2i(0,-1),Vector2i(0,1),Vector2i(-1,-1),Vector2i(1,-1),Vector2i(-1,1),Vector2i(1,1)]:
     var nx: int=xx+offset.x;var ny: int=yy+offset.y
     if nx<0 or nx>=width or ny<0 or ny>=height:continue
     var next: int=ny*width+nx
     if not visited[next] and image.get_pixel(nx,ny).a>=.75:visited[next]=1;queue.append(next)
   if queue.size()>largest:largest=queue.size();bounds=Rect2i(low,high-low+Vector2i.ONE)
 return bounds
func _initialize() -> void:call_deferred("run")
func run() -> void:
 var catalog:=CampaignCatalog.new();var bank:=RunnerFrameBank.new();var hashes: Dictionary={};var count:=0
 for key in CampaignCatalog.DATA.data.atlases:
  var atlas: Dictionary=CampaignCatalog.DATA.data.atlases[key]
  var hash:=FileAccess.get_sha256("res://"+str(atlas.path))
  check(hash==str(atlas.sha256),"Unchanged original source bytes agree with provenance: "+key)
  for row in atlas.rows:
   for frame in atlas.frames[row].size():
    var pose:=catalog.pose(key,row,frame);var image: Image=RunnerSourcePixels.logical_image(pose.texture);var valid:=true
    for x in image.get_width():valid=valid and image.get_pixel(x,0).a==0. and image.get_pixel(x,image.get_height()-1).a==0.
    for y in image.get_height():valid=valid and image.get_pixel(0,y).a==0. and image.get_pixel(image.get_width()-1,y).a==0.
    check(valid,"Runtime texture isolates every source drawing with transparent sampling gutters: %s/%d/%d" % [key,row,frame])
    var digest:=HashingContext.new();digest.start(HashingContext.HASH_SHA256);digest.update(image.get_data());hashes[digest.finish().hex_encode()]=true;count+=1
    if key=="rescue-heroes":
     var body:=largest_body(image);var actual_bottom: float=pose.offset.y+body.end.y*float(atlas.scales[row])
     check(absf(actual_bottom)<=.001,"Knife connected feet, not loose pixels, meet ground: %d/%d" % [row,frame])
     var hero: String=["aion","owl","sheep","wolf","rabbit","eren"][row]
     var neutral:=bank.pose("gun-run",bank.hero_row(hero),0);var neutral_body:=largest_body(RunnerSourcePixels.logical_image(neutral.texture));var approved: float=neutral_body.size.y*float(neutral.scale)
     check(body.size.y*float(atlas.scales[row])>approved*.80 and body.size.y*float(atlas.scales[row])<approved*1.17,"Knife body retains approved hero proportions: "+hero+" "+str(frame)+" actual="+str(body.size.y*float(atlas.scales[row]))+" approved="+str(approved))
 check(count==659 and hashes.size()==659,"659 independently sampled, nonidentical usable drawings; one bad connected source cell excluded")
 var gates:=CampaignLockArt.SHEET.get_image()
 for row in 3:
  var cels: Dictionary={}
  for frame in 6:
   var cel:=gates.get_region(Rect2i(frame*64,row*96,64,96))
   cels[hash(cel.get_data())]=true
   check(cel.get_pixel(12,95).a==1. and cel.get_pixel(51,95).a==1.,"Gate supports remain planted throughout retraction")
  check(cels.size()==6 and gates.get_pixel(32,row*96+72).a==1. and gates.get_pixel(5*64+32,row*96+72).a==0.,"Original gate cels show a closed leaf and a truly transparent open passage")
 check(CampaignLockArt.opening_frame(0.,false)==5 and CampaignLockArt.opening_frame(.24,true)==4,"Both gate families honor reduced motion and the real opening clock")
 var field_gates:=CampaignLockArt.GATES.get_image()
 for material in 3:
  var forms: Dictionary={}
  var fixed_feet: Image
  for frame in 6:
   var gate_cel:=field_gates.get_region(Rect2i(frame*256,material*384,256,384))
   forms[hash(gate_cel.get_data())]=true
   var feet:=gate_cel.get_region(Rect2i(0,380,256,4))
   if frame==0:fixed_feet=feet
   var planted:=gate_cel.get_used_rect().end.y==384
   for y in feet.get_height():
    for x in feet.get_width():
     var paint:=feet.get_pixel(x,y)
     var original:=fixed_feet.get_pixel(x,y)
     planted=planted and paint.a==original.a and (paint.a==0. or paint==original)
   check(planted,"The foreground gate shell sits on the ground throughout retraction")
  check(forms.size()==6 and field_gates.get_pixel(128,material*384+246).a==1. and field_gates.get_pixel(1408,material*384+246).a==0.,"The runtime gate sheet contains six real opening states with a clear exit")
 var field_equipment:=M1FieldPropArt.ATLAS.get_image()
 var shapes: Dictionary={}
 for column in 4:
  var beacon_cel:=field_equipment.get_region(Rect2i(column*384,288,384,288))
  shapes[hash(beacon_cel.get_data())]=true
  check(beacon_cel.get_used_rect().end.y==264,"The cabinet beacon lights inside a housing with a fixed base")
 check(shapes.size()==4,"The runtime cabinet has four distinct signal states")
 var hazards:=CampaignLockArt.HAZARDS.get_image()
 var hazard_size:=Vector2i(CampaignLockArt.HAZARD_CELL)*2
 for row in CampaignLockArt.TRAPS.size():
  var distinct: Dictionary={}
  for frame in 5:
   var area:=Rect2i(Vector2i(frame,row)*hazard_size,hazard_size)
   var hazard:=hazards.get_region(area)
   var body:=hazard.get_used_rect()
   check(body.end.y==hazard_size.y and body.position.x>0 and body.end.x<hazard_size.x,"The trap's material contacts the floor and stays within the registered sampling gutter")
   distinct[hash(hazard.get_data())]=true
  check(distinct.size()==5,"Each trap renders its own idle, warning, onset, active and release frames")
 check(CampaignLockArt.hazard_frame(2.9,true)==1 and CampaignLockArt.hazard_frame(3.51,true)==2 and CampaignLockArt.hazard_frame(3.51,false)==3 and CampaignLockArt.hazard_frame(4.05,true)==4 and CampaignLockArt.hazard_frame(4.15,true)==0,"The artwork follows the real hazard pulse in both motion modes")
 var quay:=AionCampaignWorld.new()
 quay.prewarm_art=false;quay.begin("armadillo");quay.load_section("quay")
 var quay_ammo:=CampaignRoutes.QUAY_DISPATCH_AMMO
 var ammo_at:=Vector2(quay_ammo.x,quay_ammo.y)
 check(is_equal_approx(M1FieldPropArt.ammo_foot(quay,ammo_at).y,CampaignRoutes.QUAY_DISPATCH_ROOF.position.y),"The new ammo case contacts the live rooftop supporting the item")
 var flames:=RunnerSourcePixels.image(MissionHeroArt.SPRINT_FIRE.resource_path)
 for row in 2:
  var frames: Dictionary={}
  for frame in 8:
   var cel:=flames.get_region(Rect2i(Vector2i(frame,row)*MissionHeroArt.SPRINT_CELL,MissionHeroArt.SPRINT_CELL))
   frames[hash(cel.get_data())]=true
   check(cel.get_used_rect().size.x>=96 and cel.get_size()==Vector2i(MissionHeroArt.SPRINT_RECT.size) and cel.get_pixel(127,0).a==0.,"The flame ribbon stays inside its transparent registered cel")
  check(frames.size()==8,"Each side of the sprint has a complete eight-pose motion cycle")
 print("RESULT: %d campaign expansion art checks, %d failures" % [checks,failures]);quit(1 if failures else 0)
