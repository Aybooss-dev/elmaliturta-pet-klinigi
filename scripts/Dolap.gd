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
		if DATA.items.has(id):
			# Remove chroma-key residue at the silhouette. Interior embroidery is kept.
			for y in range(1,im.get_height()-1):
				for x in range(1,im.get_width()-1):
					var px=im.get_pixel(x,y)
					if px.a<.015:continue
					if px.v>.87 and px.s>.67:
						var edge=minf(minf(im.get_pixel(x-1,y).a,im.get_pixel(x+1,y).a),minf(im.get_pixel(x,y-1).a,im.get_pixel(x,y+1).a))
						if edge<.18:im.set_pixel(x,y,Color(0,0,0,0))
		cache[id]=im
	return cache[id]

static var dyed_cache={}
static func dyed(id:String,dye:int)->Image:
	var key=id+":"+str(dye)
	if dyed_cache.has(key):return dyed_cache[key]
	var im:Image=source(id).duplicate()
	if dye:
		var col=Color(DYES[dye])
		var fabric=Color(DATA.items[id][3])
		for y in im.get_height():
			for x in im.get_width():
				var pixel=im.get_pixel(x,y)
				if pixel.a<.10 or pixel.v<.25:continue
				var hue_distance=absf(pixel.h-fabric.h)
				hue_distance=minf(hue_distance,1.0-hue_distance)
				if fabric.s>.18 and pixel.s>.25 and hue_distance>.13:continue
				var tinted=col*clampf(pixel.v*1.40,.15,1.30)
				tinted.a=pixel.a
				im.set_pixel(x,y,pixel.lerp(tinted,smoothstep(.25,.48,pixel.v)*.88))
	if dyed_cache.size()>=32:dyed_cache.clear()
	dyed_cache[key]=im
	return im

static func paint(canvas:Image,id:String,rect:Array,dye:int):
	var im:Image=dyed(id,dye).duplicate()
	im.resize(int(rect[2]),int(rect[3]),Image.INTERPOLATE_BILINEAR)
	if rect.size()>4:im.flip_x()
	canvas.blend_rect(im,Rect2i(Vector2i.ZERO,im.get_size()),Vector2i(int(rect[0]),int(rect[1])))

static func render(stack:Array,gender="female")->Texture2D:
	var canvas:Image=source("man" if gender=="male" else "base").duplicate()
	var fitted=""
	for e in stack:
		if e[0] in DATA.glasses and not e[1]:
			fitted=e[0]
			canvas.blit_rect(source("face_"+fitted),Rect2i(0,0,400,205),Vector2i.ZERO)
	for index in stack.size():
		var entry=stack[index]
		if entry[0]==fitted:continue
		var item=DATA.items[entry[0]]
		for rect in item[2]:
			paint(canvas,entry[0],rect,entry[1])
		if item[0]==1:
			# Waistband goes over the torso; keep sleeves and hands in front of the outer seams.
			var waist: Array=item[2][0]
			var left=int(waist[0])+int(waist[2]*.18)
			var right=int(waist[0])+int(waist[2]*.82)
			var y0=int(waist[1])
			for prior in range(index):
				var top=stack[prior]
				if DATA.items[top[0]][0]!=0:continue
				var sleeve=Image.create(400,800,false,Image.FORMAT_RGBA8)
				for rect in DATA.items[top[0]][2]:paint(sleeve,top[0],rect,top[1])
				for y in range(y0,mini(y0+150,800)):
					for x in range(400):
						if x>=left and x<=right:continue
						var px=sleeve.get_pixel(x,y)
						if px.a>.02:canvas.set_pixel(x,y,canvas.get_pixel(x,y).blend(px))

	return ImageTexture.create_from_image(canvas)

static func color(stack:Array,part:int,fallback:Color)->Color:
	for i in range(stack.size()-1,-1,-1):
		var entry=stack[i]
		var item=DATA.items[entry[0]]
		if item[0]==part or (item[0]==2 and part<2):
			return Color(DYES[entry[1]] if entry[1] else item[3])
	return fallback
