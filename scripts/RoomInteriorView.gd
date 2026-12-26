extends Control
class_name RoomInteriorView

const Cozy3DFactoryScript = preload("res://scripts/Cozy3DFactory.gd")

signal back_to_map_requested
signal start_patient_treatment_requested(room_id: String)
signal admit_waiting_to_ward_requested
signal floating_message_requested(msg: String, col: Color)
signal cat_petted_inside

var current_room_id: String = "reception"
var room_patient_label: String = ""
var factory: RefCounted

var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var world_root: Node3D
var camera_3d: Camera3D
var room_decor_root: Node3D
var dust_root: Node3D
var ward_pets_root: Node3D

# Detaylı 3D Karakter Düğümleri
var doc_3d: Node3D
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

# 3D Hareket ve Kamera Değişkenleri
var anim_time: float = 0.0
var cam_yaw: float = 0.0
var right_dragging: bool = false
var last_mouse_x: float = 0.0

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

# 3D Toz Yumakları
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
	sub_viewport.msaa_3d = Viewport.MSAA_4X
	sub_viewport.handle_input_locally = false
	viewport_container.add_child(sub_viewport)

	world_root = Node3D.new()
	sub_viewport.add_child(world_root)

	# Dengeli, Sıcak Hikaye Kitabı 3D Işıklandırması
	var env_node: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#c8dfe8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#f6e7cf")
	env.ambient_light_energy = 0.54
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env_node.environment = env
	world_root.add_child(env_node)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color("#ffefd2")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	world_root.add_child(sun)

	var warm_fill: OmniLight3D = OmniLight3D.new()
	warm_fill.position = Vector3(0.0, 3.1, 1.1)
	warm_fill.light_color = Color("#ffe4ba")
	warm_fill.light_energy = 0.42
	warm_fill.omni_range = 13.0
	world_root.add_child(warm_fill)

	camera_3d = Camera3D.new()
	camera_3d.fov = 43.0
	world_root.add_child(camera_3d)
	_update_camera_transform()

	factory.call("build_clinic_room_shell", world_root)

	room_decor_root = Node3D.new()
	world_root.add_child(room_decor_root)

	ward_pets_root = Node3D.new()
	world_root.add_child(ward_pets_root)

	dust_root = Node3D.new()
	world_root.add_child(dust_root)

	target_ring_3d = factory.call("add_torus", world_root, 0.24, 0.30, Vector3(0.0, 0.03, 1.35), Color("#f4c542"))
	target_ring_3d.visible = false

	_rebuild_3d_doctor()
	_rebuild_3d_cat()

func _update_camera_transform() -> void:
	if camera_3d == null:
		return
	var radius: float = 7.25
	var cam_x: float = sin(cam_yaw) * radius * 0.56
	var cam_z: float = cos(cam_yaw) * radius
	camera_3d.position = Vector3(cam_x, 4.55, cam_z)
	camera_3d.look_at(Vector3(0.0, 0.92, -0.45), Vector3.UP)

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

func _rebuild_3d_cat() -> void:
	if cat_3d != null:
		cat_3d.queue_free()
	var cparts: Dictionary = factory.call("build_detailed_cat", world_root)
	cat_3d = cparts["root"]
	cat_tail_pivot = cparts["tail"]
	cat_paws = cparts["paws"]

func _rebuild_3d_furniture(room_id: String) -> void:
	for ch: Node in room_decor_root.get_children():
		ch.queue_free()
	factory.call("build_room_furniture", room_decor_root, room_id, room_patient_label)
	_rebuild_3d_ward_pets()

func _rebuild_3d_ward_pets() -> void:
	for ch: Node in ward_pets_root.get_children():
		ch.queue_free()
	if current_room_id != "ward":
		return
	var r: Dictionary = GameState.rooms["ward"]
	if not bool(r["cleaned"]):
		return

	var bed_xs: Array[float] = [-2.35, 0.0, 2.35]
	for i: int in range(mini(3, GameState.ward_beds.size())):
		var b: Dictionary = GameState.ward_beds[i]
		if bool(b["occupied"]):
			var ready_dis: bool = (float(b["recovery"]) >= 100.0)
			var blanket_col: Color = Color("#589446") if ready_dis else Color("#c96450")
			factory.call("build_patient_pet_3d", ward_pets_root, String(b["pet"]), Vector3(bed_xs[i], 0.52, -1.02), true, blanket_col)

func _spawn_3d_dust_clusters() -> void:
	for ch: Node in dust_root.get_children():
		ch.queue_free()
	dust_positions.clear()
	dust_nodes.clear()

	var pts: Array[Vector3] = [
		Vector3(-2.3, 0.0, 0.5),
		Vector3(0.0, 0.0, 0.25),
		Vector3(2.2, 0.0, 0.6),
		Vector3(-1.3, 0.0, 1.8),
		Vector3(1.5, 0.0, 1.9)
	]
	for p: Vector3 in pts:
		dust_positions.append(p)
		var cluster: Node3D = Node3D.new()
		cluster.position = p
		dust_root.add_child(cluster)
		factory.call("add_sphere", cluster, 0.24, Vector3(0.0, 0.14, 0.0), Color("#8c7c6a"), Vector3(1.2, 0.8, 1.1), 0.008)
		factory.call("add_sphere", cluster, 0.18, Vector3(-0.20, 0.10, 0.08), Color("#a1917d"), Vector3.ONE, 0.007)
		factory.call("add_sphere", cluster, 0.17, Vector3(0.19, 0.10, -0.06), Color("#7d6e5d"), Vector3.ONE, 0.007)
		factory.call("add_torus", cluster, 0.34, 0.40, Vector3(0.0, 0.02, 0.0), Color("#ffd56b"))
		dust_nodes.append(cluster)

func _build_overlay_ui() -> void:
	var top_strip: PanelContainer = PanelContainer.new()
	top_strip.anchor_left = 0.015
	top_strip.anchor_top = 0.018
	top_strip.anchor_right = 0.985
	top_strip.anchor_bottom = 0.11
	top_strip.add_theme_stylebox_override("panel", _make_style(Color(0.97, 0.93, 0.85, 0.94), Color("#6e472b"), 3, 14))
	add_child(top_strip)

	var top_hb: HBoxContainer = HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 12)
	top_strip.add_child(top_hb)

	var back_btn: Button = _make_btn("🗺️ Genel Krokiye Dön", Color("#7b5a3e"), Color("#4b3522"), 15)
	back_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		emit_signal("back_to_map_requested")
	)
	top_hb.add_child(back_btn)

	header_lbl = Label.new()
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header_lbl.add_theme_font_size_override("font_size", 18)
	header_lbl.add_theme_color_override("font_color", Color("#8e2c21"))
	top_hb.add_child(header_lbl)

	upgrade_btn = _make_btn("⬆️ Geliştir", Color("#5f783d"), Color("#3c4e24"), 14)
	upgrade_btn.pressed.connect(_on_upgrade_pressed)
	top_hb.add_child(upgrade_btn)

	var hint_panel: PanelContainer = PanelContainer.new()
	hint_panel.anchor_left = 0.04
	hint_panel.anchor_top = 0.91
	hint_panel.anchor_right = 0.96
	hint_panel.anchor_bottom = 0.984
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

	station_btn = _make_btn("🩺 Muayene Masasında Tedavi Et", Color("#9e3528"), Color("#611c14"), 16)
	station_btn.anchor_left = 0.26
	station_btn.anchor_top = 0.128
	station_btn.anchor_right = 0.74
	station_btn.anchor_bottom = 0.202
	station_btn.visible = false
	station_btn.pressed.connect(_on_station_pressed)
	add_child(station_btn)

	ward_box = HBoxContainer.new()
	ward_box.anchor_left = 0.025
	ward_box.anchor_top = 0.12
	ward_box.anchor_right = 0.975
	ward_box.anchor_bottom = 0.36
	ward_box.alignment = BoxContainer.ALIGNMENT_CENTER
	ward_box.add_theme_constant_override("separation", 12)
	ward_box.visible = false
	add_child(ward_box)

func enter_room(room_id: String, waiting_for_room_pet: String = "") -> void:
	current_room_id = room_id
	room_patient_label = waiting_for_room_pet
	cam_yaw = 0.0
	_update_camera_transform()

	_rebuild_3d_doctor()
	doc_pos_3d = Vector3(-0.2, 0.0, 1.45)
	doc_target_3d = doc_pos_3d
	doc_3d.position = doc_pos_3d
	doc_3d.rotation.y = 0.0

	cat_pos_3d = Vector3(1.65, 0.0, 1.65)
	cat_target_3d = cat_pos_3d
	cat_3d.position = cat_pos_3d
	cat_3d.rotation.y = -0.35
	pending_action = Callable()

	var r: Dictionary = GameState.rooms[room_id]
	if not bool(r["cleaned"]):
		_spawn_3d_dust_clusters()
	else:
		for ch: Node in dust_root.get_children():
			ch.queue_free()
		dust_positions.clear()
		dust_nodes.clear()

	_rebuild_3d_furniture(room_id)
	refresh_room_ui()

func set_room_patient_label(pet_lbl: String) -> void:
	room_patient_label = pet_lbl
	_rebuild_3d_furniture(current_room_id)
	refresh_room_ui()

func refresh_room_ui() -> void:
	if not GameState.rooms.has(current_room_id):
		return
	var r: Dictionary = GameState.rooms[current_room_id]
	var is_cleaned: bool = bool(r["cleaned"])
	var lvl: int = int(r["level"])

	header_lbl.text = "🚪 3D Oda İçi: %s  (Seviye %d)" % [String(r["name"]), lvl]
	if doc_broom != null:
		doc_broom.visible = not is_cleaned

	if not is_cleaned:
		upgrade_btn.visible = false
		station_btn.visible = false
		ward_box.visible = false
		sub_hint_lbl.text = "🧹 Oda Tozlu! 3D zemindeki toz kümelerine tıkla (veya W-A-S-D ile yürü) ve süpür! (Kalan: %d)  |  Q/E veya Sağ Tık: Kamera" % dust_positions.size()
	else:
		upgrade_btn.visible = true
		if lvl >= 5:
			upgrade_btn.text = "🌟 Maks. Seviye"
			upgrade_btn.disabled = true
		else:
			var up_cost: int = int(r["upgrade_cost"])
			upgrade_btn.text = "⬆️ Geliştir (%d 💰)" % up_cost
			upgrade_btn.disabled = (GameState.coins < up_cost)

		if current_room_id == "ward":
			station_btn.visible = false
			ward_box.visible = true
			_rebuild_ward_beds_ui()
			_rebuild_3d_ward_pets()
			sub_hint_lbl.text = "🛏️ Yatan hastaların mama/serum/sevgi bakımlarını yap, iyileşenleri taburcu et! (Zemine tıkla veya W-A-S-D ile yürü | Q/E: Kamera)"
		else:
			ward_box.visible = false
			if room_patient_label != "" and current_room_id != "reception":
				station_btn.visible = true
				station_btn.text = "🩺 %s — 3D Masaya Yürü & Tedaviye Başla" % room_patient_label
			else:
				station_btn.visible = false
			sub_hint_lbl.text = "👣 Zemine tıklayarak veya W-A-S-D ile 3D odada yürüyebilir, Q/E (Sağ Tık) ile kamerayı çevirebilir, kedin %s'yı sevebilirsin!" % GameState.cat_name

func _rebuild_ward_beds_ui() -> void:
	for ch: Node in ward_box.get_children():
		ch.queue_free()

	var bed_xs: Array[float] = [-2.35, 0.0, 2.35]
	for i: int in range(GameState.ward_beds.size()):
		var b: Dictionary = GameState.ward_beds[i]
		var card: PanelContainer = PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _make_style(Color(0.99, 0.96, 0.89, 0.91), Color("#785233"), 2, 12))
		ward_box.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var bed_title: Label = Label.new()
		bed_title.text = "🛏️ Yatak %d" % (i + 1)
		bed_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bed_title.add_theme_font_size_override("font_size", 15)
		bed_title.add_theme_color_override("font_color", Color("#7b4b2a"))
		vb.add_child(bed_title)

		var bx: float = bed_xs[i]

		if not bool(b["occupied"]):
			var empty_l: Label = Label.new()
			empty_l.text = "Yatak boş ve steril."
			empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_l.size_flags_vertical = Control.SIZE_EXPAND_FILL
			empty_l.add_theme_font_size_override("font_size", 13)
			empty_l.add_theme_color_override("font_color", Color("#6c5846"))
			vb.add_child(empty_l)

			var admit_btn: Button = _make_btn("➕ Bekleyen Hastayı Yatır", Color("#6b7f46"), Color("#45542b"), 13)
			admit_btn.pressed.connect(func() -> void:
				_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void:
					emit_signal("admit_waiting_to_ward_requested")
				)
			)
			vb.add_child(admit_btn)
		else:
			var pet_l: Label = Label.new()
			pet_l.text = String(b["pet"])
			pet_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			pet_l.add_theme_font_size_override("font_size", 15)
			pet_l.add_theme_color_override("font_color", Color("#962f23"))
			vb.add_child(pet_l)

			var note_l: Label = Label.new()
			note_l.text = String(b["note"])
			note_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			note_l.add_theme_font_size_override("font_size", 12)
			note_l.add_theme_color_override("font_color", Color("#4a3321"))
			vb.add_child(note_l)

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
				var dis_btn: Button = _make_btn("🎉 İyileşti! Taburcu Et", Color("#4d7c32"), Color("#2e4d1c"), 13)
				dis_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _discharge_bed(idx))
				)
				vb.add_child(dis_btn)
			elif need != "":
				var need_txt: String = "🥣 Mama Ver (+%38)"
				if need == "serum":
					need_txt = "💧 Serum Kontrol (+%38)"
				elif need == "love":
					need_txt = "❤️ Başını Okşa (+%38)"
				var care_btn: Button = _make_btn(need_txt, Color("#b85d28"), Color("#753714"), 13)
				care_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _care_bed(idx))
				)
				vb.add_child(care_btn)
			else:
				var rest_btn: Button = _make_btn("🩺 Yanına Git & Kontrol Et", Color("#7b624b"), Color("#4f3d2d"), 12)
				rest_btn.pressed.connect(func() -> void:
					_walk_doctor_3d_to(Vector3(bx, 0.0, 0.05), func() -> void: _care_bed(idx))
				)
				vb.add_child(rest_btn)

func _care_bed(idx: int) -> void:
	if GameState.care_ward_bed(idx):
		SoundManager.play_heal_tick(1.1)
		emit_signal("floating_message_requested", "❤️ Yatak %d bakımı yapıldı, iyileşme hızlandı!" % (idx + 1), Color("#4e7a27"))
		refresh_room_ui()

func _discharge_bed(idx: int) -> void:
	var res: Dictionary = GameState.discharge_ward_bed(idx)
	if not res.is_empty():
		SoundManager.play_coin()
		emit_signal("floating_message_requested", "🛏️ %s sağlıkla taburcu oldu! (+%d 💰  +%d ⭐)" % [String(res["pet"]), int(res["gold"]), int(res["rep"])], Color("#4e7a27"))
		refresh_room_ui()

func _on_upgrade_pressed() -> void:
	if GameState.upgrade_room(current_room_id):
		SoundManager.play_unlock()
		emit_signal("floating_message_requested", "⬆️ Oda ekipmanları geliştirildi! (+5 ⭐)", Color("#4d7a2b"))
		refresh_room_ui()

func _on_station_pressed() -> void:
	SoundManager.play_click()
	_walk_doctor_3d_to(Vector3(0.1, 0.0, 0.45), func() -> void:
		emit_signal("start_patient_treatment_requested", current_room_id)
	)

func _walk_doctor_3d_to(pt: Vector3, on_arrive: Callable = Callable()) -> void:
	doc_target_3d = Vector3(clampf(pt.x, -3.25, 3.25), 0.0, clampf(pt.z, -0.7, 2.5))
	pending_action = on_arrive
	target_ring_3d.position = Vector3(doc_target_3d.x, 0.03, doc_target_3d.z)
	target_ring_3d.visible = true

func _process(delta: float) -> void:
	if not visible:
		return
	anim_time += delta

	if Input.is_physical_key_pressed(KEY_Q):
		cam_yaw = clampf(cam_yaw - 0.9 * delta, -0.52, 0.52)
		_update_camera_transform()
	elif Input.is_physical_key_pressed(KEY_E):
		cam_yaw = clampf(cam_yaw + 0.9 * delta, -0.52, 0.52)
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

	# 3D Hekim Doğal Bacak + Ters Fazlı Kol Salınımı Animasyonu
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

	# 3D Kedi Oda İçinde Yürüyüş, 4 Pati Adımlaması ve Kuyruk Sallama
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
			cat_target_3d = Vector3(rng.randf_range(-2.7, 2.7), 0.0, rng.randf_range(0.1, 2.3))
			cat_timer = rng.randf_range(4.0, 8.0)

	if current_room_id == "ward" and ward_box.visible:
		_sync_ward_progress_bars()

func _sync_ward_progress_bars() -> void:
	var cards: Array[Node] = ward_box.get_children()
	for i: int in range(mini(cards.size(), GameState.ward_beds.size())):
		var b: Dictionary = GameState.ward_beds[i]
		if bool(b["occupied"]):
			var card_vb: Node = cards[i].get_child(0)
			if card_vb.get_child_count() >= 4 and card_vb.get_child(3) is ProgressBar:
				var pb: ProgressBar = card_vb.get_child(3) as ProgressBar
				if pb.value < 100.0 and float(b["recovery"]) >= 100.0:
					refresh_room_ui()
					return
				pb.value = float(b["recovery"])

func _check_3d_dust_sweep() -> void:
	if dust_positions.is_empty():
		return
	for i: int in range(dust_positions.size() - 1, -1, -1):
		if doc_pos_3d.distance_to(dust_positions[i]) <= 0.72:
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
		emit_signal("floating_message_requested", "✨ 3D Odayı gezerek tertemiz süpürdün! (+2 ⭐)", Color("#4d7a2b"))
	refresh_room_ui()

func _on_viewport_gui_input(event: InputEvent) -> void:
	if camera_3d == null or viewport_container.size.x <= 10.0:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			right_dragging = mb.pressed
			last_mouse_x = mb.position.x
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var vp_scale_x: float = float(sub_viewport.size.x) / maxf(viewport_container.size.x, 1.0)
			var vp_scale_y: float = float(sub_viewport.size.y) / maxf(viewport_container.size.y, 1.0)
			var vp_pt: Vector2 = Vector2(mb.position.x * vp_scale_x, mb.position.y * vp_scale_y)
			var ray_origin: Vector3 = camera_3d.project_ray_origin(vp_pt)
			var ray_dir: Vector3 = camera_3d.project_ray_normal(vp_pt)
			if absf(ray_dir.y) > 0.001:
				var t: float = -ray_origin.y / ray_dir.y
				if t > 0.0:
					var hit_3d: Vector3 = ray_origin + ray_dir * t
					if hit_3d.distance_to(cat_pos_3d) <= 0.68:
						emit_signal("cat_petted_inside")
						return
					_walk_doctor_3d_to(hit_3d)
	elif event is InputEventMouseMotion and right_dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dx: float = mm.position.x - last_mouse_x
		last_mouse_x = mm.position.x
		cam_yaw = clampf(cam_yaw - dx * 0.004, -0.52, 0.52)
		_update_camera_transform()

func _make_style(bg_col: Color, border_col: Color, bw: int, rad: int) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(bw)
	st.set_corner_radius_all(rad)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	return st

func _make_btn(txt: String, bg_col: Color, border_col: Color, fsize: int) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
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
