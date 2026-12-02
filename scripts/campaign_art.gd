class_name AionCampaignArt
extends RefCounted
const META = preload("res://assets/ARCADE-MACHINES-PROVENANCE.json")
const SOURCE := "res://assets/arcade-machines.png" # Path only: pixels come from RunnerSourcePixels.
# 0.41.0: Process-wide shared arcade-machines & melee cache.
static var source: Image
static var cache: Dictionary = {}
const MELEE = preload("res://assets/CAMPAIGN-MELEE-PROVENANCE.json")

func melee(hero: String, frame: int) -> Dictionary:
	var key := hero+str(frame)
	if cache.has(key): return cache[key]
	var data: Dictionary = MELEE.data.heroes[hero]
	var melee_sheet: Image=RunnerSourcePixels.sheet("res://"+str(data.path))
	var f: Dictionary = data.frames[clampi(frame,0,5)]
	var b: Array = f.bounds
	var image := Image.create_empty(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):
		image.blit_rect(melee_sheet,Rect2i(int(f.rect[0])+int(run[1]),int(f.rect[1])+int(run[0]),int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	var factor: float = data.scale
	cache[key] = {"texture":RunnerSourcePixels.render_texture(image),"offset":Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*factor,"size":image.get_size()*factor}
	return cache[key]

func pose(row: int, frame: int) -> Dictionary:
	frame = posmod(frame,6)
	var key := Vector2i(row,frame)
	if cache.has(key): return cache[key]
	if source==null:
		source=RunnerSourcePixels.sheet(SOURCE)
	var f: Dictionary = META.data.frames[row][frame]
	var b: Array = f.bounds
	var image := Image.create_empty(int(b[2])-int(b[0])+4,int(b[3])-int(b[1])+4,false,Image.FORMAT_RGBA8)
	for run in RunnerSourcePixels.runs(f):
		image.blit_rect(source,Rect2i(int(f.rect[0])+int(run[1]),int(f.rect[1])+int(run[0]),int(run[2]),1),Vector2i(int(run[1])-int(b[0])+2,int(run[0])-int(b[1])+2))
	var scale: float = META.data.scales[row]
	cache[key] = {"texture":RunnerSourcePixels.render_texture(image),"offset":Vector2(float(b[0])-float(f.origin[0])-2.,float(b[1])-float(f.origin[1])-2.)*scale,"size":image.get_size()*scale,"source_row":row,"source_frame":frame}
	return cache[key]
