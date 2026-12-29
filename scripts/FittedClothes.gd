extends RefCounted
# Real volumes attached to the walking rig. UV patches reuse the original illustrated wardrobe.
const Closet=preload("res://scripts/Dolap.gd")
const SKIRTS=["pleat","green","tier"]
const SHORTS=["tartan","jean","overall","m_short","m_light"]
const SHORT_SLEEVES=["frog","apple","ivory","m_cocoa","m_blue","stripe"]
const SLEEVELESS=["vest","rose","denim","lace","overall"]
const BOOTS=["rain","horse","laced","boot","m_boot"]
const SKIN=Color("#f0c49e")
static var textures:Dictionary={}

static func selected(stack:Array, categories:Array)->Array:
	for i in range(stack.size()-1,-1,-1):
		if Closet.DATA.items[stack[i][0]][0] in categories:return stack[i]
	return []

static func tint(entry:Array,fallback:Color)->Color:
	if entry.is_empty():return fallback
	return Color(Closet.DYES[entry[1]] if entry[1] else Closet.DATA.items[entry[0]][3])

# Stitch the front crop to a quiet fabric back. Alpha never reaches the 3D skin.
static func texture(entry:Array, region:Rect2, back:bool=false)->Texture2D:
	if entry.is_empty():return null
	var key=str(entry)+str(region)+str(back)
	if textures.has(key):return textures[key]
	var source=Closet.dyed(entry[0],entry[1])
	var result=Image.create(128,128,false,Image.FORMAT_RGBA8)
	var base=tint(entry,Color.WHITE)
	for y in 128:
		for x in 128:
			var u=float(x)/127.0
			var v=float(y)/127.0
			# Second half of the UV wrap is the back, not a duplicate of chest embroidery.
			var sx=region.position.x+region.size.x*(u*2.0 if u<.5 else (.08+absf(u-.75)*.3 if back else 2.0-u*2.0))
			var sy=region.position.y+region.size.y*v
			var px=source.get_pixel(clampi(int(sx*source.get_width()),0,source.get_width()-1),clampi(int(sy*source.get_height()),0,source.get_height()-1))
			if px.a<.9:px=base.lerp(px,px.a if px.a>.1 else 0.0)
			px.a=1.0
			result.set_pixel(x,y,px)
	result.generate_mipmaps()
	var tex=ImageTexture.create_from_image(result)
	if textures.size()>=96:textures.clear()
	textures[key]=tex
	return tex

# Profiles are ordered from waist/neck to hem, expressed as (height, x radius, z radius).
# A mild sinusoidal fold in the fabric gives skirt hems real pleats.
static func volume(factory,parent:Node3D,label:String,profile:Array,col:Color,tex:Texture2D=null,pleats:float=0.0,pos:=Vector3.ZERO,rot:=Vector3.ZERO)->MeshInstance3D:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N=32
	for r in profile.size():
		var ring:Vector3=profile[r]
		for i in range(N+1):
			var angle=TAU*float(i)/N-PI*.5
			var fold=1.0+pleats*float(r)/float(profile.size()-1)*cos(angle*10.0)
			var p=Vector3(sin(angle)*ring.y*fold,ring.x,cos(angle)*ring.z*fold)
			st.set_uv(Vector2(float(i)/N,float(r)/float(profile.size()-1)))
			st.add_vertex(p)
	for r in range(profile.size()-1):
		for i in N:
			var a=r*(N+1)+i
			var b=a+N+1
			for k in [a,a+1,b,a+1,b+1,b]:st.add_index(k)
	st.generate_normals()
	var mesh=st.commit()
	var mat=factory.get_toon_mat(Color.WHITE if tex!=null else col,.004,tex)
	var instance=factory.add_mesh(parent,mesh,mat,pos,rot)
	instance.name=label
	return instance

static func torso(factory,root:Node3D,stack:Array,top_col:Color,bot_col:Color,female:bool)->Dictionary:
	var upper=selected(stack,[0,2])
	var shirt=selected(stack,[0])
	var lower=selected(stack,[1,2])
	var top_id="" if upper.is_empty() else upper[0]
	var lower_id="" if lower.is_empty() else lower[0]
	var dress=selected(stack,[2])
	var bottom_is_skirt=lower_id in SKIRTS or (not dress.is_empty() and lower==dress)
	var default_skirt=female and lower.is_empty()
	# The last chosen waist item pulls an earlier shirt inside the waistband.
	var tucked=not lower.is_empty() and not upper.is_empty() and stack.find(lower)>stack.find(upper)
	var hem=.56 if tucked else .48
	var pants_stack=stack.filter(func(e):return Closet.DATA.items[e[0]][0]==1 and not e[0] in SKIRTS)
	var pants=selected(pants_stack,[1])
	var sleeve=shirt if top_id in SLEEVELESS and not shirt.is_empty() else upper
	var top_tex=texture(upper,Rect2(.26,.06,.48,.37 if upper==dress and not dress.is_empty() else .88),true)
	volume(factory,root,"FittedTorso",[Vector3(1.05,.12,.10),Vector3(1.0,.19,.145),Vector3(.92,.245,.17),Vector3(.76,.221,.16),Vector3(.64,.19,.145),Vector3(hem,.197,.15),Vector3(hem,.01,.01)],top_col,top_tex)
	if tucked:
		volume(factory,root,"Waistband",[Vector3(.585,.205,.155),Vector3(.53,.205,.155),Vector3(.52,.19,.14)],bot_col,texture(lower,Rect2(.28,.06,.42,.13)))
	var skirt_node:Node3D=null
	if bottom_is_skirt or default_skirt:
		skirt_node=Node3D.new()
		skirt_node.name="SpringSkirt"
		root.add_child(skirt_node)
		skirt_node.position.y=.57
		var length=.39 if lower_id in ["tier","rose","lace"] else .27
		volume(factory,skirt_node,"PleatedHem",[Vector3(.02,.20,.15),Vector3(-.07,.25,.18),Vector3(-length*.65,.30,.22),Vector3(-length,.36,.25),Vector3(-length,.30,.20)],bot_col,texture(lower,Rect2(.08,.35 if bottom_is_skirt and lower==dress else .06,.84,.60 if lower==dress and not dress.is_empty() else .88)),.065)
	return {"upper":upper,"sleeve":sleeve,"lower":pants if not pants.is_empty() else lower,"leg_color":tint(pants,bot_col),"skirt":skirt_node,"skirted":(bottom_is_skirt or default_skirt) and pants.is_empty()}

static func arm(factory,pivot:Node3D,entry:Array,side:float,col:Color):
	var id="" if entry.is_empty() else entry[0]
	var short=id in SHORT_SLEEVES
	var bare=id in SLEEVELESS
	factory.add_capsule(pivot,.061,.39,Vector3(side*.03,-.18,0),SKIN,Vector3(0,0,-side*12),.006)
	if not bare:
		var length=.13 if short else .34
		var wide=.105 if id in ["cape","knit","m_cable","m_hood","pilot","shear"] else .086
		volume(factory,pivot,"FittedSleeve",[Vector3(.025,.055,.058),Vector3(-.045,wide,wide*.9),Vector3(-length*.74,wide*.85,wide*.78),Vector3(-length,.073,.07),Vector3(-length,.055,.052)],col,texture(entry,Rect2(.10,.27,.13,.60)),0,Vector3(side*.025,0,0),Vector3(0,0,side*12))

static func leg(factory,pivot:Node3D,entry:Array,shoe:Array,skirted:bool,bot_col:Color,shoe_col:Color,sock:Array=[]):
	var id="" if entry.is_empty() else entry[0]
	var shoe_id="" if shoe.is_empty() else shoe[0]
	factory.add_capsule(pivot,.069,.40,Vector3(0,-.19,0),SKIN,Vector3.ZERO,.006)
	if not sock.is_empty():
		volume(factory,pivot,"FittedSock",[Vector3(-.18,.077,.079),Vector3(-.20,.079,.08),Vector3(-.39,.076,.083)],tint(sock,Color.WHITE),texture(sock,Rect2(.12,.1,.76,.8)))
	if not skirted:
		var length=.22 if id in SHORTS else .37
		var wide=.105 if id in ["balloon","cuff","m_ivory","m_sand","m_cargo","m_ash","m_brown","m_navy"] else .086
		var hem=.115 if id=="flare" else (wide*.84 if id!="balloon" else .069)
		volume(factory,pivot,"FittedTrouser",[Vector3(.022,.095,.10),Vector3(-.08,wide,.106),Vector3(-length*.75,wide,.09),Vector3(-length,hem,.08),Vector3(-length,.06,.055)],bot_col,texture(entry,Rect2(.13,.38 if id=="overall" else .06,.36,.60 if id=="overall" else .87)))
	var height=.26 if shoe_id in ["rain","horse","laced"] else .12
	if shoe_id in BOOTS:
		volume(factory,pivot,"BootShaft",[Vector3(-.39+height,.093,.09),Vector3(-.39+height-.02,.096,.094),Vector3(-.39,.085,.09)],shoe_col,texture(shoe,Rect2(.1,.05,.8,.8)))
	var foot=factory.add_capsule(pivot,.092,.26,Vector3(0,-.39,.05),shoe_col,Vector3(90,0,0),.006)
	foot.name="FittedShoe"
	if not shoe.is_empty():
		foot.material_override=factory.get_toon_mat(Color.WHITE,.006,texture(shoe,Rect2(.12,.48,.76,.47)))
	factory.add_capsule(pivot,.087,.26,Vector3(0,-.434,.055),shoe_col.darkened(.4),Vector3(90,0,0),.003,Vector3(1,.95,.35))

# Fitted frames follow the actual 3D face curvature instead of sitting in mid-air.
static func glasses(factory,head:Node3D,entry:Array):
	var id=entry[0]
	var color=tint(entry,Color("#b48a32"))
	if id.ends_with("gold") and entry[1]==0:color=Color("#d39b31")
	if id.ends_with("olive") and entry[1]==0:color=Color("#747547")
	var roundness=1.0 if id.ends_with("round") else .60
	for side in [-1.0,1.0]:
		var points:Array[Vector3]=[]
		for i in range(25):
			var a=TAU*float(i)/24.0
			var x=side*.102+.082*signf(cos(a))*pow(absf(cos(a)),roundness)
			var y=.018+.062*signf(sin(a))*pow(absf(sin(a)),roundness)
			var z=sqrt(maxf(.035,.286*.286-x*x-y*y))+.017
			points.append(Vector3(x,y,z))
		for i in range(points.size()-1):
			var a=points[i]
			var b=points[i+1]
			var rod=factory.add_cyl(head,.009,.009,a.distance_to(b)+.003,(a+b)*.5,color,Vector3.ZERO,0)
			rod.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
		var a=Vector3(side*.184,.026,.239)
		var b=Vector3(side*.275,.025,.038)
		var arm=factory.add_cyl(head,.009,.009,a.distance_to(b),(a+b)*.5,color,Vector3.ZERO,0)
		arm.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	factory.add_cyl(head,.009,.009,.046,Vector3(0,.024,.303),color,Vector3(0,0,90),0)
