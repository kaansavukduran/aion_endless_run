class_name CampaignProjectileArt
extends RefCounted

# Projectile silhouettes are authored on the pixel grid. The point used by
# projectile physics stays either at the nose or at the centre of radial shots.
const SHOTS := {
	"pistol": [
		"         000000",
		"    0000022333100",
		"000011122333333210",
		"0441112223333333210",
		"000011122222222210",
		"    0000011111100",
		"         000000",
	],
	"heavy": [
		"                0000000",
		"        00000000122222200",
		"  0000001111112223333333100",
		"0044444224444222233333333330",
		"0044444224444222233333333330",
		"  0000001111112222222222100",
		"        00000000111111100",
		"                0000000",
	],
	"scatter": [
		"          00000",
		"      000122300",
		"  00001223333320",
		"00111122333333310",
		"  00001222222100",
		"      000111000",
		"          00000",
	],
	"arc": [
		"            00",
		"     00     0200",
		"    022000  033300",
		"0000233330002333330",
		"  02223333333333320",
		"   00012222333300",
		"      000  02200",
		"            000",
	],
	"harpoon": [
		"    00             000",
		"   0210           0230",
		"  02221000000000002333000",
		"002233322222222222333333300",
		"001122221111111112222222210",
		"  01110000000000002221000",
		"   010            0100",
		"    00             00",
	],
	"seeker": [
		"      0000",
		"  00 022210      0000",
		" 044022222000000023300",
		"00440222322222223333330",
		"045552233333333333333310",
		"00440222222222222222220",
		" 044011111000000011100",
		"  00 011110      0000",
		"      0000",
	],
	"spore": [
		"      000",
		"    0023200",
		"  00123332200",
		" 0122333233220",
		"012333222233210",
		"013322999223210",
		"012222299222210",
		" 0112222222110",
		"  00112221100",
		"    0011100",
		"      000",
	],
	"nova": [
		"       000",
		"   0  02320  0",
		"   200234320020",
		"  0232233322320",
		" 023333333333320",
		"02333222222233320",
		"02332223332223320",
		"02332333333233320",
		" 023332332333320",
		"  0232222222320",
		"   200123210020",
		"   0  01210  0",
		"       000",
	],
	"vehicle": [
		"         000    000000",
		"    000 02220  02223300",
		"000022302333200333333320",
		"0455333333333333333333330",
		"000022302333200222222210",
		"    000 01110  01111100",
		"         000    000000",
	],
	"hostile": [
		"      00000",
		"  00 0123210 00",
		" 022012333210220",
		"02221333333312220",
		"02322339993322320",
		"01221333333312210",
		" 011012333210110",
		"  00 0112110 00",
		"      00000",
	],
	"lob_seed": [
		"        00",
		"     0002200",
		"    012332210",
		"  001223332100",
		" 01233393222110",
		"0123399332222210",
		"0123333322332210",
		"0122232233332110",
		" 01222223322210",
		"  011122222110",
		"    001111100",
		"       0000",
	],
	"scout_bolt": [
		"           00    00",
		"       0000230000230",
		"  00000222233322333300",
		"00223333333333333333330",
		"0011222222233322333320",
		"  00000111122211122200",
		"       0000120000120",
		"           00    00",
	],
	"turret_round": [
		"         00000000",
		"       001222223300",
		"     0001422333333200",
		"  00044014223333222210",
		"04444440142222222222110",
		"  00044014111112221110",
		"     0001111222211100",
		"       001111111100",
		"         00000000",
	],
	"honeycomb": [
		"       00000",
		"     003333200",
		"   0033222233200",
		"  033223333223320",
		" 03223321123322320",
		"0323992133212992320",
		"0323992133212992320",
		"0322332112232332320",
		" 03223322332232320",
		" 01233239923332110",
		"  01122399232210",
		"    01122221100",
		"      000000",
	],
	"rocket": ['      001                       ','     011100        0000        ','    0131111000000001111000       ','   01331111222222222222221100    ','0001333111223333333333322221100  ','04413331112235555555332222221100 ','045133311122353333353322222221100','045133311122353333353322222221100','04413331112235555555332222221100 ','0001333111223333333333322221100  ','   01331111222222222222221100    ','    0131111000000001111000       ','     011100        0000        ','      001                       '],
	"disc": ['     000000     ','   0011111100   ','  012222222210  ',' 01222000022210 ','0122201331022210','0122013333102210','0122013333102210','0122201331022210',' 01222000022210 ','  012222222210  ','   0011111100   ','     000000     '],
}
const RADIAL_SHOTS := ["nova", "spore", "hostile", "lob_seed", "honeycomb"]
const HOSTILE_INKS := {"honeycomb":"eea748", "lob_seed":"acc064", "scout_bolt":"ebbc74", "turret_round":"e99c52"}
static var cache: Dictionary = {}

func pose(kind: String, ink: String, phase: int = 0) -> Dictionary:
	var key := "%s:%s:%d" % [kind, ink, posmod(phase, 2)]
	if cache.has(key):
		return cache[key]
	var rows: Array = SHOTS.get(kind, SHOTS.pistol)
	var colour := Color(ink)
	var palette := {
		"0":Color("292532"), "1":colour.darkened(.54), "2":colour,
		"3":colour.lightened(.7), "4":Color("f5c66f") if phase % 2 == 0 else colour.darkened(.25),
		"5":Color("67c1b3"), "9":colour.darkened(.27),
	}
	var image := texture(rows, palette)
	var size := Vector2(image.get_size())
	var offset := Vector2(-size.x + 2., -floorf(size.y * .5))
	if kind in RADIAL_SHOTS:
		offset.x = -floorf(size.x * .5)
	cache[key] = {"texture":image, "offset":offset, "size":size}
	return cache[key]

static func texture(rows: Array, palette: Dictionary) -> ImageTexture:
	var width := 0
	for row: String in rows:
		width = maxi(width, row.length())
	var image := Image.create_empty(width, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var code := row[x]
			if palette.has(code):
				image.set_pixel(x, y, palette[code])
	return RunnerSourcePixels.render_texture(image)

func draw_round(view, shot: Dictionary, point: Vector2) -> void:
	var direction := Vector2(shot.v).normalized()
	var flying := Vector2(shot.v).angle()
	var motion: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var kind: String = shot.kind
	var phase := posmod(int(float(shot.age) * 15.), 2) if motion else 0
	var ink := str(shot.get("colour", "e1f5e7"))
	if shot.owner == "enemy":
		if HOSTILE_INKS.has(kind):
			ink = HOSTILE_INKS[kind]
			if kind == "honeycomb":
				# A steep fall is its normal presentation. Small torque keeps the
				# hexagonal edges readable and the art centred at floor contact.
				flying = lerpf(0., flying, .2)
		else:
			# Reflections must read as an enemy projectile immediately.
			kind = "hostile"
			ink = "ec996f"
	elif motion:
		draw_flight(view, kind, shot.age, point, direction, ink)
	var art := pose(kind, ink, phase)
	view.draw_set_transform(point.round(), flying, Vector2.ONE)
	view.draw_texture(art.texture, art.offset)
	view.draw_set_transform(Vector2.ZERO)

const FIELD_WAVES := [
	[
		"                          000",
		"                       00023200",
		"                     00233322210",
		"                 0000223322222110",
		"             000022223322011221110",
		"        00000222223333210001121110",
		"    00002222233333322100000012211100",
		" 00022222333333221100000000222111100",
		"00033333333221111100000122222111000",
		" 000022222111111111122222221111000",
		"     00000001111111111111000000",
		"             00000000000000",
	],
	[
		"                        000000",
		"                      002333200",
		"                    002333322210",
		"               000022333222221110",
		"          000002223333220012211110",
		"      00002222233332212000001211110",
		"   00022222333332221000000002211110",
		" 00223333333322110000000000122211100",
		"0003333322221100000000001222221100",
		" 00022222211111111111222222111100",
		"    000001111111111111111100000",
		"          00000000000000000",
	],
]

const FIELD_BEAM := [
	"                                                    00           00000",
	"                                     00         000022000    00002233100",
	"               00            0000000022000000000222312200002222333322100",
	"      0000000002200000000000022223222312222222222333222222223333333322110",
	"    0022222222233222222222222333333333333333333333333333333333333332222210",
	" 0002222333333333333333333333333333333333333333333333333333333333333322210",
	"00222222222223333333333333333333333333333333333333333333333333333332222210",
	" 000000000000022222222222222222222222222222222222222222222222233222222100",
	"              00000000000000000000000011000000000001220000000022222100",
	"                                     0000          00000      000000",
]
const WAVE_PALETTE := {"0":Color("463145"),"1":Color("9a4d56"),"2":Color("eb996b"),"3":Color("ffe3aa")}
const ECHO_PALETTE := {"0":Color("2d354e"),"1":Color("506c92"),"2":Color("89d0d4"),"3":Color("e4fff8")}
const BEAM_PALETTE := {"0":Color("3f354e"),"1":Color("8f765d"),"2":Color("f7cf80"),"3":Color("fff2c4")}
static var wave_cels: Dictionary = {}
static var beam_texture: Texture2D

static func wave_cel(frame: int, echo: bool) -> Texture2D:
	var key := Vector2i(posmod(frame, FIELD_WAVES.size()), int(echo))
	if not wave_cels.has(key):
		wave_cels[key] = texture(FIELD_WAVES[key.x], ECHO_PALETTE if echo else WAVE_PALETTE)
	return wave_cels[key]

static func draw_wave(view, shot: Dictionary, point: Vector2) -> void:
	var motion: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var frame := int(float(shot.age) * 14.) if motion else 0
	var cel := wave_cel(frame, bool(shot.get("echo", false)))
	var size := cel.get_size() * Vector2(1.1, 1.55)
	view.draw_set_transform(point.round(), 0., Vector2(-1. if float(shot.v.x) < 0. else 1., 1.))
	view.draw_texture_rect(cel, Rect2((-size * .5).round(), size.round()), false)
	view.draw_set_transform(Vector2.ZERO)

static func beam_cel() -> Texture2D:
	if beam_texture == null:
		beam_texture = texture(FIELD_BEAM, BEAM_PALETTE)
	return beam_texture

static func draw_beam(view, shot: Dictionary, point: Vector2) -> void:
	# Expose the artwork from its nose, so a new shot cannot draw behind the muzzle.
	var cel := beam_cel()
	var velocity := Vector2(shot.v)
	var size := cel.get_size()
	var width := minf(floorf(velocity.length() * float(shot.age) * .5), size.x)
	if width < 1.:return
	view.draw_set_transform(point.round(), velocity.angle(), Vector2.ONE)
	view.draw_texture_rect_region(cel, Rect2(Vector2(-width * 2. + 1., -floorf(size.y * .5)), Vector2(width * 2., size.y)), Rect2(Vector2(size.x - width, 0.), Vector2(width, size.y)))
	view.draw_set_transform(Vector2.ZERO)

const EXHAUST := [
	["  00  ", " 02100", "0223200", "0233320", "0122210", " 00100", "  00"],
	["    00  ", "  00200 ", " 0212200", "02222210", "01211100", " 01100  ", "  000"],
]
const EXHAUST_INK := {"0":Color("513f54"),"1":Color("6d5568"),"2":Color("9b7481"),"3":Color("f6bf79")}
static var exhaust_cels: Dictionary = {}

static func exhaust_cel(hot: bool) -> Texture2D:
	var index := 0 if hot else 1
	if not exhaust_cels.has(index):
		exhaust_cels[index] = texture(EXHAUST[index], EXHAUST_INK)
	return exhaust_cels[index]

static func draw_flight(view, kind: String, age: float, point: Vector2, direction: Vector2, ink: String) -> void:
	if kind == "rocket":
		var side := direction.orthogonal()
		var hot := exhaust_cel(true)
		var cool := exhaust_cel(false)
		for i in 5:
			var amount := float(i) / 4.
			var drift := sin(age * 12. - float(i) * .9) * amount * 7.
			var back: Vector2 = (point - direction * (30. + float(i) * 10.) + side * drift).round()
			var cel := hot if i < 2 else cool
			var size := (cel.get_size() * lerpf(1., 1.54, amount)).round()
			view.draw_texture_rect(cel, Rect2((back - size * .5).round(), size), false, Color(1., 1., 1., .88 - .68 * amount))
	elif kind in ["pistol", "heavy", "vehicle", "arc"]:
		var tint := Color(Color(ink), .42 if kind == "pistol" else .55)
		view.draw_line((point - direction * 30.).round(), (point - direction * 13.).round(), tint, 2.)

const BLAST_FRAMES := 8
const MUZZLE_KINDS := ["pistol","heavy","scatter","arc","beam","disc","harpoon",
        "seeker","spore","rocket","nova","skimmer","shell","wind","drill"]

# This atlas stores impact, muzzle and tongue artwork in actual world pixels.
# Crop straight from the texture, retaining the small shapes and their registration.
const ACTION_FX_PATH := "res://assets/m1-action-effects.png"
static var action_sheet: Texture2D
static var action_cels: Dictionary = {}

static func action_cel(region: Rect2i) -> AtlasTexture:
	if not action_cels.has(region):
		if action_sheet == null:
			action_sheet = load(ACTION_FX_PATH) as Texture2D
		var cel := AtlasTexture.new()
		cel.atlas = action_sheet
		cel.region = Rect2(region)
		cel.filter_clip = true
		action_cels[region] = cel
	return action_cels[region]

static func rocket_blast_pose(frame: int) -> Texture2D:
	return action_cel(Rect2i(clampi(frame,0,BLAST_FRAMES-1)*128,0,128,128))

static func draw_rocket_blast(view, blast: Dictionary) -> void:
	var point: Vector2 = view.at(Vector2(blast.p)).round()
	var progress := clampf(float(blast.age) / float(blast.get("life", .5)), 0., 1.)
	var animated: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var frame := mini(floori(progress * BLAST_FRAMES), BLAST_FRAMES - 1) if animated else 3
	var fade := 1. - smoothstep(.65, 1., progress)
	view.draw_texture(rocket_blast_pose(frame),point-Vector2(64,64),Color(1.,1.,1.,fade))

const HONEY_PIXELS := [
	[
		"      0         0000          00", "     000  000000111100     00010   00",
		"   000110011112223222100000112210000100", "  011222222232223322232222222222232210000",
		"0012223322222222222222222222322222222111100", "0111111111111111111111111111111111111111100",
		" 00000000000000000000000000000000000000000",
	],
	["   0", "  030", " 03220", "0322220", "0122210", " 01110", "  000"],
]
const HONEY_INK := {
	"0":Color("58332d"), "1":Color("9a4f33"), "2":Color("d99042"), "3":Color("ffcf68"),
}
static var honey_cels: Array[Texture2D] = []

static func honey_pose(index: int) -> Texture2D:
	if honey_cels.is_empty():
		for rows: Array in HONEY_PIXELS:
			honey_cels.append(texture(rows, HONEY_INK))
	return honey_cels[index]

static func draw_honey_splash(view, blast: Dictionary) -> void:
	var point: Vector2 = view.at(blast.p).round()
	var phase := clampf(float(blast.age) / float(blast.life), 0., 1.)
	var animated: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var spread := float(blast.radius) * lerpf(.35, 1., smoothstep(0., .28, phase)) if animated else float(blast.radius)
	var tint := Color(1., 1., 1., 1. - smoothstep(.45, 1., phase))
	# Keep the pooling edge at the impact surface so the effect reads on
	# solid floors and elevated planks. Its width follows the real blast.
	view.draw_texture_rect(honey_pose(0), Rect2((point + Vector2(-spread, -11.)).round(), Vector2(roundf(spread * 2.), 12.)), false, tint)
	if not animated:
		return
	var drop := honey_pose(1)
	for i in range(7):
		var x := float(i - 3) * spread / 3.5
		var y := -sin(phase * PI) * float(14 + i % 3 * 10)
		view.draw_texture(drop, (point + Vector2(x - 3., y - 6.)).round(), tint)

static func muzzle_cel(kind: String, frame: int) -> Texture2D:
	var row := maxi(0,MUZZLE_KINDS.find(kind))
	return action_cel(Rect2i(row*48,128+32*clampi(frame,0,2),48,32))

static func draw_muzzle(view, point: Vector2, aim: Vector2, kind: String, colour: Color) -> void:
	var elapsed := clampf(.18 - float(view.world.shot_flash),0.,.058)
	var animated: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var frame := mini(2,int(elapsed * 3. / .058)) if animated else 0
	view.draw_set_transform(point.round(), aim.angle(), Vector2.ONE)
	view.draw_texture(muzzle_cel(kind,frame),Vector2(-2,-16),Color.WHITE.lerp(colour,.08))
	view.draw_set_transform(Vector2.ZERO)

static func draw_armour_chip(view, blast: Dictionary) -> void:
	var point: Vector2 = view.at(Vector2(blast.p)).round()
	var age := clampf(float(blast.age) / float(blast.life), 0., 1.)
	var animated: bool = view.host.motion_enabled and not view.host.options.reduced_motion
	var radius := 4. + age * 13. if animated else 7.
	var bright := Color(Color("fff1a3"), 1. - age)
	var shade := Color(Color("945442"), 1. - age)
	for offset in [Vector2(-.8, -.5), Vector2(.25, -1.), Vector2(.8, -.3)]:
		var tip: Vector2 = (point + offset * radius).round()
		view.draw_line(tip, tip - offset * 5., shade, 3.)
		view.draw_line(tip, tip - offset * 3., bright, 1.)

static func draw_beetle_shell(v,enemy: Dictionary) -> void:
	if not CampaignWeapons.shell_beetle(enemy) or bool(enemy.defeated):return
	var p: Vector2=v.at(Vector2(float(enemy.x),float(enemy.y)))
	var front:=float(enemy.facing)
	if CampaignWeapons.shell_open(enemy):
		v.draw_rect(Rect2((p+Vector2(5.*front,-29.)).round()-Vector2(3.,2.),Vector2(7.,4.)),Color('cf7556'))
		v.draw_rect(Rect2((p+Vector2(5.*front,-30.)).round()-Vector2(1.,1.),Vector2(3.,3.)),Color('fbd487'))
		return
	for corner in [Vector2(11.,-45.),Vector2(16.,-42.),Vector2(20.,-39.)]:
		var step: Vector2=(p+Vector2(corner.x*front,corner.y)).round()
		v.draw_rect(Rect2(step-Vector2(2.,1.),Vector2(5.,4.)),Color('44364d'))
		v.draw_rect(Rect2(step-Vector2(1.,1.),Vector2(3.,2.)),Color('edc480'))
