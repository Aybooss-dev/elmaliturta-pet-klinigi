extends RefCounted
# Local coordinates are metres. Front faces point to +Z.
const ART = {
	"reception": preload("res://assets/images/rooms/reception.png"),
	"exam": preload("res://assets/images/rooms/exam.png"),
	"ward": preload("res://assets/images/rooms/ward.png"),
	"xray": preload("res://assets/images/rooms/xray.png"),
	"ultrasound": preload("res://assets/images/rooms/ultrasound.png")
}
const O = "879050"
const R = "9f3943"
const W = "a56139"
const H = "e6b371"
const M = "a2afbb"
const C = "ffeac4"
const D = "573127"
const G = "d7a14b"
const SKY = "89bed0"
const SLOTS = [-3.8,-2.12,-0.44,-3.8,-2.12,-0.44,1.48,3.42]
var f
var root: Node3D
var room: String
var targets: Array[Dictionary] = []

func tint(hex: String) -> Color:
	return Color(hex) * (Color("a59bbc") if room == "ultrasound" else Color.WHITE)

func box(x,y,z,w,h,d,c,rounding=0.025):
	return f.add_box(root,Vector3(w,h,d),Vector3(x,y,z),tint(c),Vector3.ZERO,0.009,null,Vector2.ONE,0.0,rounding)

func cyl(x,y,z,r,h,c):
	return f.add_cyl(root,r,r,h,Vector3(x,y,z),tint(c))

func ball(x,y,z,r,c,scale=Vector3.ONE):
	return f.add_sphere(root,r,Vector3(x,y,z),tint(c),scale)

func shade(x,z,w,d):
	f.add_blob_shadow(root,w,d,Vector3(x,0.018,z))

func hit(id,x,y,z,w,h,d):
	targets.append({"id":id,"bounds":AABB(Vector3(x-w/2.0,y-h/2.0,z-d/2.0),Vector3(w,h,d))})

# Use the original drawings as texture atlases for the fine print, fabric and instruments.
func detail(id, rect: Rect2,x,y,z,w,h,angle=0.0):
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = ART[id]
	mat.uv1_offset = Vector3(rect.position.x/1536.0,rect.position.y/1024.0,0)
	mat.uv1_scale = Vector3(rect.size.x/1536.0,rect.size.y/1024.0,1)
	var q := QuadMesh.new()
	q.size = Vector2(w,h)
	return f.add_mesh(root,q,mat,Vector3(x,y,z),Vector3(0,angle,0))

func build(factory,parent,id,pet):
	f = factory
	root = parent
	room = id
	targets.clear()
	var a := 5.35 if id=="ward" else (4.25 if id=="xray" else 4.92)
	var wall := "ffe7c0" if id!="ultrasound" else "b18a84"
	f.add_box(root,Vector3(26,.12,18),Vector3(0,-.06,0),tint("fff2dc"),Vector3.ZERO,0,f.tex_plank_floor,Vector2(3,3))
	box(0,3.5,-3.46,25,7,.18,wall,0)
	for s in [-1,1]:
		box(s*a,3.5,-.23,.15,7,6.6,wall,0)
		box(s*(a-.1),.19,-.23,.09,.38,6.6,W)
		box(s*(a-.1),4.7,-.23,.15,.15,6.6,W)
		box(s*(a-.1),2.38,-3.27,.16,4.7,.16,W)
		box(s*(a-.1),2.35,3.03,.2,4.7,.18,W)
	for y in [.17,4.7]:
		box(0,y,-3.29,a*2,.18,.15,W)
	if id!="xray":
		box(-a+.12,2.6,-1,.1,3.55,3.5,W)
		if id=="ultrasound":
			for j in range(16):
				cyl(-a+.2,2.6,-2.63+j*.216,.145,3.52,"922639" if j%2 else "752431")
		else:
			detail("reception",Rect2(8,20,333,509),-a+.185,2.6,-1,3.32,3.38,90)
			f._add_window_light(root)
		box(a-.12,1.64,-1.55,.12,3.28,1.65,W)
		detail("exam",Rect2(1359,215,169,584),a-.191,1.62,-1.55,1.53,3.18,-90)
		ball(a-.25,1.23,-.98,.09,G)
		hit("exit",a-.2,1.64,-1.55,.3,3.28,1.65)
	match id:
		"reception": reception()
		"ward": ward()
		"exam": exam()
		"ultrasound": ultrasound()
		"xray": xray()
	if id in ["exam","ultrasound","xray"]:
		hit("treat",0,.85,-.88,3.25,1.72,1.34)
		if pet!="":
			var patient: Node3D = f.build_patient_pet_3d(root,pet,Vector3(0,1.18,-.88))
			patient.scale *= .88

func monitor(x,y,z,id,rect):
	box(x,y+.05,z,.73,.09,.4,D)
	box(x,y+.31,z,.14,.6,.12,D)
	box(x,y+.73,z,1.46,.94,.16,"37313a",.065)
	detail(id,rect,x,y+.73,z+.085,1.34,.821)
	box(x,y+.05,z+.47,1.12,.07,.37,M)
	for j in range(3):
		box(x,y+.095,z+.35+j*.1,.94,.024,.05,D,0)

func reception():
	box(-.18,3.98,-3.25,4.9,.99,.13,W)
	detail(room,Rect2(507,55,657,145),-.18,3.98,-3.178,4.8,.94)
	for j in range(4):
		box(-.22,1.43+j*.59,-3,3.8,.095,.55,W)
		if j==3: break
		for i in range(15):
			var height := .38+.05*((i+2*j)%3)
			box(-1.87+i*.235,1.48+j*.59+height/2,-3,.21,height,.36,[O,R,H,D,"496461"][((i*3)+j)%5])
			box(-1.87+i*.235,1.56+j*.59,-2.81,.19,.035,.02,G,0)
	for x in [-2.1,1.66]:
		box(x,2.31,-3,.12,1.9,.57,W)
	shade(-.22,-.99,2.55,1.05)
	box(-.22,.64,-1,3.72,1.28,1.27,O,.22)
	box(-.22,1.31,-1,3.93,.16,1.48,W,.079)
	box(-.22,.085,-1,3.82,.16,1.37,W,.07)
	detail(room,Rect2(580,547,431,159),-.22,.66,-.357,3.25,1.06)
	box(-.6,1.7,-1,.13,.65,.12,D)
	box(-.6,1.99,-1,1.09,.76,.12,"40363a",.055)
	cyl(.42,1.44,-.78,.19,.1,D)
	ball(.42,1.54,-.78,.16,G)
	ball(.42,1.72,-.78,.043,D)
	box(1.12,1.45,-.97,.67,.11,.52,R)
	cyl(-1.64,1.72,-1,.045,.68,G)
	f.add_cyl(root,.18,.36,.49,Vector3(-1.64,2.16,-1),Color("ffdc8a"))
	hit("desk",-.22,.95,-1,3.94,1.9,1.55)
	for j in range(3):
		var z := -1.52+j*1.32
		var color := R if j==1 else O
		shade(-3.96,z,.96,.8)
		for dx in [-.42,.42]:
			for dz in [-.39,.39]:
				cyl(-3.96+dx,.2,z+dz,.065,.4,W)
		box(-3.96,.52,z,1.24,.41,1.2,color,.19)
		box(-4.44,.98,z,.34,1.29,1.2,color,.16)
		for dz in [-.5,.5]:
			box(-3.98,.79,z+dz,1.13,.41,.21,color,.1)
	box(-3.57,.59,-2.86,1.84,1.17,.77,W)
	box(-3.98,1.75,-2.85,.86,1.15,.66,R)
	detail(room,Rect2(356,347,113,137),-3.98,1.75,-2.51,.84,1.13)
	box(-3.09,1.47,-2.86,.75,.7,.66,C)
	cyl(-3.09,2.18,-2.86,.34,.73,SKY)
	for i in [-1,1]: ball(-3.09+i*.15,1.59,-2.51,.07,R if i<0 else SKY)
	box(3.18,1.72,-2.91,2.12,3.44,.65,W)
	detail(room,Rect2(1309,152,223,377),3.18,1.94,-2.57,1.99,2.88)
	for y in [.48,1.47,2.23,3.42]: box(3.18,y,-2.79,2.21,.093,1,H)
	f._build_potted_olive_tree(root,Vector3(2.12,0,-2.18))
	shade(3.45,.16,1,.86)
	cyl(3.45,.43,.16,.65,.86,H)
	ball(3.45,.38,.784,.34,D,Vector3(1,1,.2))
	for i in range(2):
		var x := 3.12+.64*i
		cyl(x,1.13+i*.34,.16,.11,.84+i*.68,H)
		cyl(x,1.53+i*.66,.16,.52,.19,R if i else O)
		f.add_torus(root,.34,.53,Vector3(x,1.65+i*.66,.16),tint(R if i else O))
	cyl(4.17,1.89,.24,.016,.53,D)
	ball(4.17,1.59,.24,.108,R)
	hit("cat",3.45,1,.16,1.7,2.45,1.2)

func shelf(y):
	box(0,y,-3,5.44,.105,.58,W)
	for i in range(13):
		var x := -2.46+.405*i
		var c = [C,"99542e",R,O,C,D][i%6]
		if i%4==2:
			box(x,y+.27,-3,.33,.42,.32,c)
		else:
			cyl(x,y+.224,-3,.135,.346,c)
			cyl(x,y+.44,-3,.091,.1,D)
			cyl(x,y+.22,-3,.14,.135,C)

func bed(color,steel):
	shade(0,-.88,2.28,1.05)
	box(0,.1,-.88,2.68,.19,1.05,steel,.07)
	box(0,.57,-.88,.68,.95,.57,steel,.09)
	box(0,.99,-.88,3.36,.19,1.5,steel,.088)
	box(0,1.125,-.88,3.23,.11,1.39,color,.05)

func exam():
	box(0,.59,-2.89,8.35,1.18,.88,O)
	box(0,1.22,-2.89,8.55,.14,1,C)
	for i in range(8):
		for y in [.34,.88]:
			box(-3.57+1.02*i,y,-2.43,.985,.5,.06,"959352")
			box(-3.57+1.02*i,y+.09,-2.345,.32,.076,.12,G)
	for j in range(3):
		var x := -2.25+2.25*j
		box(x,3.89,-3.26,2.04,1.34,.11,W)
		detail(room,Rect2(400+j*292,71,276,179),x,3.89,-3.19,1.98,1.29)
	for y in [2.06,2.65]: shelf(y)
	detail(room,Rect2(1220,265,189,224),3.65,2.74,-3.31,1.17,1.45)
	for i in range(3):
		var x := -1.1+i*.48
		cyl(x,1.56,-2.8,.175,.54,[SKY,"925332",C][i])
		cyl(x,1.89,-2.8,.084,.12,D)
		detail(room,Rect2(648+77*i,481,61,42),x,1.56,-2.621,.28,.19)
	cyl(-2.27,1.58,-2.88,.31,.58,"eae2c9")
	for i in range(4): ball(-2.48+i*.14,1.8,-2.67,.095,C)
	f.add_torus(root,.22,.267,Vector3(-3.38,1.34,-2.78),Color(R))
	cyl(-3.03,1.37,-2.73,.117,.08,M)
	box(-3.16,1.34,-2.76,.24,.04,.05,R)
	box(-1.7,1.34,-2.66,.68,.074,.098,C)
	box(1.51,1.35,-2.81,1.58,.12,.65,M)
	for i in range(3):
		cyl(1.57+i*.26,1.57,-2.8,.09,.32,C)
		cyl(1.57+i*.26,1.75,-2.8,.09,.05,R)
		box(1,1.46,-2.99+.18*i,.43,.06,.068,C)
	cyl(3.04,1.9,-2.86,.032,2.9,M)
	box(3.04,3.31,-2.86,1,.055,.05,M)
	for x in [2.72,3.36]:
		box(x,2.91,-2.86,.36,.72,.18,SKY,.086)
		cyl(x,2.32,-2.86,.017,.5,C)
	bed("d3d8db",M)
	box(.61,.23,-.4,.45,.09,.3,D)

func desk():
	shade(3.03,-2.12,1.4,.8)
	for x in [2.02,4.02]: box(x,.6,-2.16,.12,1.2,.98,W)
	box(3.03,1.2,-2.16,2.28,.14,1.11,W)
	box(3.68,.58,-2.16,.68,1.16,.96,O)
	for y in [.28,.61,.94]: box(3.68,y,-1.65,.25,.07,.085,G)
	monitor(2.91,1.27,-2.36,room,Rect2(1114,305,269,155) if room=="xray" else Rect2(1026,333,254,128))
	hit("treat",3.03,1.22,-2.16,2.28,2.5,1.12)

func ultrasound():
	desk()
	box(-.14,3.26,-3.24,3.22,1.854,.16,W)
	detail(room,Rect2(501,231,372,212),-.14,3.26,-3.147,3.14,1.77)
	bed("a8a763",C)
	box(0,.61,-.88,2.4,.43,.91,C)
	for x in [-1.19,1.19]:
		for z in [-1.38,-.38]: ball(x,.145,z,.144,D)
	shade(-3.14,-1.28,1,.87)
	box(-3.14,.72,-1.39,1.32,1.44,1.02,C,.14)
	box(-3.14,1.51,-1.39,1.68,.23,1.22,M,.1)
	monitor(-3.14,1.64,-1.59,room,Rect2(218,338,178,146))
	for i in range(5): cyl(-3.68+i*.26,1.71,-.93,.074,.1,D)
	for x in [-3.63,-3.29]:
		cyl(x,1.17,-.726,.063,.53,C)
		ball(x,1.45,-.726,.124,M)
		f.add_torus(root,.21,.24,Vector3(x,.79,-.73),tint(D),Vector3(90,0,0))
	hit("treat",-3.14,1.41,-1.39,1.68,2.85,1.26)
	shade(-2.33,-.07,.69,.65)
	cyl(-2.33,.4,-.07,.079,.8,M)
	cyl(-2.33,.095,-.07,.411,.08,D)
	cyl(-2.33,.81,-.07,.46,.19,R)
	box(-2.33,1.24,.28,.78,.77,.17,R,.08)
	cyl(-3.86,1.81,-1.09,.093,.36,SKY)
	cyl(-3.86,2.06,-1.09,.048,.14,C)

func xray():
	desk()
	bed("e6ebc9",C)
	box(0,.59,-.88,2.4,.94,1.07,C)
	box(0,.72,-.33,1.43,.17,.08,D)
	box(-1.21,2,-2.71,.51,4,.51,C)
	box(-.6,3.61,-2.7,1.7,.43,.42,M)
	box(0,3.61,-1.81,.4,.4,2,C)
	box(0,3.33,-.88,1.27,.91,.85,C,.145)
	box(0,2.78,-.88,.65,.25,.54,D)
	ball(0,3.36,-.416,.17,G)
	for x in [-.43,.43]: ball(x,3.36,-.42,.08,O if x<0 else R)
	box(-2.94,2.34,-3.25,2.23,2.96,.12,W)
	detail(room,Rect2(54,222,386,539),-2.94,2.34,-3.18,2.16,2.88)
	hit("treat",0,3.24,-.88,1.31,1.27,.89)

func ward():
	shelf(3.71)
	detail(room,Rect2(507,198,197,51),-2.12,3.34,-3.28,1.78,.45)
	for i in range(8):
		var x: float = SLOTS[i]
		var y := .19 if i<3 else (1.63 if i<6 else 1.15)
		shade(x,-2.16,1.1,.96)
		hit(i,x,y+.68,-2.13,1.63,1.42,1.52)
		if i<6:
			box(x,y+.66,-2.83,1.66,1.44,.12,O)
			for s in [-1,1]: box(x+.79*s,y+.66,-2.13,.078,1.44,1.46,O)
			for h in [y-.06,y+1.32]: box(x,h,-2.13,1.68,.11,1.49,O)
			box(x,y+.069,-2.27,1.36,.138,.87,C,.06)
			for j in range(7): cyl(x-.69+.23*j,y+.66,-1.401,.017,1.31,M)
			box(x+.656,y+.66,-1.367,.18,.22,.055,G)
			for side in [-1,1]:
				cyl(x+.365*side,y+.127,-1.679,.204,.24,R if side<0 else SKY)
				cyl(x+.365*side,y+.25,-1.679,.166,.02,W if side<0 else "caedf9")
		else:
			box(x,.565,-2.13,1.66,1.13,1.43,C,.09)
			box(x,1.89,-2.82,1.66,1.53,.08,SKY)
			for side in [-1,1]:
				box(x+side*.79,1.89,-2.13,.09,1.53,1.43,C)
				ball(x+side*.14,.61,-1.39,.053,G)
				f.add_torus(root,.176,.212,Vector3(x+side*.382,1.83,-1.355),tint(M),Vector3(90,0,0))
			box(x,2.62,-2.13,1.66,.135,1.48,C)
			box(x,1.22,-2.13,1.52,.15,1.22,H)
			var glass = box(x,1.87,-1.4,1.56,1.37,.04,SKY)
			glass.material_override = f.get_glass_mat(Color(.58,.88,1,.2))
			box(x,2.98,-2.02,1.02,.61,.36,C)
			detail(room,Rect2(1025,258,62,45),x,2.98,-1.83,.89,.51)
			box(x-.935,2.12,-2,.173,.44,.2,SKY)
	box(-4.43,.19,-.41,1.07,.38,1.03,O)
	box(-4.43,.39,-.41,.95,.02,.93,H)
	for j in range(2):
		box(-4.7+j*.49,.5,-1.05,.45,1,.29,H if not j else R,.09)
		detail(room,Rect2(182+87*j,560,68,60),-4.7+j*.49,.72,-.897,.36,.36)
	box(-4.77,.68,-.21,.064,.69,.055,W)
	box(-4.77,.56,-.21,.24,.27,.08,O)
