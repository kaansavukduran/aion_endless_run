extends SceneTree
class BeamCanvas:
 var extent := Rect2()
 var crop := Rect2()
 func draw_set_transform(_point: Vector2, _angle: float=0., _scale: Vector2=Vector2.ONE) -> void:pass
 func draw_texture_rect_region(_cel: Texture2D, rectangle: Rect2, region: Rect2) -> void:
  extent=rectangle;crop=region

var checks:=0
var failures:=0
func check(ok: bool,message: String):
 checks+=1
 if not ok:failures+=1;printerr('FAIL: '+message)
func _initialize():call_deferred('run')
func run():
 var bank:=CampaignEffectsArt.new();var shots:=CampaignProjectileArt.new()
 for row in CampaignEffectsArt.LEGACY.size():
  var kind: String=CampaignEffectsArt.LEGACY[row];var scale: float=bank.DATA.data.banks['legacy-deaths'].scales[row];var hashes:={}
  for frame in 6:
   var pose:=bank.death(kind,frame);var image: Image=RunnerSourcePixels.logical_image(pose.texture);hashes[hash(image.get_data())]=true
   check(image.get_used_rect().size.x>3 and image.get_used_rect().size.y>3,'Each actual death cel retains visible body/debris '+kind)
   check(is_equal_approx(pose.size.x/image.get_width(),scale),'Fixed source scale through collapse '+kind)
   check(pose.source_row==row and pose.source_frame==frame,'Each enemy uses its own real registered death row')
  check(hashes.size()==6,'Six distinct death drawings, not duplicate/faded poses '+kind)
 var originals:=AionCampaignArt.new()
 for pair in [['drone',0],['seed',2],['warden',6]]:
  var original: Dictionary=originals.pose(int(pair[1]),0);var pixels: Image=RunnerSourcePixels.logical_image(original.texture);var used: Rect2i=pixels.get_used_rect();var factor: float=original.size.y/pixels.get_height()
  var reference: Dictionary=bank.DATA.data.references[str(pair[0])]
  check(absf(float(reference.height)-used.size.y*factor)<.001,'Death registration uses actual rendered robot height, not source pixels '+str(pair[0]))
  check(absf(float(reference.foot)-(float(original.offset.y)+used.end.y*factor))<.001,'Robot reference uses world offset and scaled source feet '+str(pair[0]))
 for frame in 4:
  var f:=bank.flag(frame);check(f.texture.get_image().get_pixel(0,0).a==0.,'Flag has transparent gutter')
  check(f.texture.get_image().get_used_rect().size.y>60,'Flag contains full pole, cloth and base')
  check(absf(f.offset.y+f.size.y-2.*bank.DATA.data.banks['checkpoint-flags'].scales[0])<.01,'Flag base stays on actual ground')
 for kind in CampaignWeapons.SPECS:
  if kind=='trap':continue
  var p:=shots.pose(kind,str(CampaignWeapons.SPECS[kind].colour),0);var pixels: Image=RunnerSourcePixels.logical_image(p.texture);var colours:={}
  for y in pixels.get_height():
   for x in pixels.get_width():
    var c:=pixels.get_pixel(x,y)
    if c.a>.9:colours[c.to_html()]=true
  check(colours.size()>=4,'Projectile has readable outline/core/material colours '+kind)
  check(shots.pose(kind,str(CampaignWeapons.SPECS[kind].colour),0).texture==p.texture,'Projectile art is cached, no per-frame pixel reconstruction')
 var silhouettes:={}
 for kind in CampaignProjectileArt.SHOTS:
  var pose:=shots.pose(kind,'f1aa83')
  var rendered: Image=RunnerSourcePixels.logical_image(pose.texture)
  var box:=rendered.get_used_rect()
  check(rendered.get_format()==Image.FORMAT_RGBA8,'Active projectile texture is 32-bit RGBA '+kind)
  var mask:=PackedByteArray()
  for row in rendered.get_height():
   for column in rendered.get_width():
    mask.append(1 if rendered.get_pixel(column,row).a>.5 else 0)
  var signature:=[rendered.get_size(),mask]
  check(not silhouettes.has(signature),'Distinct silhouette at flight scale '+kind)
  silhouettes[signature]=true
  if kind in CampaignProjectileArt.RADIAL_SHOTS:
   check(absf(float(pose.offset.x)+float(box.get_center().x))<=1. and absf(float(pose.offset.y)+float(box.get_center().y))<=1.,'Radial body remains centred on the physics point '+kind)
  else:
   var nose: float=pose.offset.x+box.end.x
   check(nose>=0. and nose<=2.,'The visible nose stays at the collision point '+kind)
 var blast_hashes:={}
 for phase in CampaignProjectileArt.BLAST_FRAMES:
  var cel:=CampaignProjectileArt.rocket_blast_pose(phase)
  var pixels:=RunnerSourcePixels.logical_image(cel)
  blast_hashes[hash(pixels.get_data())]=true
  check(pixels.get_format()==Image.FORMAT_RGBA8 and pixels.get_size()==Vector2i(128,128) and pixels.get_used_rect().size.x>=25,'Native-scale ignition, broken flame front and smoke cel '+str(phase))
  check(cel==CampaignProjectileArt.rocket_blast_pose(phase),'Blast cel is allocated only once '+str(phase))
 check(blast_hashes.size()==8,'The impact uses eight distinct pixel drawings')
 var bursts:={}
 for kind in CampaignProjectileArt.MUZZLE_KINDS:
  var muzzle:=CampaignProjectileArt.muzzle_cel(kind,1)
  var image: Image=RunnerSourcePixels.logical_image(muzzle)
  var alpha:=image.duplicate()
  alpha.convert(Image.FORMAT_LA8)
  var signature:=PackedByteArray()
  for y in alpha.get_height():
   for x in alpha.get_width():signature.append(1 if alpha.get_pixel(x,y).a>.5 else 0)
  check(not bursts.has(signature),'Muzzle silhouette at full expansion differs for '+kind)
  bursts[signature]=true
  check(image.get_pixel(2,16).a>.8,'Registered muzzle touches its firing socket '+kind)
  for frame in [0,2]:
   var other:=RunnerSourcePixels.logical_image(CampaignProjectileArt.muzzle_cel(kind,frame))
   check(hash(other.get_data())!=hash(image.get_data()),'Ignition, expansion and dissipation are authored poses '+kind)
 for index in MissionHeroArt.TONGUE_LENGTHS.size():
  var length:=int(MissionHeroArt.TONGUE_LENGTHS[index])
  for row in 2:
   var source:=Rect2i(int(MissionHeroArt.TONGUE_COLUMNS[index]),224+32*row,length,32)
   var pixels:=RunnerSourcePixels.logical_image(CampaignProjectileArt.action_cel(source))
   check(pixels.get_pixel(0,14).a>.8 and pixels.get_pixel(length-1,14).a>.8,'Tongue artwork joins mouth and contact at both ends '+str(length))
   check(pixels.get_used_rect().size.x==length,'Every tongue reach has native shaft and tip artwork')
 for frame in 2:
  var cel:=CampaignProjectileArt.honey_pose(frame)
  var pixels:=RunnerSourcePixels.logical_image(cel)
  check(pixels.get_format()==Image.FORMAT_RGBA8 and pixels.get_used_rect().size.y>=7,'Grounded honey effect uses its own 32-bit puddle and drop cels')
  check(cel==CampaignProjectileArt.honey_pose(frame),'Syrup effect keeps its cached cel')
 var debris_hashes:={}
 for material in CampaignEffectsArt.DEBRIS_PIXELS:
  for variant in [0,1]:
   var cel:=CampaignEffectsArt.debris_pose(material,variant)
   var pixels:=RunnerSourcePixels.logical_image(cel)
   debris_hashes[hash(pixels.get_data())]=true
   check(pixels.get_format()==Image.FORMAT_RGBA8 and pixels.get_used_rect().size.x>=5,'Distinct 32-bit material debris '+material)
   check(cel==CampaignEffectsArt.debris_pose(material,variant),'Material debris stays in its bounded texture cache '+material)
 check(debris_hashes.size()==6,'Two independently drawn fragments per material')
 var bank_items:=ForgeItemBank.new()
 var pickup_hashes:={}
 for kind in bank_items.SUPPLY_CELLS:
  var pose:=bank_items.pose(kind)
  var cel: Texture2D=pose.texture
  var pixels:=RunnerSourcePixels.logical_image(cel)
  var storage:=cel.get_image().get_size()
  check(mini(storage.x,storage.y)>=128,'Utility supplies retain the physical 128 px minimum '+kind)
  var box:=pixels.get_used_rect()
  pickup_hashes[hash(pixels.get_data())]=true
  check(pixels.get_format()==Image.FORMAT_RGBA8 and box.position.x>=2 and box.position.y>=2 and box.end.x<=pixels.get_width()-2 and box.end.y<=pixels.get_height()-2,'Supply has a distinct 32-bit cel and safe atlas border '+kind)
  check(Vector2(pose.offset)+Vector2(pose.size)*.5==Vector2.ZERO,'Restored collectible anchor stays at the pickup point '+kind)
 check(pickup_hashes.size()==3,'Three distinguishable utility supply silhouettes')
 var field_shapes:={}
 for echo in [false,true]:
  for frame in 2:
   var crest:=CampaignProjectileArt.wave_cel(frame,echo)
   var pixels:=RunnerSourcePixels.logical_image(crest)
   check(pixels.get_format()==Image.FORMAT_RGBA8 and pixels.get_used_rect().size.x>=30,'Ground projectile uses a visible four-channel crest')
   check(crest==CampaignProjectileArt.wave_cel(frame+2,echo),'Wave loops through the same two bounded texture entries')
   field_shapes[hash(pixels.get_data())]=true
 check(field_shapes.size()==4,'Warm and echo waves have two individually authored movement cels')
 var beam:=CampaignProjectileArt.beam_cel()
 var display:=BeamCanvas.new()
 CampaignProjectileArt.draw_beam(display,{"age":0.,"v":Vector2(1900.,0.)},Vector2.ZERO)
 check(display.extent.size==Vector2.ZERO,'Beam does not leave a trail before advancing from the muzzle')
 CampaignProjectileArt.draw_beam(display,{"age":.02,"v":Vector2(-1900.,0.)},Vector2(294.,-51.))
 check(absf(display.extent.end.x-1.)<.01 and display.extent.size.x<=38.,'A new beam is clipped to its travelled path and current collision point')
 check(display.crop.end.x==beam.get_width() and CampaignProjectileArt.beam_cel()==beam,'Beam crop preserves the same cached authored nose')
 var hot_exhaust:=CampaignProjectileArt.exhaust_cel(true)
 var cool_exhaust:=CampaignProjectileArt.exhaust_cel(false)
 check(hot_exhaust!=cool_exhaust and hot_exhaust.get_image().get_format()==Image.FORMAT_RGBA8 and cool_exhaust==CampaignProjectileArt.exhaust_cel(false),'Hot exhaust and cooling smoke have separate cached pixel cels')
 var impact_shapes:={}
 for material in ["","vehicle_wreck","frog_spit"]:
  for frame in CampaignEffectsArt.ENERGY_FRAME_COUNT:
   var impact:=CampaignEffectsArt.energy_cel(frame,material)
   var pixels:=RunnerSourcePixels.logical_image(impact)
   check(pixels.get_format()==Image.FORMAT_RGBA8 and pixels.get_used_rect().size.x>=45 and pixels.get_size()==CampaignEffectsArt.ENERGY_CELL,'The active impact has a full RGBA cel '+material)
   check(CampaignEffectsArt.energy_cel(frame,material)==impact,'An impact frame reuses its cached texture')
   impact_shapes[hash(pixels.get_data())]=true
 check(impact_shapes.size()==3*CampaignEffectsArt.ENERGY_FRAME_COUNT,'Nova ribbons, liquid droplets and thermal smoke each have six distinct drawings')
 check(CampaignProjectileArt.HOSTILE_INKS.has('turret_round') and CampaignProjectileArt.SHOTS.has('turret_round'),'Fixed cannons use a registered hostile brass projectile')
 print('RESULT: %d campaign effects art checks, %d failures'%[checks,failures]);quit(1 if failures else 0)
