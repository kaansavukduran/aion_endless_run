class_name MissionCostumeArt
extends RefCounted

const REGISTER=preload("res://assets/costumes/register.json")
const DIRECTORY:="res://assets/costumes/"

static func texture(hero: String, pose: Dictionary, original: Image, head_frame: int=-1) -> ImageTexture:
	var row:="%s-%d"%[pose.source_key,pose.source_row]
	var entry: Array=REGISTER.data[row][int(pose.source_frame)]
	var logical:=original.get_size()
	var raster: Image
	if entry.is_empty():
		raster=RunnerSourcePixels.sheet(DIRECTORY+hero+".png")
	else:
		raster=original.duplicate()
		raster.resize(logical.x*2,logical.y*2,Image.INTERPOLATE_NEAREST)
		var sheet:=RunnerSourcePixels.sheet(DIRECTORY+row+".png")
		var crop:=Rect2i(entry[0],0,entry[1],entry[2])
		var target:=Vector2i(entry[3],entry[4])
		var detail:=raster.get_region(Rect2i(target,crop.size))
		var source:=detail.get_data()
		detail.blend_rect(sheet,crop,Vector2i.ZERO)
		# Material paint changes RGB only, including on the partially transparent
		# source artwork. Retain the original per-pixel coverage for compositing.
		keep_coverage(detail,source)
		raster.blit_rect(detail,Rect2i(Vector2i.ZERO,crop.size),target)
	if head_frame>=0:
		var eye:=Vector2i(((Vector2(pose.face_local)-Vector2(pose.offset))/float(pose.source_scale)).round())*2
		var bounds:=Rect2i(eye-Vector2i(264,180),Vector2i(404,256))
		var dest:=bounds.intersection(Rect2i(Vector2i.ZERO,raster.get_size()))
		var heads:=RunnerSourcePixels.sheet(DIRECTORY+"aion-heads.png")
		var source_rect:=Rect2i(Vector2i(404*head_frame,0)+dest.position-bounds.position,dest.size)
		var head:=raster.get_region(dest)
		var coverage:=head.get_data()
		head.blit_rect_mask(heads,heads,source_rect,Vector2i.ZERO)
		keep_coverage(head,coverage)
		raster.blit_rect(head,Rect2i(Vector2i.ZERO,dest.size),dest.position)
	var result:=ImageTexture.create_from_image(raster)
	result.set_size_override(logical)
	return result

static func keep_coverage(image: Image,source: PackedByteArray) -> void:
	var ink:=image.get_data()
	for i in range(3,source.size(),4):ink[i]=source[i]
	image.set_data(image.get_width(),image.get_height(),false,Image.FORMAT_RGBA8,ink)
