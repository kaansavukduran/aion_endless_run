class_name CampaignRocketArt
extends RefCounted

## The pickup and held weapon share the same illustration and physical sockets.
const LAUNCHER: Texture2D = preload("res://assets/m1-relay-launcher.png")
const CARTRIDGE_POUCH: Texture2D = preload("res://assets/m1-cartridge-pouch.png")
const HELD_GRIP := Vector2(125, 196)
const HELD_MUZZLE := Vector2(305, 106)
const HELD_SCALE := 0.1375

static func texture(kind: String) -> Texture2D:
	return LAUNCHER if kind == "rocket" else CARTRIDGE_POUCH

static func pickup(kind: String) -> Dictionary:
	var illustration := texture(kind)
	var width := 52.0 if kind == "rocket" else 36.0
	var size := illustration.get_size() * width / illustration.get_width()
	return {"texture": illustration, "offset": -size * 0.5, "size": size,
		"source_key": "relay-workshop-pixels", "kind": kind}

static func weapon_metrics() -> Dictionary:
	return {"kind": "rocket", "display_source": "rocket", "size": LAUNCHER.get_size() * HELD_SCALE,
		"offset": -HELD_GRIP * HELD_SCALE, "muzzle": (HELD_MUZZLE - HELD_GRIP) * HELD_SCALE,
		"factor": HELD_SCALE, "grip_pixel": HELD_GRIP, "muzzle_pixel": HELD_MUZZLE}
