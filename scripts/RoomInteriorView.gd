extends Control
class_name RoomInteriorView

const Cozy3DFactoryScript = preload("res://scripts/Cozy3DFactory.gd")
const UIIconsScript = preload("res://scripts/UIIcons.gd")

signal back_to_map_requested
signal start_patient_treatment_requested(room_id: String)
signal admit_waiting_to_ward_requested(slot: int)
signal floating_message_requested(msg: String, col: Color)
signal cat_petted_inside

var current_room_id: String = "reception"
var room_patient_label: String = ""
var factory: RefCounted
const Rooms = preload("res://scripts/IllustratedRooms.gd")
var decor := Rooms.new()
var imaging_btn: Button
var show_xray := false
var xray_case := false
var selected_slot := -1
var built_key := ""
var tour_mode := false
var tour_index := -1
func next_room() -> void:
	tour_index = (tour_index + 1) % 5
	enter_room(["reception","exam","ultrasound","xray","ward"][tour_index],"",tour_index==3)


func _imaging_toggle() -> void:
	show_xray = not show_xray
	_rebuild_3d_furniture(current_room_id)
	refresh_room_ui()


var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var world_root: Node3D
var camera_3d: Camera3D
var room_decor_root: Node3D
var dust_root: Node3D
var ward_pets_root: Node3D

var doc_3d: Node3D
var doc_skirt:Node3D
var doc_hair:Array=[]
var cloth_motion:=Vector2.ZERO
var cloth_velocity:=Vector2.ZERO
var doc_leg_l: Node3D
var doc_leg_r: Node3D
var doc_arm_l: Node3D
var doc_arm_r: Node3D
var doc_broom: Node3D
var target_ring_3d: MeshInstance3D

var cat_3d: Node3D
var cat_tail_pivot: Node3D
var cat_paws: Array = []

# UI Elemanları
var header_lbl: Label
var sub_hint_lbl: Label
var upgrade_btn: Button
var station_btn: Button
var ward_box: HBoxContainer
var cam_left_btn: Button
var cam_right_btn: Button

# 3D Hareket ve Dokunmatik (Touch + Mouse) Kamera Değişkenleri
var anim_time: float = 0.0
var cam_yaw: float = 0.0
var pointer_down: bool = false
var pointer_dragged: bool = false
var press_start_pos: Vector2 = Vector2.ZERO
var last_pointer_x: float = 0.0
var right_dragging: bool = false

var doc_pos_3d: Vector3 = Vector3(0.0, 0.0, 1.35)
var doc_target_3d: Vector3 = Vector3(0.0, 0.0, 1.35)
var doc_walk_phase: float = 0.0
var doc_is_walking: bool = false
var doc_sweep_timer: float = 0.0
var pending_action: Callable = Callable()

var cat_pos_3d: Vector3 = Vector3(1.6, 0.0, 1.65)
var cat_target_3d: Vector3 = Vector3(1.6, 0.0, 1.65)
var cat_timer: float = 3.0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var dust_positions: Array[Vector3] = []
var dust_nodes: Array[Node3D] = []

func _ready() -> void:
	rng.randomize()
	clip_contents = true
	factory = Cozy3DFactoryScript.new()
	_build_3d_viewport()
	_build_overlay_ui()

func _build_3d_viewport() -> void:
	viewport_container = SubViewportContainer.new()
	viewport_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.gui_input.connect(_on_viewport_gui_input)
	add_child(viewport_container)

	sub_viewport = SubViewport.new()
	sub_viewport.own_world_3d = true
	sub_viewport.size_changed.connect(_update_camera_transform)
	sub_viewport.msaa_3d = Viewport.MSAA_4X
	sub_viewport.handle_input_locally = false
	viewport_container.add_child(sub_viewport)

	world_root = Node3D.new()
	sub_viewport.add_child(world_root)

	# Sıfır ışık patlamalı ortam (Işıklandırma doğrudan Cozy3DFactory Diorama Shader içindedir!)
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#d8cbb5")
	env_node.environment = env
	world_root.add_child(env_node)

	# Yakın, Sıcak ve Doygun Diorama Kamera Açısı
	camera_3d = Camera3D.new()
	camera_3d.fov = 38.5
	world_root.add_child(camera_3d)
	_update_camera_transform()

	room_decor_root = Node3D.new()
	world_root.add_child(room_decor_root)

	ward_pets_root = Node3D.new()
	world_root.add_child(ward_pets_root)

	dust_root = Node3D.new()
	world_root.add_child(dust_root)

	target_ring_3d = factory.call("add_torus", world_root, 0.24, 0.30, Vector3(0.0, 0.03, 1.35), Color("#e6b432"))
	target_ring_3d.visible = false

	_rebuild_3d_doctor()
	_rebuild_3d_cat()

func _update_camera_transform() -> void:
	if camera_3d == null:
		return
	if current_room_id != "lab":
		var aspect := float(sub_viewport.size.x) / maxf(sub_viewport.size.y,1.0)
		camera_3d.fov = 36.0
		var distance := (12.4 if current_room_id == "ward" else (10.4 if show_xray else 11.55)) * clampf(1.33/maxf(aspect,.1),1.0,3.0)
		var focus := Vector3(0,1.86,-.75)
		camera_3d.position = focus + Vector3(sin(cam_yaw)*distance, distance*.285,cos(cam_yaw)*distance)
		camera_3d.look_at(focus)
		return
	camera_3d.fov = 38.5
	var radius: float = 6.65
	var cam_x: float = sin(cam_yaw) * radius * 0.56
	var cam_z: float = cos(cam_yaw) * radius
	camera_3d.position = Vector3(cam_x, 4.18, cam_z)
	camera_3d.look_at(Vector3(0.0, 0.96, -0.45), Vector3.UP)

func _rebuild_3d_doctor() -> void:
	if doc_3d != null:
		doc_3d.queue_free()
	var is_female: bool = (GameState.selected_gender == "female")
	var is_scrubs: bool = (GameState.selected_outfit == "scrubs")
	var parts: Dictionary = factory.call("build_detailed_doctor", world_root, is_female, is_scrubs)
	doc_3d = parts["root"]
	doc_leg_l = parts["leg_l"]
	doc_leg_r = parts["leg_r"]
	doc_arm_l = parts["arm_l"]
	doc_arm_r = parts["arm_r"]
	doc_broom = parts["broom"]
	doc_skirt=parts.get("skirt")
	doc_hair=parts.get("hair",[])
	cloth_motion=Vector2.ZERO
	cloth_velocity=Vector2.ZERO

func _rebuild_3d_cat() -> void:
	if cat_3d != null:
		cat_3d.queue_free()
	var cparts: Dictionary = factory.call("build_detailed_cat", world_root)
	cat_3d = cparts["root"]
	cat_tail_pivot = cparts["tail"]
	cat_paws = cparts["paws"]

func _rebuild_3d_furniture(room_id: String) -> void:
	var visual := "xray" if show_xray else room_id
	var key := visual + "|" + room_patient_label
	if key == built_key:
		return
	built_key = key
	_update_camera_transform()
	decor.targets.clear()
	for ch: Node in room_decor_root.get_children():
		ch.queue_free()
	if room_id == "lab":
		factory.call("build_themed_room", room_decor_root, room_id, room_patient_label)
	else:
		decor.build(factory,room_decor_root,visual,room_patient_label)
	_rebuild_3d_ward_pets()

func _rebuild_3d_ward_pets() -> void:
	for ch: Node in ward_pets_root.get_children():
		ch.queue_free()
	if tour_mode or current_room_id != "ward":
		return
	var r: Dictionary = GameState.rooms["ward"]
	if not bool(r["cleaned"]):
		return

	var bed_xs = Rooms.SLOTS
	for i: int in range(GameState.ward_beds.size()):
		var b: Dictionary = GameState.ward_beds[i]
		if bool(b["occupied"]):
			var ready_dis: bool = (float(b["recovery"]) >= 100.0)
			var blanket_col: Color = Color("#4d8c3c") if ready_dis else Color("#c25240")
			var y := .33 if i<3 else (1.77 if i<6 else 1.30)
			var pet: Node3D = factory.call("build_patient_pet_3d", ward_pets_root, String(b["pet"]), Vector3(bed_xs[i],y,-2.23), true, blanket_col)
			pet.scale = Vector3.ONE * .78

func _spawn_3d_dust_clusters() -> void:
	for ch: Node in dust_root.get_children():
		ch.queue_free()
	dust_positions.clear()
	dust_nodes.clear()

	var pts: Array[Vector3] = [
		Vector3(-2.2, 0.0, 1.14),
		Vector3(0.0, 0.0, 0.78),
		Vector3(2.06, 0.0, 0.93),
		Vector3(-1.3, 0.0, 1.75),
		Vector3(1.4, 0.0, 1.85)
	]
	for p: Vector3 in pts:
		dust_positions.append(p)
		var cluster: Node3D = Node3D.new()
		cluster.position = p
		dust_root.add_child(cluster)
		factory.call("add_blob_shadow", cluster, 0.44, 0.40, Vector3(0.0, 0.012, 0.0))
		factory.call("add_sphere", cluster, 0.24, Vector3(0.0, 0.15, 0.0), Color("#7d6c5a"), Vector3(1.2, 0.8, 1.1), 0.009)
		factory.call("add_sphere", cluster, 0.18, Vector3(-0.20, 0.11, 0.08), Color("#917f6b"), Vector3.ONE, 0.008)
		factory.call("add_sphere", cluster, 0.17, Vector3(0.19, 0.11, -0.06), Color("#6e5e4d"), Vector3.ONE, 0.008)
		factory.call("add_torus", cluster, 0.34, 0.40, Vector3(0.0, 0.025, 0.0), Color("#e6b432"))
		dust_nodes.append(cluster)

func _build_overlay_ui() -> void:
	var top_strip: PanelContainer = PanelContainer.new()
	top_strip.anchor_left = 0.015
	top_strip.anchor_top = 0.018
	top_strip.anchor_right = 0.985
	top_strip.anchor_bottom = 0.115
	top_strip.add_theme_stylebox_override("panel", _make_style(Color(0.97, 0.93, 0.85, 0.95), Color("#6e472b"), 3, 14))
	add_child(top_strip)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 10)
	top_strip.add_child(top_hb)

	var back_btn: Button = _make_btn("« Haritaya Dön", Color("#7b5a3e"), Color("#4b3522"), 15, "door")
	back_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		emit_signal("back_to_map_requested")
	)
	top_hb.add_child(back_btn)

	header_lbl = Label.new()
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	header_lbl.add_theme_font_size_override("font_size", 17)
	header_lbl.add_theme_color_override("font_color", Color("#8e2c21"))
	top_hb.add_child(header_lbl)

	upgrade_btn = _make_btn("Geliştir", Color("#5f783d"), Color("#3c4e24"), 14, "coin")
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	top_hb.add_child(upgrade_btn)

	# Mobil ve Masaüstü Uyumlu Dokunmatik 3D Kamera Döndürme Butonları (WebGL uyumlu « » sembolleri!)
	cam_left_btn = _make_btn("«", Color(0.36, 0.26, 0.18, 0.88), Color("#3b2617"), 20)
	cam_left_btn.anchor_left = 0.02
	cam_left_btn.anchor_top = 0.78
	cam_left_btn.anchor_right = 0.10
	cam_left_btn.anchor_bottom = 0.88
	add_child(cam_left_btn)

	cam_right_btn = _make_btn("»", Color(0.36, 0.26, 0.18, 0.88), Color("#3b2617"), 20)
	cam_right_btn.anchor_left = 0.90
	cam_right_btn.anchor_top = 0.78
	cam_right_btn.anchor_right = 0.98
	cam_right_btn.anchor_bottom = 0.88
	add_child(cam_right_btn)

	var hint_panel: PanelContainer = PanelContainer.new()
	hint_panel.anchor_left = 0.04
	hint_panel.anchor_top = 0.905
	hint_panel.anchor_right = 0.96
	hint_panel.anchor_bottom = 0.985
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.add_theme_stylebox_override("panel", _make_style(Color(0.98, 0.94, 0.86, 0.93), Color("#8c6747"), 2, 12))
	add_child(hint_panel)

	sub_hint_lbl = Label.new()
	sub_hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sub_hint_lbl.add_theme_font_size_override("font_size", 13)
	sub_hint_lbl.add_theme_color_override("font_color", Color("#4a311e"))
	hint_panel.add_child(sub_hint_lbl)

	station_btn = _make_btn("Masaya Yürü ve Tedaviye Başla", Color("#9e3528"), Color("#611c14"), 15, "cross")
	station_btn.anchor_left = 0.20
	station_btn.anchor_top = 0.13
	station_btn.anchor_right = 0.80
	station_btn.anchor_bottom = 0.21
	station_btn.visible = false
	station_btn.pressed.connect(_on_station_pressed)
	add_child(station_btn)

	ward_box = HBoxContainer.new()
	ward_box.anchor_left = 0.31
	ward_box.anchor_top = 0.676
	ward_box.anchor_right = 0.69
	ward_box.anchor_bottom = 0.89
	ward_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ward_box.add_theme_constant_override("separation", 10)
	ward_box.visible = false
	add_child(ward_box)
	imaging_btn = _make_btn("Röntgen",Color("#657748"),Color("#3d492e"),14)
	imaging_btn.pressed.connect(_imaging_toggle)
	top_hb.add_child(imaging_btn)
	var portrait_btn=_make_btn("Kombin",Color("#8e3126"),Color("#592b20"),14)
	portrait_btn.pressed.connect(_show_current_portrait)
	top_hb.add_child(portrait_btn)
	if tour_mode:
		back_btn.text = "Turu bitir"
		var next_btn := _make_btn("Sonraki oda",Color("#6b7f46"),Color("#45542b"),16)
		next_btn.pressed.connect(next_room)
		top_hb.add_child(next_btn)

func enter_room(room_id: String, waiting_for_room_pet: String = "", is_xray: bool = false) -> void:
	selected_slot = -1
	is_xray=room_id=="xray" or is_xray
	_rebuild_3d_cat()
	xray_case = is_xray
	show_xray = is_xray
	target_ring_3d.visible = false
	current_room_id = room_id
	room_patient_label = waiting_for_room_pet
	cam_yaw = 0.0
	_update_camera_transform()

	_rebuild_3d_doctor()
	doc_pos_3d = Vector3(-1.92 if room_id == "reception" else -2.3, 0.0, 1.42)
	doc_target_3d = doc_pos_3d
	doc_3d.position = doc_pos_3d
	doc_3d.rotation.y = 0.0

	cat_pos_3d = Vector3(1.65, 0.0, 1.65)
	cat_target_3d = cat_pos_3d
	cat_3d.position = cat_pos_3d
	cat_3d.rotation.y = -0.35
	pending_action = Callable()

	var r: Dictionary = GameState.rooms[room_id]
	if not tour_mode and not bool(r["cleaned"]):
		_spawn_3d_dust_clusters()
	else:
		for ch: Node in dust_root.get_children():
			ch.queue_free()
		dust_positions.clear()
		dust_nodes.clear()

	_rebuild_3d_furniture(room_id)
	refresh_room_ui()

func set_room_patient_label(pet_lbl: String, is_xray: bool = false) -> void:
	is_xray=current_room_id=="xray" or is_xray
	if pet_lbl == room_patient_label and is_xray == xray_case:
		refresh_room_ui()
		return
	show_xray = is_xray
	xray_case = is_xray
	room_patient_label = pet_lbl
	_rebuild_3d_furniture(current_room_id)
	refresh_room_ui()

func refresh_room_ui() -> void:
	if not GameState.rooms.has(current_room_id):
		return
	var r: Dictionary = GameState.rooms[current_room_id]
	var is_cleaned: bool = bool(r["cleaned"])
	var lvl: int = int(r["level"])

	header_lbl.text = "%s · %s (Sv.%d)" % [("Tekniker" if GameState.selected_gender=="male" else "Hekim"),String(r["name"]), lvl]
	imaging_btn.visible = false
	imaging_btn.text = "Ultrason" if show_xray else "Röntgen"
	if show_xray:
		header_lbl.text = "Röntgen"
	if doc_broom != null:
		doc_broom.visible = not is_cleaned

	if tour_mode:
		doc_broom.visible = false
		header_lbl.text = "%d / 5    %s" % [tour_index+1, "Röntgen" if show_xray else r["name"]]
		upgrade_btn.hide()
		imaging_btn.hide()
		station_btn.hide()
		ward_box.hide()
		sub_hint_lbl.text = "Zemine dokunarak yürü  •  Odayı çevirmek için kaydır"
		return
	if not is_cleaned:
		upgrade_btn.visible = false
		station_btn.visible = false
		ward_box.visible = false
		sub_hint_lbl.text = "Oda Tozlu! Zemindeki toz kümelerine dokunarak süpür (Kalan: %d) • Ekranı kaydırarak veya « » ile kamerayı çevir" % dust_positions.size()
	else:
		upgrade_btn.visible = true
		if lvl >= 5:
			upgrade_btn.text = "Maks. Sv."
			upgrade_btn.disabled = true
		else:
			var up_cost: int = int(r["upgrade_cost"])
			upgrade_btn.text = "+ Geliştir (%d)" % up_cost
			upgrade_btn.disabled = (GameState.coins < up_cost)

		if current_room_id == "ward":
			station_btn.visible = false
			ward_box.visible = selected_slot >= 0
			_rebuild_ward_beds_ui()
			_rebuild_3d_ward_pets()
			sub_hint_lbl.text = "Kafese veya yoğun bakım ünitesine dokun • Paneli kapatmak için zemine dokun"
		else:
			ward_box.visible = false
			if room_patient_label != "" and current_room_id != "reception":
				station_btn.visible = true
				station_btn.text = "%s — Masaya Yürü & Tedaviye Başla" % room_patient_label
			else:
				station_btn.visible = false
			sub_hint_lbl.text = "Zemine dokunarak 3D odada yürü • Kaydırarak veya « » ile kamerayı çevir • Kedin %s'ya dokunarak sev!" % GameState.cat_name

func _rebuild_ward_beds_ui() -> void:
	for ch: Node in ward_box.get_children():
		ch.queue_free()

	var bed_xs = Rooms.SLOTS
	if selected_slot < 0:
		return
	for i: int in [selected_slot]:
		var b: Dictionary = GameState.ward_beds[i]
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_style(Color(0.99, 0.96, 0.89, 0.92), Color("#785233"), 2, 12))
		ward_box.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var bed_title: Label = Label.new()
		bed_title.text = ("Kafes %d" % (i+1)) if i<6 else ("Yoğun bakım %d" % (i-5))
		bed_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bed_title.add_theme_font_size_override("font_size", 14)
		bed_title.add_theme_color_override("font_color", Color("#7b4b2a"))
		vb.add_child(bed_title)

		var bx: float = bed_xs[i]

		if not bool(b["occupied"]):
			var empty_l: Label = Label.new()
			empty_l.text = "Boş ve steril."
			empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
			empty_l.add_theme_font_size_override("font_size", 12)
			empty_l.add_theme_color_override("font_color", Color("#6c5846"))
			vb.add_child(empty_l)

			var admit_btn: Button = _make_btn("+ Hasta Yatır", Color("#6b7f46"), Color("#45542b"), 13, "bed")
			admit_btn.pressed.connect(func() -> void:
				_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void:
					emit_signal("admit_waiting_to_ward_requested", i)
				)
			)
			vb.add_child(admit_btn)
		else:
			var pet_l: Label = Label.new()
			pet_l.text = String(b["pet"])
			pet_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pet_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			pet_l.add_theme_font_size_override("font_size", 14)
			pet_l.add_theme_color_override("font_color", Color("#962f23"))
			vb.add_child(pet_l)

			var bar: ProgressBar = ProgressBar.new()
			bar.min_value = 0.0
			bar.max_value = 100.0
			bar.value = float(b["recovery"])
			bar.custom_minimum_size = Vector2(0.0, 15.0)
			vb.add_child(bar)

			var idx: int = i
			var rec: float = float(b["recovery"])
			var need: String = String(b["need"])

			if rec >= 100.0:
				var dis_btn: Button = _make_btn("Taburcu Et", Color("#4d7c32"), Color("#2e4d1c"), 13, "check")
				dis_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _discharge_bed(idx))
				)
				vb.add_child(dis_btn)
			elif need != "":
				var need_txt: String = "Mama Ver (+%38)"
				if need == "serum":
					need_txt = "Serum Kontrol (+%38)"
				elif need == "love":
					need_txt = "Başını Okşa (+%38)"
				var care_btn: Button = _make_btn(need_txt, Color("#b85d28"), Color("#753714"), 12, "paw")
				care_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _care_bed(idx))
				)
				vb.add_child(care_btn)
			else:
				var rest_btn: Button = _make_btn("Kontrol Et", Color("#7b624b"), Color("#4f3d2d"), 12)
				rest_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _care_bed(idx))
				)
				vb.add_child(rest_btn)

func _care_bed(idx: int) -> void:
	if GameState.care_ward_bed(idx):
		SoundManager.play_heal_tick(1.1)
		emit_signal("floating_message_requested", "+ Yatak %d bakımı yapıldı, iyileşme hızlandı!" % (idx + 1), Color("#4e7a27"))
		refresh_room_ui()

func _discharge_bed(idx: int) -> void:
	var res: Dictionary = GameState.discharge_ward_bed(idx)
	if not res.is_empty():
		SoundManager.play_coin()
		emit_signal("floating_message_requested", "+ %s sağlıkla taburcu oldu! (+%d Altın  +%d İtibar)" % [String(res["pet"]), int(res["gold"]), int(res["rep"])], Color("#4e7a27"))
		refresh_room_ui()

func _on_upgrade_pressed() -> void:
	if GameState.upgrade_room(current_room_id):
		SoundManager.play_unlock()
		emit_signal("floating_message_requested", "+ Oda ekipmanları geliştirildi! (+5 İtibar)", Color("#4d7a2b"))
		refresh_room_ui()

func _on_station_pressed() -> void:
	SoundManager.play_click()
	_walk_doctor_3d_to(Vector3(0.1, 0.0, 0.45), func() -> void:
		emit_signal("start_patient_treatment_requested", current_room_id)
	)

func _walk_doctor_3d_to(pt: Vector3, on_arrive: Callable = Callable()) -> void:
	doc_target_3d = _floor_limit(pt)
	pending_action = on_arrive
	target_ring_3d.position = Vector3(doc_target_3d.x, 0.03, doc_target_3d.z)
	target_ring_3d.visible = true

func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta

	var rot_dir: float = 0.0
	if Input.is_physical_key_pressed(KEY_Q) or (cam_left_btn != null and cam_left_btn.button_pressed):
		rot_dir -= 1.0
	if Input.is_physical_key_pressed(KEY_E) or (cam_right_btn != null and cam_right_btn.button_pressed):
		rot_dir += 1.0
	if absf(rot_dir) > 0.01:
		cam_yaw = clampf(cam_yaw + rot_dir * 0.95 * delta, -0.54, 0.54)
		_update_camera_transform()

	if doc_sweep_timer > 0.0:
		doc_sweep_timer = maxf(0.0, doc_sweep_timer - delta)
		if doc_arm_r != null:
			doc_arm_r.rotation_degrees.z = sin(anim_time * 24.0) * 28.0

	var key_dir: Vector3 = Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		key_dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		key_dir.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		key_dir.z -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		key_dir.z += 1.0

	if key_dir.length_squared() > 0.01:
		key_dir = key_dir.normalized()
		doc_pos_3d.x = clampf(doc_pos_3d.x + key_dir.x * 3.1 * delta, -3.25, 3.25)
		doc_pos_3d.z = clampf(doc_pos_3d.z + key_dir.z * 3.1 * delta, -0.7, 2.5)
		doc_pos_3d = _floor_limit(doc_pos_3d)
		pending_action = Callable()
		doc_target_3d = doc_pos_3d
		target_ring_3d.visible = false
		doc_3d.rotation.y = atan2(key_dir.x, key_dir.z)
		doc_is_walking = true
		doc_walk_phase += delta * 11.5
		_check_3d_dust_sweep()
	else:
		var diff: Vector3 = doc_target_3d - doc_pos_3d
		var dist: float = diff.length()
		if dist > 0.06:
			doc_is_walking = true
			var dir_n: Vector3 = diff / dist
			doc_3d.rotation.y = atan2(dir_n.x, dir_n.z)
			var step_d: float = 3.2 * delta
			if dist <= step_d:
				doc_pos_3d = doc_target_3d
			else:
				doc_pos_3d += dir_n * step_d
			doc_walk_phase += delta * 11.5
			_check_3d_dust_sweep()
		else:
			doc_is_walking = false
			target_ring_3d.visible = false
			if pending_action.is_valid():
				var act: Callable = pending_action
				pending_action = Callable()
				act.call()

	var bob: float = absf(sin(doc_walk_phase)) * 0.055 if doc_is_walking else sin(anim_time * 2.2) * 0.012
	doc_3d.position = Vector3(doc_pos_3d.x, bob, doc_pos_3d.z)
	var swing_deg: float = sin(doc_walk_phase) * 30.0 if doc_is_walking else 0.0
	if doc_leg_l != null and doc_leg_r != null:
		doc_leg_l.rotation_degrees.x = swing_deg
		doc_leg_r.rotation_degrees.x = -swing_deg
	if doc_arm_l != null and doc_arm_r != null and doc_sweep_timer <= 0.0:
		doc_arm_l.rotation_degrees.x = -swing_deg * 0.75
		doc_arm_r.rotation_degrees.x = swing_deg * 0.75
		doc_arm_r.rotation_degrees.z = 0.0

	# Damped spring rig: fabric and curls lag behind walking and sweeping.
	var cloth_target=Vector2(swing_deg*.12, sin(anim_time*2.0)*1.5)
	if doc_sweep_timer>0.0:cloth_target.x+=4.0
	var step=minf(delta,.05)
	cloth_velocity+=(cloth_target-cloth_motion)*38.0*step
	cloth_velocity*=exp(-7.0*step)
	cloth_motion+=cloth_velocity*step
	if is_instance_valid(doc_skirt):
		doc_skirt.rotation_degrees=Vector3(cloth_motion.x*.65,0,cloth_motion.y)
	for i in doc_hair.size():
		if is_instance_valid(doc_hair[i]):
			doc_hair[i].rotation_degrees=Vector3(-cloth_motion.x,0,cloth_motion.y*(1.0 if i==0 else -1.0))
	if cat_tail_pivot != null:
		cat_tail_pivot.rotation_degrees.y = sin(anim_time * 5.2) * 26.0
	var cdiff: Vector3 = cat_target_3d - cat_pos_3d
	if cdiff.length() > 0.08:
		var cdir: Vector3 = cdiff.normalized()
		cat_3d.rotation.y = atan2(cdir.x, cdir.z)
		cat_pos_3d += cdir * minf(cdiff.length(), 1.55 * delta)
		cat_3d.position = Vector3(cat_pos_3d.x, absf(sin(anim_time * 13.0)) * 0.035, cat_pos_3d.z)
		var paw_sw: float = sin(anim_time * 15.0) * 26.0
		if cat_paws.size() >= 4:
			(cat_paws[0] as Node3D).rotation_degrees.x = paw_sw
			(cat_paws[1] as Node3D).rotation_degrees.x = -paw_sw
			(cat_paws[2] as Node3D).rotation_degrees.x = -paw_sw
			(cat_paws[3] as Node3D).rotation_degrees.x = paw_sw
	else:
		cat_3d.position = cat_pos_3d
		for pw: Variant in cat_paws:
			(pw as Node3D).rotation_degrees.x = 0.0
		cat_timer -= delta
		if cat_timer <= 0.0:
			cat_target_3d = Vector3(rng.randf_range(-2.7, 2.7), 0.0, rng.randf_range(1.04, 2.3))
			cat_timer = rng.randf_range(4.0, 8.0)

	if current_room_id == "ward" and ward_box.visible:
		_sync_ward_progress_bars()

func _sync_ward_progress_bars() -> void:
	var cards: Array[Node] = ward_box.get_children()
	if selected_slot < 0:
		return
	for i: int in range(cards.size()):
		var b: Dictionary = GameState.ward_beds[selected_slot]
		if bool(b["occupied"]):
			var card_vb: Node = cards[i].get_child(0)
			if card_vb.get_child_count() >= 3 and card_vb.get_child(2) is ProgressBar:
				var pb: ProgressBar = card_vb.get_child(2) as ProgressBar
				if pb.value < 100.0 and float(b["recovery"]) >= 100.0:
					refresh_room_ui()
					return
				pb.value = float(b["recovery"])

func _check_3d_dust_sweep() -> void:
	if dust_positions.is_empty():
		return
	for i: int in range(dust_positions.size() - 1, -1, -1):
		if doc_pos_3d.distance_to(dust_positions[i]) <= 0.75:
			_sweep_dust_at(i)

func _sweep_dust_at(idx: int) -> void:
	if idx < 0 or idx >= dust_positions.size():
		return
	dust_positions.remove_at(idx)
	var dnode: Node3D = dust_nodes[idx]
	dust_nodes.remove_at(idx)
	if dnode != null:
		dnode.queue_free()
	doc_sweep_timer = 0.50
	SoundManager.play_sweep()

	if dust_positions.is_empty():
		var r: Dictionary = GameState.rooms[current_room_id]
		var saved_cost: int = int(r["clean_cost"])
		if GameState.coins < saved_cost:
			r["clean_cost"] = 0
		GameState.clean_room(current_room_id)
		r["clean_cost"] = saved_cost
		emit_signal("floating_message_requested", "+ 3D Odayı gezerek tertemiz süpürdün! (+2 İtibar)", Color("#4d7a2b"))
	refresh_room_ui()

# Hem Telefon Dokunmatik (Tap = Yürü, Kaydır = Kamerayı Çevir) Hem Fare Uyumlu Giriş!
func _on_viewport_gui_input(event: InputEvent) -> void:
	if camera_3d == null or viewport_container.size.x <= 10.0:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			right_dragging = mb.pressed
			last_pointer_x = mb.position.x
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				pointer_down = true
				pointer_dragged = false
				press_start_pos = mb.position
				last_pointer_x = mb.position.x
			else:
				if pointer_down and not pointer_dragged:
					_raycast_floor_tap(mb.position)
				pointer_down = false
				pointer_dragged = false
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		if right_dragging:
			var dx_r: float = mm.position.x - last_pointer_x
			last_pointer_x = mm.position.x
			cam_yaw = clampf(cam_yaw - dx_r * 0.0045, -0.54, 0.54)
			_update_camera_transform()
		elif pointer_down:
			if mm.position.distance_to(press_start_pos) > 14.0:
				pointer_dragged = true
			if pointer_dragged:
				var dx_l: float = mm.position.x - last_pointer_x
				cam_yaw = clampf(cam_yaw - dx_l * 0.0045, -0.54, 0.54)
				_update_camera_transform()
			last_pointer_x = mm.position.x

func _floor_limit(pt: Vector3) -> Vector3:
	var low := .48
	var edge := 3.1
	match current_room_id:
		"lab": low = -.7
		"ultrasound": low = 1.02 if not show_xray else .48
		"reception": edge = 2.32
		"ward":
			edge = 3.8
			low = -.53
	return Vector3(clampf(pt.x,-edge,edge),0,clampf(pt.z,low,2.5))

func _raycast_floor_tap(local_pos: Vector2) -> void:
	var vp_scale_x: float = float(sub_viewport.size.x) / maxf(viewport_container.size.x, 1.0)
	var vp_scale_y: float = float(sub_viewport.size.y) / maxf(viewport_container.size.y, 1.0)
	var vp_pt: Vector2 = Vector2(local_pos.x * vp_scale_x, local_pos.y * vp_scale_y)
	var ray_origin: Vector3 = camera_3d.project_ray_origin(vp_pt)
	var ray_dir: Vector3 = camera_3d.project_ray_normal(vp_pt)
	var nearest := INF
	var action: Variant = null
	for obj in decor.targets:
		var bounds: AABB = obj.bounds
		var point: Variant = bounds.intersects_ray(ray_origin,ray_dir)
		if point != null and ray_origin.distance_to(point) < nearest:
			nearest = ray_origin.distance_to(point)
			action = obj.id
	if action is String and action == "exit":
		emit_signal("back_to_map_requested")
		return
	if not tour_mode and bool(GameState.rooms[current_room_id]["cleaned"]):
		if action is int:
			selected_slot = int(action)
			refresh_room_ui()
			return
		if action is String and action == "treat" and station_btn.visible:
			_on_station_pressed()
			return
		if action is String and action == "desk":
			_walk_doctor_3d_to(Vector3(0,0,.6))
			return
		if action is String and action == "cat":
			cat_target_3d = Vector3(2.32,0,1.06)
			return
		if current_room_id == "ward":
			selected_slot = -1
			ward_box.visible = false
	if absf(ray_dir.y) > 0.001:
		var t: float = -ray_origin.y / ray_dir.y
		if t > 0.0:
			var hit_3d: Vector3 = ray_origin + ray_dir * t
			if hit_3d.distance_to(cat_pos_3d) <= 0.72:
				emit_signal("cat_petted_inside")
				return
			_walk_doctor_3d_to(hit_3d)

func _make_style(bg_col: Color, border_col: Color, bw: int, rad: int) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(bw)
	st.set_corner_radius_all(rad)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	return st

func _make_btn(txt: String, bg_col: Color, border_col: Color, fsize: int, icon_name: String = "") -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	if icon_name != "":
		btn.icon = UIIconsScript.get_icon(icon_name, 18)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color("#fff9ee"))

	var normal: StyleBoxFlat = _make_style(bg_col, border_col, 2, 11)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.14)
	var dis: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	dis.bg_color = Color(0.55, 0.50, 0.44, 0.75)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("disabled", dis)
	return btn


func _show_current_portrait():
	var dialog=AcceptDialog.new()
	dialog.title=GameState.doctor_name
	dialog.ok_button_text="Kapat"
	var pic=TextureRect.new()
	pic.custom_minimum_size=Vector2(270,540)
	pic.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if GameState.custom_look():
		pic.texture=GameState.look
	else:
		var atlas=AtlasTexture.new()
		atlas.atlas=GameState.load_art_texture("res://assets/images/char_select_%s.jpg"%GameState.selected_outfit)
		atlas.region=Rect2(833 if GameState.selected_gender=="male" else 250,234,370,655)
		pic.texture=atlas
	dialog.add_child(pic)
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered()
