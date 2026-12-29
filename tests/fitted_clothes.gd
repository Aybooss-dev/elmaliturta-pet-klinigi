extends SceneTree
func _initialize():
	run.call_deferred()
func run():
	var state=root.get_node("GameState")
	var factory=load("res://scripts/Cozy3DFactory.gd").new()
	var data=load("res://scripts/Parcalar.gd")
	var count=0
	for gender in ["female","male"]:
		state.selected_gender=gender
		state.selected_outfit="casual"
		var sets=data.sets if gender=="female" else data.maleSets
		for preset in sets:
			var stack=[]
			for id in sets[preset]:stack.append([id,0])
			state.set_layers(stack)
			var parent=Node3D.new()
			root.add_child(parent)
			var model=factory.build_detailed_doctor(parent,gender=="female",false)
			var mesh=model.root.get_node("FittedTorso")
			var ar=mesh.mesh.surface_get_arrays(0)
			assert(ar[Mesh.ARRAY_VERTEX].size()>100)
			var v:Vector3=ar[Mesh.ARRAY_VERTEX][49]
			var n:Vector3=ar[Mesh.ARRAY_NORMAL][49]
			if count==0:print("normal test ",v," ",n)
			assert(Vector2(v.x,v.z).dot(Vector2(n.x,n.z))>0)
			assert(model.leg_l.has_node("FittedShoe"))
			assert(mesh.material_override.get_shader_parameter("albedo_tex")!=null)
			parent.free()
			count+=1
	# Verify order-sensitive waist and dress-over-pants combinations.
	state.selected_gender="female"
	state.set_layers([["lady",1],["blue",0],["olive",0]])
	var parent=Node3D.new()
	root.add_child(parent)
	var model=factory.build_detailed_doctor(parent,true,false)
	assert(model.root.has_node("Waistband"))
	assert(model.leg_l.has_node("FittedTrouser"))
	parent.free()
	state.set_layers([["blue",0],["rose",0],["knit",0]])
	parent=Node3D.new()
	root.add_child(parent)
	model=factory.build_detailed_doctor(parent,true,false)
	assert(is_instance_valid(model.skirt))
	assert(model.leg_l.has_node("FittedTrouser"))
	assert(model.arm_l.has_node("FittedSleeve"))
	parent.free()
	state.set_layers([["blue",0],["lady",1]])
	parent=Node3D.new()
	root.add_child(parent)
	model=factory.build_detailed_doctor(parent,true,false)
	assert(not model.root.has_node("Waistband"))
	parent.free()
	print("FITTED PRESETS AND LAYERS PASS ",count)
	quit()
