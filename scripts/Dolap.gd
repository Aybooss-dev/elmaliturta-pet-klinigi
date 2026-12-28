extends RefCounted

const DATA=preload("res://scripts/Parcalar.gd")
const DYES=["ffffff","898e4e","a33640","b46c38","405a48","4d6482","dfadab","f5dfb5"]
static var cache={}
static func clean(raw,gender="female")->Array:
	var result=[]
	if raw is Array:
		for entry in raw:
			if entry is Array and entry.size()==2 and entry[0] is String and DATA.items.has(entry[0]) and not entry[0] in DATA.locks and entry[0].begins_with("m_")==(gender=="male") and (entry[1] is float or entry[1] is int):
				for old in result:
					if old[0]==entry[0] or (old[0] in DATA.glasses and entry[0] in DATA.glasses):result.erase(old);break
				result.append([entry[0],clampi(int(entry[1]),0,DYES.size()-1)])
	return result

static func source(id:String)->Image:
	if not cache.has(id):
		var im=load("res://assets/dolap/"+id+".png").get_image()
		if im.is_compressed(): im.decompress()
		im.convert(Image.FORMAT_RGBA8)
		cache[id]=im
	return cache[id]

static func paint(canvas:Image,id:String,rect:Array,dye:int):
	var im:Image=source(id).duplicate()
	im.resize(int(rect[2]),int(rect[3]),Image.INTERPOLATE_BILINEAR)
	if dye:
		var col=Color(DYES[dye])
		for y in im.get_height():
			for x in im.get_width():
				var pixel=im.get_pixel(x,y)
				if pixel.a<.01:continue
				var tinted=col*clampf(pixel.v*1.65,.12,1.44)
				tinted.a=pixel.a
				im.set_pixel(x,y,pixel.lerp(tinted,.82))
	if rect.size()>4:im.flip_x()
	canvas.blend_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(int(rect[0]),int(rect[1])))

static func render(stack:Array,gender="female")->Texture2D:
	var canvas:Image=source("man" if gender=="male" else "base").duplicate()
	var fitted=""
	for e in stack:
		if e[0] in DATA.glasses and not e[1]:
			fitted=e[0]
			canvas.blit_rect(source("face_"+fitted),Rect2i(0,0,400,205),Vector2i.ZERO)
	for entry in stack:
		if entry[0]==fitted:continue
		for rect in DATA.items[entry[0]][2]:
			paint(canvas,entry[0],rect,entry[1])
	return ImageTexture.create_from_image(canvas)

static func color(stack:Array,part:int,fallback:Color)->Color:
	for i in range(stack.size()-1,-1,-1):
		var entry=stack[i]
		var item=DATA.items[entry[0]]
		if item[0]==part or (item[0]==2 and part<2):
			return Color(DYES[entry[1]] if entry[1] else item[3])
	return fallback
