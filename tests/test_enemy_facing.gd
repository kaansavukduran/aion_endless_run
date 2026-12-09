extends SceneTree
var checks:=0
var failures:=0
func check(ok: bool,message: String):
 checks+=1
 if not ok:failures+=1;printerr('FAIL: '+message)
func _initialize():call_deferred('run')

func boot_pixels_near(image: Image,point: Vector2) -> bool:
 var sole:=Vector2i(point.round())
 var sample:=Rect2i(sole-Vector2i(4,3),Vector2i(9,7)).intersection(Rect2i(Vector2i.ZERO,image.get_size()))
 for y in range(sample.position.y,sample.end.y):
  for x in range(sample.position.x,sample.end.x):
   if image.get_pixel(x,y).a>=.5:return true
 return false

func check_keeper_boot_contact(view: AionCampaignView,catalogue: CampaignCatalog,variant: int) -> void:
 var path: String='res://docs/art-source/keeper-gaits/%02d.contacts.json' % variant
 var source: Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
 check(source is Dictionary,'Keeper %d has its authored anatomical contact trace' % variant)
 if not source is Dictionary:return
 var pivot: Array=CampaignCatalog.KEEPER_GAITS.data.origin
 var atlas_origin:=Vector2(pivot[0],pivot[1])
 var growth:=view.npc_growth(variant)
 var mirror:=AionCampaignView.npc_draw_direction(1)
 for phase in ['free','departed']:
  var gait: String='walk'
  var cycle:=CampaignRescue.WALK_CYCLE_DISTANCE
  var contacts: Array=source.get(gait,[])
  var length:=CampaignCatalog.GAIT_LENGTH
  check(contacts.size()==length,'Keeper %d %s has a trace for every drawn cel' % [variant,gait])
  if contacts.size()!=length:continue
  var preceding: Dictionary={}
  var consecutive: Dictionary={'near':0,'far':0}
  for i in length:
   var distance:=cycle*float(i)/float(length)
   var frame:=CampaignRescue.walk_frame({'phase':phase,'stride_distance':distance+.001},true)
   var pose:=catalogue.pose('rescue-npcs',variant,frame)
   var alpha:=RunnerSourcePixels.logical_image(pose.texture)
   var scale:=Vector2(pose.size)/Vector2(alpha.get_size())
   check(maxf(scale.x,scale.y)*growth<=1./1.8,'Keeper %d %s cel %d keeps at least 1.8 texels per rendered world pixel' % [variant,gait,i])
   var contact: Dictionary=contacts[i]
   var support: String=contact.foot
   var samples: Dictionary={}
   if support in consecutive:
    var sole_y:=maxf(float(contact[support+'_heel'][1]),float(contact[support+'_toe'][1]))
    for landmark in ['heel','toe']:
     var key: String=support+'_'+landmark
     var endpoint: Array=contact[key]
     if float(endpoint[1])<atlas_origin.y-4. or float(endpoint[1])>atlas_origin.y+1.:continue
     # A roll lifts one end of the same boot while the other still bears weight.
     if sole_y-float(endpoint[1])>1.:continue
     var local:=Vector2(endpoint[0],endpoint[1])-atlas_origin+Vector2(pose.body_anchor)
     if not boot_pixels_near(alpha,local):continue
     # Match draw_pose's rounded crop offset and the mirrored world transform.
     var world_x:=view.at(Vector2(distance,0.)).x+mirror*growth*(roundf(float(pose.offset.x))+local.x*scale.x)
     var span:=Vector2(world_x,world_x)
     if preceding.has(key):
      var previous: Vector3=preceding[key]
      var step_drift:=absf(world_x-previous.z)
      span=Vector2(minf(world_x,previous.x),maxf(world_x,previous.y))
      consecutive[support]+=1
      check(step_drift<=2.5,'Keeper %d %s %s has no contact jump at cel %d (%.2f px drift)' % [variant,gait,key,i,step_drift])
      check(span.y-span.x<=3.,'Keeper %d %s %s stays planted through cel %d (%.2f px drift)' % [variant,gait,key,i,span.y-span.x])
     samples[key]=Vector3(span.x,span.y,world_x)
   # A lifted foot or rolling contact can end a trace. The same toe or heel stays put while grounded.
   preceding=samples
  check(consecutive.near>=2 and consecutive.far>=2,'Keeper %d %s measures visible contacts on both boots' % [variant,gait])

func check_keeper_cadence(people: AionCampaignWorld,npc: Dictionary) -> void:
 for phase in ['free','departed']:
  var first:=CampaignCatalog.WALK_START
  var duration:=1.2
  var ramp:=CampaignRescue.WALK_START_TIME*.5 if phase=="departed" else 0.
  var expected_distance:=CampaignRescue.WALK_SPEED*(duration-ramp)
  var cycle:=CampaignRescue.WALK_CYCLE_DISTANCE
  for rate in [30,60,120]:
   npc.merge({'x':600.,'y':0.,'home_x':600.,'free_age':1.,'thank_age':1.7,'phase':phase,
    'stride_origin':0.,'stride_distance':0.,'gait_stopped':false,'facing':-1,'roam_clock':0.},true)
   var seen: Dictionary={}
   for tick in roundi(rate*duration):
    CampaignRescue.step(people,1./rate)
    var frame:=CampaignRescue.walk_frame(npc,true)
    seen[frame]=true
    var distance:=absf(600.-float(npc.x))
    # Speed and the returned pose are measured independently from simulation state.
    var phase_in_frames:=fposmod(distance,cycle)*12./cycle
    if absf(phase_in_frames-roundf(phase_in_frames))>.0001:
     check(frame==first+floori(phase_in_frames),'Travel selects the correct '+phase+' cel at '+str(rate)+' Hz')
   check(seen.size()==12 and absf(600.-float(npc.x)-expected_distance)<.001,'Measured travel covers all twelve '+phase+' cels')
   check(CampaignRescue.walk_frame(npc,false)==9,'Reduced motion holds the grounded balanced pose for '+phase)

func run():
 var w=AionCampaignWorld.new();w.begin('aion');w.player=Vector2(900,0)
 var kinds=['crow','gnome','moth','slime','beetle','wisp','warden','drone','seed']
 kinds.append_array(CampaignContent.NEW_ENEMIES.keys());kinds.append_array(CampaignContent.HEAVIES)
 for kind in kinds:
  for side in [-1,1]:
   w.enemies.clear();w.spawn_enemy(kind,900.+side*320.,-115. if CampaignContent.flying(kind) else 0.,1)
   var e: Dictionary=w.enemies[0];e.age=2.;var x: float=e.x
   w.step_enemies(1./60.)
   var target: int=-side
   check(int(e.facing)==target,kind+' really targets player on either side')
   if kind not in ['seed','mirror','vine','conductor','siphon']:
    check((float(e.x)-x)*target>0.,kind+' approaches in its facing direction')
   var authored: int=1 if kind in ['drone','seed'] else -1
   var mirror: int=AionCampaignView.enemy_draw_direction(kind,int(e.facing))
   check(authored*mirror==target,kind+' source nose points at player, not away')
   e.defeated=true;w.player.x=900.-side*500.;w.step_enemies(1./60.)
   check(int(e.facing)==target,kind+' defeat retains last facing rather than flipping toward a new target')
   w.player.x=900.
 # Actual registered crow/gnome clips are left-facing, including attack frames.
 var bank=RunnerFrameBank.new()
 for row in [0,1,3,4]:
  for frame in bank.count('enemies',row):
   var pose=bank.pose('enemies',row,frame)
   check(pose.source_key=='polish-enemies' and int(pose.source_row)==row,'Uses visually inspected original left-facing clip')
 w.enemies.clear()
 for index in [31,32,33]:w.spawn_enemy('crow',1000.+float(index)*10.,-120.,index)
 var flight_frames := {}
 for crow in w.enemies:
  crow.age=.23
  var frame:=AionCampaignView.enemy_frame(crow,false)
  flight_frames[frame]=true
  check(AionCampaignView.enemy_frame(crow,true)==2,'Crow attack remains tied to the existing action clock')
  for cel in [0,1,2]:
   crow.windup=CampaignEnemies.CROW_WARNING_SECONDS*[1.,.5,.1][cel]
   check(AionCampaignView.enemy_frame(crow,false)==cel and AionCampaignView.enemy_frame(crow,true)==cel,'Crow telegraph uses its shared warning clock without decorative flight offset')
 check(flight_frames.size()==3,'Crows with identical ages render distinct flight cels')
 var bounds:=Rect2(0,0,100,100)
 for pair in [[Vector2(-150,50),Vector2(-20,50)],[Vector2(20,-60),Vector2(80,-5)],[Vector2(120,50),Vector2(180,50)]]:
  check(AionCampaignView.visible_dive_interval(pair[0],pair[1],bounds)==Vector2.ZERO,"No feathers for a flight entirely outside the camera")
 for pair in [[Vector2(-50,50),Vector2(150,50)],[Vector2(50,150),Vector2(50,-50)],[Vector2(150,-50),Vector2(-50,150)]]:
  check(AionCampaignView.visible_dive_interval(pair[0],pair[1],bounds).is_equal_approx(Vector2(.25,.75)),"Only the on-screen portion of an incoming or crossing dive is marked")
 # The approved rescue NPC walking frames are authored LEFT-facing. Check
 # their actual model movement, not the previous mistaken facing==raw-flip
 # assumption. These are isolated physics fixtures, not browser setters.
 var people:=AionCampaignWorld.new();people.begin('aion');people.state='playing'
 var npc: Dictionary=people.npcs[0]
 people.npcs=[npc];people.enemies.clear();people.objects.clear();people.hazards.clear();people.zones.clear();people.encounters.clear();people.gates.clear();people.crates.clear();people.pickups.clear();people.platforms.clear();people.pits.clear();people.boss.active=false
 people.player=Vector2(200,0);people.move_axis=Vector2.ZERO
 people.rescue(npc)
 var catalogue:=CampaignCatalog.new()
 var view:=AionCampaignView.new()
 for variant in 8:
  check_keeper_boot_contact(view,catalogue,variant)
  npc.variant=variant
  for semantic in [-1,1]:
   npc.x=600.;npc.home_x=600.;npc.y=0.;npc.phase='free';npc.free_age=.2;npc.facing=semantic;npc.roam_clock=0.;people.pits.clear()
   var old_x: float=npc.x
   people.step(.05)
   var delta: float=float(npc.x)-old_x
   check(delta*semantic>0.,'Freed NPC actually roams in its semantic direction: '+str(variant)+'/'+str(semantic))
   check(-AionCampaignView.npc_draw_direction(int(npc.facing))==int(signf(delta)),'Left-authored NPC nose follows its real stride: '+str(variant)+'/'+str(semantic))
   var frame: int=CampaignRescue.walk_frame(npc,true)
   var pose: Dictionary=catalogue.pose('rescue-npcs',variant,frame)
   check(frame>=6 and frame<=17 and pose.source_key=='rescue-npcs' and int(pose.source_row)==variant and int(pose.source_frame)==frame and pose.texture!=null,'Roaming uses its real registered walk frame, preserving NPC identity')
   check(not people.awarded.has(str(npc.id)+':gift'),'Roaming away from the hero cannot grant a remote gift')
   npc.x=600.;npc.facing=semantic;npc.roam_clock=0.
   people.pits.clear();people.pits.append(Vector2(600.1,680.) if semantic==1 else Vector2(520.,599.9))
   var previous_distance:=float(npc.stride_distance)
   old_x=float(npc.x);people.step(.05)
   check(is_equal_approx(float(npc.x),old_x),'Blocked NPC does not walk across unsupported floor or fake movement')
   check(int(npc.facing)==-semantic,'NPC turns away from its actual unsupported edge')
   check(CampaignRescue.walk_frame(npc,true)==6 and float(npc.stride_distance)==previous_distance,'Keeper reverses on grounded contact without inventing travel')
   old_x=float(npc.x);people.step(.05);delta=float(npc.x)-old_x
   check(delta*(-semantic)>0.,'After turning the next actual stride moves away from the edge')
   check(-AionCampaignView.npc_draw_direction(int(npc.facing))==int(signf(delta)),'The changed walk direction keeps the source face aligned')
 view.free()
 people.pits.clear()
 check_keeper_cadence(people,npc)
 npc.merge({'x':600.,'y':0.,'home_x':600.,'phase':'free','facing':1,'free_age':1.,'roam_clock':0.},true)
 people.pits.assign([Vector2(520.,599.9),Vector2(600.1,680.)])
 var travelled:=float(npc.stride_distance)
 for tick in 4:CampaignRescue.step(people,1./60.)
 check(npc.x==600. and npc.facing==1 and npc.stride_distance==travelled and CampaignRescue.walk_frame(npc,true)==9,'An isolated keeper remains balanced without turning back and forth')
 people.pits.clear()
 npc.x=2870.;npc.y=people.floor_at(2870.);npc.home_x=npc.x;npc.facing=1
 var from:=Vector2(npc.x,npc.y)
 CampaignRescue.step(people,.05)
 var to:=Vector2(npc.x,npc.y)
 check(to.y>from.y and is_equal_approx(to.y,people.floor_at(to.x)) and absf(float(npc.stride_distance)-travelled-from.distance_to(to))<.001,'On grades the foot stays on the floor and cadence follows surface distance')
 # Enter thanks through actual body contact, then leave before the bag item
 # appears. Departing must walk LEFT while looking LEFT, and keep its drop.
 people.pits.clear();npc.x=600.;npc.y=people.floor_at(600.);npc.home_x=600.;npc.phase='free';npc.free_age=1.;npc.facing=-1;npc.roam_clock=0.;npc.variant=0
 people.player=Vector2(600,0);people.step(.05)
 check(str(npc.phase)=='thanks','Real freed-NPC contact enters thanks before departure')
 check(-AionCampaignView.npc_draw_direction(int(npc.facing))==int(npc.facing),'Thanks faces the contacted hero using the same authored source convention')
 var gift_landing:=CampaignRescue.gift_landing(people,npc)
 var bag:=Vector2(float(npc.x)-25.,float(npc.y)-48.)
 check(CampaignRescue.gift_arc(bag,gift_landing,0.)==bag and CampaignRescue.gift_arc(bag,gift_landing,1.)==gift_landing,"The drawn gift travels continuously from the bag to the exact collection point")
 people.player.x=200.
 for i in 42:people.step(.05)
 check(str(npc.phase)=='departed' and people.pickups.any(func(item):return str(item.id)==str(npc.id)+':supply'),'Bag item stays in the world when the thanked NPC starts leaving')
 var gift: Dictionary=people.gift_drops[npc.id]
 check(Vector2(float(gift.x),float(gift.y))==gift_landing,"The pickup spawns at the shown destination and does not jump on handover")
 for i in 3:
  var old_x: float=npc.x;people.step(.05)
  check(float(npc.x)<old_x and int(npc.facing)==-1,'Departing NPC really walks left, not backwards')
  check(-AionCampaignView.npc_draw_direction(int(npc.facing))==-1,'Departing NPC original left face stays aligned to its actual movement')
  var frame: int=CampaignRescue.walk_frame(npc,true)
  var pose: Dictionary=catalogue.pose('rescue-npcs',int(npc.variant),frame)
  check(frame>=6 and frame<=17 and pose.source_key=='rescue-npcs' and int(pose.source_frame)==frame,'Departure selects one of the twelve registered walk cels')
 check(not people.awarded.has(str(npc.id)+':gift'),'Departure cannot silently collect the unclaimed bag item')
 people.pits.append(Vector2(float(npc.x)-30.,float(npc.x)-.1))
 travelled=npc.stride_distance
 for tick in 6:CampaignRescue.step(people,1./60.)
 check(npc.stride_distance==travelled and CampaignRescue.walk_frame(npc,true)==9,'A departing keeper parks in a grounded pose at an unsupported lip')
 people.load_section('fork_one');people.npcs=[npc];people.player=Vector2.ZERO
 npc.merge({'x':CampaignRoutes.DROP_X-.5,'y':0.,'home_x':CampaignRoutes.DROP_X-.5,'phase':'free',
  'facing':1,'free_age':1.,'roam_clock':0.,'secret':''},true)
 CampaignRescue.step(people,.05)
 check(npc.y==0. and npc.x<CampaignRoutes.DROP_X and npc.facing==-1,'The pier keeper reverses at the real channel drop instead of snapping onto the lower route')
 var deck:=Rect2(450.,-120.,90.,18.)
 people.platforms.assign([deck]);npc.secret='upper-keeper';npc.x=480.;npc.y=deck.position.y
 npc.home_x=npc.x;npc.roam_clock=0.;npc.facing=1
 CampaignRescue.step(people,.05)
 check(npc.x>480. and npc.y==deck.position.y,'An elevated rescue keeper walks along its actual support deck')
 people.disabled_platforms[deck.position.x]=true
 var last_x:=float(npc.x);CampaignRescue.step(people,.05)
 check(npc.x==last_x and CampaignRescue.walk_frame(npc,true)==9,'A disabled deck cannot advance a suspended keeper gait')
 print('RESULT: ',checks,' enemy facing checks, ',failures,' failures');quit(1 if failures else 0)
