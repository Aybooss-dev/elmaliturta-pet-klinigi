extends Control

const ClinicActorsLayerScript = preload("res://scripts/ClinicActorsLayer.gd")
const TreatmentMiniGameScript = preload("res://scripts/TreatmentMiniGame.gd")
const RoomInteriorViewScript = preload("res://scripts/RoomInteriorView.gd")

const MAP_ASPECT: float = 579.0 / 442.0

const ROOM_POLYGONS: Dictionary = {
	"reception": {
		"center": Vector2(0.27, 0.56),
		"poly": [
			Vector2(0.13, 0.27),
			Vector2(0.49, 0.36),
			Vector2(0.50, 0.62),
			Vector2(0.39, 0.81),
			Vector2(0.03, 0.60)
		]
	},
	"exam": {
		"center": Vector2(0.71, 0.63),
		"poly": [
			Vector2(0.65, 0.34),
			Vector2(0.91, 0.42),
			Vector2(0.77, 0.88),
			Vector2(0.52, 0.76)
		]
	},
	"lab": {
		"center": Vector2(0.37, 0.16),
		"poly": [
			Vector2(0.28, 0.02),
			Vector2(0.59, 0.02),
			Vector2(0.49, 0.34),
			Vector2(0.15, 0.25)
		]
	},
	"ultrasound": {
		"center": Vector2(0.65, 0.18),
		"poly": [
			Vector2(0.63, 0.02),
			Vector2(0.79, 0.06),
			Vector2(0.69, 0.33),
			Vector2(0.51, 0.28)
		]
	},
	"ward": {
		"center": Vector2(0.85, 0.24),
		"poly": [
			Vector2(0.81, 0.07),
			Vector2(0.99, 0.13),
			Vector2(0.92, 0.40),
			Vector2(0.71, 0.33)
		]
	}
}

const PATIENT_CASES: Array[Dictionary] = [
	{
		"room": "exam",
		"minigame": "pisi_pisi",
		"pet": "🐱 Pamuk (Van Kedisi)",
		"symptom": "Bahçede otların arasında koşarken patisine sinsi bir Pisi Pisi Otu batmış! Topallayarak yardım bekliyor.",
		"base_reward": 42,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "stethoscope",
		"pet": "🐶 Badem (Yavru Golden)",
		"symptom": "Sabah mamasını yememiş ve biraz halsiz; stetoskopla kalp ve akciğer dinlemesi lazım.",
		"base_reward": 44,
		"rep": 3
	},
	{
		"room": "exam",
		"minigame": "pisi_pisi",
		"pet": "🐶 Karamel (Cocker)",
		"symptom": "Sahil yürüyüşünde arka patisinin parmak arasına kuru pisi pisi otu kaçmış, çıkarılıp sarılmalı.",
		"base_reward": 46,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "bandage",
		"pet": "🐰 Tarçın (Cüce Tavşan)",
		"symptom": "Ön patisinde hafif sıyrık ve tozlanma var; antiseptik temizlik ve yumuşak sargı gerekiyor.",
		"base_reward": 40,
		"rep": 3
	},
	{
		"room": "lab",
		"minigame": "microscope",
		"pet": "🐱 Zeytin (Smokin Kedi)",
		"symptom": "Tüylerinde bölgesel dökülme var; mikroskop merceğini odaklayıp bulguları işaretle!",
		"base_reward": 82,
		"rep": 5
	},
	{
		"room": "lab",
		"minigame": "microscope",
		"pet": "🐶 Fındık (Sevimli Pug)",
		"symptom": "Son günlerde çabuk yoruluyor; kan numunesini mikroskopta netleştirip incele!",
		"base_reward": 90,
		"rep": 6
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "🐱 Bulut (İran Kedisi)",
		"symptom": "Küçük bir operasyon sonrası Yatar Hasta Odası'nda sıcak yatakta serum ve mama bakımına ihtiyacı var.",
		"base_reward": 175,
		"rep": 11
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "🐶 Paşa (Emektar Kangal)",
		"symptom": "Yorgun düşmüş, Yatar Hasta Odası'nda dinlenip düzenli gözetim altında toparlanması gerekiyor.",
		"base_reward": 195,
		"rep": 12
	},
	{
		"room": "ultrasound",
		"minigame": "microscope",
		"pet": "🐱 Şeftali (Sarman Anne Adayı)",
		"symptom": "Yavruların sağlık kontrolü için ultrason frekansını odaklayıp kalp atışlarını işaretle!",
		"base_reward": 145,
		"rep": 8
	},
	{
		"room": "ultrasound",
		"minigame": "stethoscope",
		"pet": "🐶 Korsan (Terrier)",
		"symptom": "Heyecanlı ve hızlı nefes alıyor; hassas göğüs dinlemesi ve görüntüleme kontrolü lazım.",
		"base_reward": 155,
		"rep": 9
	}
]

var clinic_tex: Texture2D
var map_holder: Control
var map_tex_rect: TextureRect
var overlay_canvas: Control
var actors_layer: Control
var room_interior_view: Control

var hud_info_lbl: Label
var ach_top_btn: Button
var sound_btn: Button
var quest_banner_lbl: Label
var patient_list_vbox: VBoxContainer
var call_patient_btn: Button

var room_badges: Dictionary = {}
var hovered_room: String = ""

var waiting_patients: Array[Dictionary] = []
var first_patient_spawned: bool = false
var spawn_timer: Timer
var mascot_cooldown: float = 0.0
var active_toasts: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Modal pencereler
var modal_backdrop: ColorRect
var unlock_modal: PanelContainer
var unlock_modal_title: Label
var unlock_modal_desc: Label
var unlock_modal_status: Label
var unlock_modal_btn: Button
var pending_unlock_room: String = ""

var treat_modal: PanelContainer
var treat_title_lbl: Label
var treat_symptom_lbl: Label
var treat_diagnosis_lbl: Label
var treat_progress: ProgressBar
var treat_minigame: Control
var treat_action_btn: Button
var treat_admit_ward_btn: Button
var active_patient_index: int = -1
var minigame_done: bool = false

var ach_modal: PanelContainer
var ach_list_vbox: VBoxContainer

var sync_modal: PanelContainer
var sync_export_box: LineEdit
var sync_import_box: LineEdit
var sync_status_lbl: Label

func _ready() -> void:
	rng.randomize()
	clinic_tex = GameState.load_art_texture("res://assets/images/clinic_isometric.jpg")
	_build_ui()
	GameState.state_changed.connect(_refresh_all)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)

	spawn_timer = Timer.new()
	spawn_timer.wait_time = 7.0
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(_on_spawn_timer)
	add_child(spawn_timer)

	_refresh_all()
	if GameState.is_clinic_ready_for_patients() and waiting_patients.is_empty():
		_spawn_patient(false)

func _process(delta: float) -> void:
	if mascot_cooldown > 0.0:
		mascot_cooldown = maxf(0.0, mascot_cooldown - delta)
	GameState.tick_ward_recovery(delta)

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#e9dec8")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 1. ÜST BİLGİ ÇUBUĞU (HUD)
	var top_bar: PanelContainer = PanelContainer.new()
	top_bar.anchor_left = 0.01
	top_bar.anchor_top = 0.01
	top_bar.anchor_right = 0.99
	top_bar.anchor_bottom = 0.085
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#f7efe0"), Color("#785233"), 3, 16))
	add_child(top_bar)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 10)
	top_bar.add_child(top_hbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "🍎 Elmalıturta Kliniği"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color("#9a2f23"))
	top_hbox.add_child(title_lbl)

	hud_info_lbl = Label.new()
	hud_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_info_lbl.add_theme_font_size_override("font_size", 17)
	hud_info_lbl.add_theme_color_override("font_color", Color("#3f2818"))
	top_hbox.add_child(hud_info_lbl)

	ach_top_btn = _make_btn("🏅 Kazanımlar (0/7)", Color("#b57c24"), Color("#6e4910"), 14)
	ach_top_btn.pressed.connect(_open_achievements_modal)
	top_hbox.add_child(ach_top_btn)

	var sync_top_btn: Button = _make_btn("🔄 Mac/PC Aktar", Color("#4a6b82"), Color("#2b4152"), 14)
	sync_top_btn.tooltip_text = "Kayıt kodunu kopyala veya başka bilgisayardan yükle"
	sync_top_btn.pressed.connect(_open_sync_modal)
	top_hbox.add_child(sync_top_btn)

	var pet_cat_top_btn: Button = _make_btn("🐱 " + GameState.cat_name, Color("#a3382b"), Color("#611d15"), 14)
	pet_cat_top_btn.tooltip_text = "Maskot kedini sev!"
	pet_cat_top_btn.pressed.connect(_pet_mascot_cat)
	top_hbox.add_child(pet_cat_top_btn)

	sound_btn = _make_btn("🔊 Ses", Color("#5f783d"), Color("#3c4e24"), 14)
	sound_btn.pressed.connect(_on_toggle_sound)
	top_hbox.add_child(sound_btn)

	var menu_btn: Button = _make_btn("🏠 Menü", Color("#7b5a3e"), Color("#4f3825"), 14)
	menu_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		get_tree().change_scene_to_file("res://scenes/CharacterSelect.tscn")
	)
	top_hbox.add_child(menu_btn)

	# 2. GÖREV / REHBER ŞERİDİ
	var quest_bar: PanelContainer = PanelContainer.new()
	quest_bar.anchor_left = 0.01
	quest_bar.anchor_top = 0.095
	quest_bar.anchor_right = 0.99
	quest_bar.anchor_bottom = 0.15
	quest_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#fdf7ea"), Color("#a57c52"), 2, 12))
	add_child(quest_bar)

	quest_banner_lbl = Label.new()
	quest_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quest_banner_lbl.add_theme_font_size_override("font_size", 15)
	quest_banner_lbl.add_theme_color_override("font_color", Color("#54361f"))
	quest_bar.add_child(quest_banner_lbl)

	# 3. SOL PANEL: BEKLEYEN HASTALAR KUYRUĞU
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.anchor_left = 0.01
	left_panel.anchor_top = 0.165
	left_panel.anchor_right = 0.255
	left_panel.anchor_bottom = 0.985
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#f7efe0"), Color("#785233"), 3, 16))
	add_child(left_panel)

	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vbox)

	var queue_title: Label = Label.new()
	queue_title.text = "🐾 Bekleyen Hastalar"
	queue_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	queue_title.add_theme_font_size_override("font_size", 19)
	queue_title.add_theme_color_override("font_color", Color("#8e2f23"))
	left_vbox.add_child(queue_title)

	var sep: HSeparator = HSeparator.new()
	left_vbox.add_child(sep)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(scroll)

	patient_list_vbox = VBoxContainer.new()
	patient_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	patient_list_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(patient_list_vbox)

	call_patient_btn = _make_btn("🔔 Sıradaki Hastayı Çağır", Color("#5f783d"), Color("#3e5026"), 15)
	call_patient_btn.custom_minimum_size = Vector2(0.0, 42.0)
	call_patient_btn.pressed.connect(_on_manual_call_patient)
	left_vbox.add_child(call_patient_btn)

	# 4. SAĞ ANA ALAN: GENEL KROKİ VEYA 3D ODA İÇİ GÖRÜNÜMÜ!
	var map_frame: PanelContainer = PanelContainer.new()
	map_frame.anchor_left = 0.265
	map_frame.anchor_top = 0.165
	map_frame.anchor_right = 0.99
	map_frame.anchor_bottom = 0.985
	map_frame.add_theme_stylebox_override("panel", _make_panel_style(Color("#dfd1b7"), Color("#785233"), 3, 16))
	add_child(map_frame)

	var right_stack: Control = Control.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(right_stack)

	# A) Genel İzometrik Kroki Katmanı
	map_holder = Control.new()
	map_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_holder.clip_contents = true
	map_holder.resized.connect(_layout_room_overlays)
	right_stack.add_child(map_holder)

	map_tex_rect = TextureRect.new()
	map_tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	map_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_tex_rect.texture = clinic_tex
	map_holder.add_child(map_tex_rect)

	overlay_canvas = Control.new()
	overlay_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_canvas.draw.connect(_on_overlay_draw)
	overlay_canvas.gui_input.connect(_on_overlay_gui_input)
	map_holder.add_child(overlay_canvas)

	actors_layer = ClinicActorsLayerScript.new()
	actors_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	actors_layer.connect("cat_petted", _pet_mascot_cat)
	map_holder.add_child(actors_layer)

	for r_key: Variant in ROOM_POLYGONS.keys():
		var room_id: String = String(r_key)
		var badge: Button = _make_btn("", Color("#5e432d"), Color("#362416"), 13)
		badge.pressed.connect(func() -> void: _on_room_clicked(room_id))
		badge.mouse_entered.connect(func() -> void:
			hovered_room = room_id
			overlay_canvas.queue_redraw()
		)
		badge.mouse_exited.connect(func() -> void:
			if hovered_room == room_id:
				hovered_room = ""
				overlay_canvas.queue_redraw()
		)
		map_holder.add_child(badge)
		room_badges[room_id] = badge

	# B) Gerçek 3D Oda İçi Görünümü Katmanı!
	room_interior_view = RoomInteriorViewScript.new()
	room_interior_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	room_interior_view.visible = false
	room_interior_view.connect("back_to_map_requested", _exit_room_to_map)
	room_interior_view.connect("start_patient_treatment_requested", _on_interior_start_treatment)
	room_interior_view.connect("admit_waiting_to_ward_requested", _on_interior_admit_to_ward)
	room_interior_view.connect("floating_message_requested", _spawn_floating_text)
	room_interior_view.connect("cat_petted_inside", _pet_mascot_cat)
	right_stack.add_child(room_interior_view)

	_build_modals()

func _build_modals() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.color = Color(0.12, 0.08, 0.05, 0.62)
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.visible = false
	add_child(modal_backdrop)

	# 1. KİLİTLİ ODA AÇMA MODALI
	unlock_modal = PanelContainer.new()
	unlock_modal.anchor_left = 0.30
	unlock_modal.anchor_top = 0.28
	unlock_modal.anchor_right = 0.70
	unlock_modal.anchor_bottom = 0.68
	unlock_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#6e472b"), 4, 20))
	unlock_modal.visible = false
	modal_backdrop.add_child(unlock_modal)

	var um_vbox: VBoxContainer = VBoxContainer.new()
	um_vbox.add_theme_constant_override("separation", 14)
	unlock_modal.add_child(um_vbox)

	unlock_modal_title = Label.new()
	unlock_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_title.add_theme_font_size_override("font_size", 24)
	unlock_modal_title.add_theme_color_override("font_color", Color("#962f23"))
	um_vbox.add_child(unlock_modal_title)

	unlock_modal_desc = Label.new()
	unlock_modal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_modal_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_desc.add_theme_font_size_override("font_size", 18)
	unlock_modal_desc.add_theme_color_override("font_color", Color("#47301e"))
	um_vbox.add_child(unlock_modal_desc)

	unlock_modal_status = Label.new()
	unlock_modal_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_status.add_theme_font_size_override("font_size", 18)
	unlock_modal_status.add_theme_color_override("font_color", Color("#5c7439"))
	um_vbox.add_child(unlock_modal_status)

	var um_spacer: Control = Control.new()
	um_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	um_vbox.add_child(um_spacer)

	var um_btns: HBoxContainer = HBoxContainer.new()
	um_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	um_btns.add_theme_constant_override("separation", 16)
	um_vbox.add_child(um_btns)

	unlock_modal_btn = _make_btn("🔓 Kilidi Aç ve İçeri Gir", Color("#5f783d"), Color("#3c4e24"), 18)
	unlock_modal_btn.custom_minimum_size = Vector2(240.0, 46.0)
	unlock_modal_btn.pressed.connect(_on_unlock_room_confirmed)
	um_btns.add_child(unlock_modal_btn)

	var um_close: Button = _make_btn("Vazgeç", Color("#8a6a4f"), Color("#56402e"), 17)
	um_close.custom_minimum_size = Vector2(115.0, 46.0)
	um_close.pressed.connect(_close_modals)
	um_btns.add_child(um_close)

	# 2. MİNİ OYUNLU HASTA TEDAVİ MODALI (+ Yatar Hasta Odasına Yatırma Seçeneği!)
	treat_modal = PanelContainer.new()
	treat_modal.anchor_left = 0.20
	treat_modal.anchor_top = 0.12
	treat_modal.anchor_right = 0.82
	treat_modal.anchor_bottom = 0.89
	treat_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#6e472b"), 4, 20))
	treat_modal.visible = false
	modal_backdrop.add_child(treat_modal)

	var tr_vbox: VBoxContainer = VBoxContainer.new()
	tr_vbox.add_theme_constant_override("separation", 10)
	treat_modal.add_child(tr_vbox)

	treat_title_lbl = Label.new()
	treat_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_title_lbl.add_theme_font_size_override("font_size", 22)
	treat_title_lbl.add_theme_color_override("font_color", Color("#962f23"))
	tr_vbox.add_child(treat_title_lbl)

	treat_symptom_lbl = Label.new()
	treat_symptom_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	treat_symptom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_symptom_lbl.add_theme_font_size_override("font_size", 16)
	treat_symptom_lbl.add_theme_color_override("font_color", Color("#3d2819"))
	tr_vbox.add_child(treat_symptom_lbl)

	treat_minigame = TreatmentMiniGameScript.new()
	treat_minigame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	treat_minigame.connect("progress_updated", _on_minigame_progress)
	treat_minigame.connect("minigame_completed", _on_minigame_completed)
	tr_vbox.add_child(treat_minigame)

	treat_progress = ProgressBar.new()
	treat_progress.min_value = 0.0
	treat_progress.max_value = 100.0
	treat_progress.custom_minimum_size = Vector2(0.0, 22.0)
	tr_vbox.add_child(treat_progress)

	treat_diagnosis_lbl = Label.new()
	treat_diagnosis_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	treat_diagnosis_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_diagnosis_lbl.add_theme_font_size_override("font_size", 16)
	treat_diagnosis_lbl.add_theme_color_override("font_color", Color("#4e6b2c"))
	tr_vbox.add_child(treat_diagnosis_lbl)

	var tr_btns: HBoxContainer = HBoxContainer.new()
	tr_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	tr_btns.add_theme_constant_override("separation", 12)
	tr_vbox.add_child(tr_btns)

	treat_action_btn = _make_btn("💰 Taburcu Et", Color("#5f783d"), Color("#3c4e24"), 16)
	treat_action_btn.custom_minimum_size = Vector2(260.0, 44.0)
	treat_action_btn.disabled = true
	treat_action_btn.pressed.connect(_on_discharge_pressed)
	tr_btns.add_child(treat_action_btn)

	treat_admit_ward_btn = _make_btn("🛏️ Yatar Hasta Odasına Yatır (+%50 Bonus)", Color("#b56727"), Color("#703c11"), 15)
	treat_admit_ward_btn.custom_minimum_size = Vector2(270.0, 44.0)
	treat_admit_ward_btn.visible = false
	treat_admit_ward_btn.pressed.connect(_on_transfer_treated_to_ward)
	tr_btns.add_child(treat_admit_ward_btn)

	var tr_close: Button = _make_btn("Beklet", Color("#8a6a4f"), Color("#56402e"), 16)
	tr_close.custom_minimum_size = Vector2(95.0, 44.0)
	tr_close.pressed.connect(_close_modals)
	tr_btns.add_child(tr_close)

	# 3. KAZANIMLAR (BAŞARIM DEFTERİ) MODALI
	ach_modal = PanelContainer.new()
	ach_modal.anchor_left = 0.22
	ach_modal.anchor_top = 0.14
	ach_modal.anchor_right = 0.78
	ach_modal.anchor_bottom = 0.86
	ach_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#8c6223"), 4, 20))
	ach_modal.visible = false
	modal_backdrop.add_child(ach_modal)

	var ac_vbox: VBoxContainer = VBoxContainer.new()
	ac_vbox.add_theme_constant_override("separation", 12)
	ach_modal.add_child(ac_vbox)

	var ac_title: Label = Label.new()
	ac_title.text = "🏅 Klinik Kazanımları & Hekimlik Rozetleri"
	ac_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ac_title.add_theme_font_size_override("font_size", 23)
	ac_title.add_theme_color_override("font_color", Color("#962f23"))
	ac_vbox.add_child(ac_title)

	var ac_scroll: ScrollContainer = ScrollContainer.new()
	ac_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ac_vbox.add_child(ac_scroll)

	ach_list_vbox = VBoxContainer.new()
	ach_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list_vbox.add_theme_constant_override("separation", 8)
	ac_scroll.add_child(ach_list_vbox)

	var ac_close: Button = _make_btn("Kapat", Color("#7b5a3e"), Color("#4b3522"), 17)
	ac_close.custom_minimum_size = Vector2(140.0, 42.0)
	ac_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ac_close.pressed.connect(_close_modals)
	ac_vbox.add_child(ac_close)

	# 4. CİHAZLAR ARASI (MAC / WINDOWS) KAYIT AKTARMA MODALI
	sync_modal = PanelContainer.new()
	sync_modal.anchor_left = 0.24
	sync_modal.anchor_top = 0.22
	sync_modal.anchor_right = 0.76
	sync_modal.anchor_bottom = 0.78
	sync_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#4a6b82"), 4, 20))
	sync_modal.visible = false
	modal_backdrop.add_child(sync_modal)

	var sy_vbox: VBoxContainer = VBoxContainer.new()
	sy_vbox.add_theme_constant_override("separation", 12)
	sync_modal.add_child(sy_vbox)

	var sy_title: Label = Label.new()
	sy_title.text = "🔄 Başka Bilgisayara (Mac / PC) Kliniği Aktar"
	sy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sy_title.add_theme_font_size_override("font_size", 22)
	sy_title.add_theme_color_override("font_color", Color("#2d4c63"))
	sy_vbox.add_child(sy_title)

	var sy_lbl1: Label = Label.new()
	sy_lbl1.text = "1) Bu bilgisayardaki ilerlemeni kopyalayıp Mac'te açmak için:"
	sy_lbl1.add_theme_font_size_override("font_size", 15)
	sy_lbl1.add_theme_color_override("font_color", Color("#47301e"))
	sy_vbox.add_child(sy_lbl1)

	var exp_row: HBoxContainer = HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 8)
	sy_vbox.add_child(exp_row)

	sync_export_box = LineEdit.new()
	sync_export_box.editable = false
	sync_export_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_row.add_child(sync_export_box)

	var copy_btn: Button = _make_btn("📋 Kodu Kopyala", Color("#4a6b82"), Color("#2b4152"), 15)
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(sync_export_box.text)
		SoundManager.play_heal_tick(1.1)
		sync_status_lbl.text = "✅ Kayıt kodu kopyalandı! Diğer bilgisayarda aşağıya yapıştırabilirsin."
	)
	exp_row.add_child(copy_btn)

	var sy_lbl2: Label = Label.new()
	sy_lbl2.text = "2) Diğer bilgisayardan aldığın kodu buraya yapıştırıp yüklemek için:"
	sy_lbl2.add_theme_font_size_override("font_size", 15)
	sy_lbl2.add_theme_color_override("font_color", Color("#47301e"))
	sy_vbox.add_child(sy_lbl2)

	var imp_row: HBoxContainer = HBoxContainer.new()
	imp_row.add_theme_constant_override("separation", 8)
	sy_vbox.add_child(imp_row)

	sync_import_box = LineEdit.new()
	sync_import_box.placeholder_text = "ETK1:... ile başlayan kodu buraya yapıştır"
	sync_import_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_row.add_child(sync_import_box)

	var load_code_btn: Button = _make_btn("✅ Kliniği Yükle", Color("#5f783d"), Color("#3c4e24"), 15)
	load_code_btn.pressed.connect(func() -> void:
		if GameState.import_save_code(sync_import_box.text):
			SoundManager.play_unlock()
			sync_status_lbl.text = "🎉 Klinik başarıyla yüklendi!"
			_close_modals()
			_exit_room_to_map()
			_spawn_floating_text("🔄 Kayıt Kodu Yüklendi! Kliniğine Hoş Geldin!", Color("#4e7a27"))
		else:
			sync_status_lbl.text = "⚠️ Geçersiz kayıt kodu! Lütfen ETK1: ile başlayan kodu tam yapıştır."
	)
	imp_row.add_child(load_code_btn)

	sync_status_lbl = Label.new()
	sync_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sync_status_lbl.add_theme_font_size_override("font_size", 15)
	sync_status_lbl.add_theme_color_override("font_color", Color("#4e6b2c"))
	sy_vbox.add_child(sync_status_lbl)

	var sy_close: Button = _make_btn("Kapat", Color("#7b5a3e"), Color("#4b3522"), 16)
	sy_close.custom_minimum_size = Vector2(130.0, 40.0)
	sy_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sy_close.pressed.connect(_close_modals)
	sy_vbox.add_child(sy_close)

func _on_toggle_sound() -> void:
	var is_muted: bool = SoundManager.toggle_mute()
	sound_btn.text = "🔇 Kapalı" if is_muted else "🔊 Ses"
	if not is_muted:
		SoundManager.play_click()

func _get_drawn_map_rect() -> Rect2:
	var box: Vector2 = map_holder.size
	if box.x <= 1.0 or box.y <= 1.0:
		return Rect2(Vector2.ZERO, box)
	var holder_aspect: float = box.x / box.y
	var draw_size: Vector2 = Vector2.ZERO
	if holder_aspect > MAP_ASPECT:
		draw_size.y = box.y
		draw_size.x = box.y * MAP_ASPECT
	else:
		draw_size.x = box.x
		draw_size.y = box.x / MAP_ASPECT
	var offset: Vector2 = (box - draw_size) * 0.5
	return Rect2(offset, draw_size)

func _get_room_screen_polygon(room_id: String, map_rect: Rect2) -> PackedVector2Array:
	var arr: PackedVector2Array = PackedVector2Array()
	var room_info: Dictionary = ROOM_POLYGONS[room_id]
	var norm_pts: Array = room_info["poly"]
	for pt_var: Variant in norm_pts:
		var pt: Vector2 = pt_var
		arr.append(map_rect.position + Vector2(pt.x * map_rect.size.x, pt.y * map_rect.size.y))
	return arr

func _on_overlay_draw() -> void:
	var map_rect: Rect2 = _get_drawn_map_rect()
	for r_key: Variant in ROOM_POLYGONS.keys():
		var room_id: String = String(r_key)
		var r: Dictionary = GameState.rooms[room_id]
		var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
		var is_hover: bool = (hovered_room == room_id)
		var is_unlocked: bool = bool(r["unlocked"])
		var is_cleaned: bool = bool(r["cleaned"])

		if not is_unlocked:
			var col: Color = Color(0.18, 0.14, 0.11, 0.72 if not is_hover else 0.60)
			overlay_canvas.draw_colored_polygon(poly, col)
			_draw_poly_outline(poly, Color("#d4b483"), 2.5)
		elif not is_cleaned:
			var dust_col: Color = Color(0.62, 0.54, 0.42, 0.54 if not is_hover else 0.42)
			overlay_canvas.draw_colored_polygon(poly, dust_col)
			_draw_poly_outline(poly, Color("#e8d3a9"), 2.5)
		else:
			if is_hover:
				overlay_canvas.draw_colored_polygon(poly, Color(1.0, 0.94, 0.72, 0.18))
				_draw_poly_outline(poly, Color("#ffd97d"), 3.5)

func _draw_poly_outline(poly: PackedVector2Array, col: Color, width: float) -> void:
	if poly.size() < 2:
		return
	var closed: PackedVector2Array = PackedVector2Array(poly)
	closed.append(poly[0])
	overlay_canvas.draw_polyline(closed, col, width)

func _on_overlay_gui_input(event: InputEvent) -> void:
	var map_rect: Rect2 = _get_drawn_map_rect()
	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var found: String = ""
		for r_key: Variant in ROOM_POLYGONS.keys():
			var room_id: String = String(r_key)
			var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
			if Geometry2D.is_point_in_polygon(mm.position, poly):
				found = room_id
				break
		if found != hovered_room:
			hovered_room = found
			overlay_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if found != "" else Control.CURSOR_ARROW
			overlay_canvas.queue_redraw()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for r_key: Variant in ROOM_POLYGONS.keys():
				var room_id: String = String(r_key)
				var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
				if Geometry2D.is_point_in_polygon(mb.position, poly):
					_on_room_clicked(room_id)
					break

func _on_room_clicked(room_id: String) -> void:
	SoundManager.play_click()
	var r: Dictionary = GameState.rooms[room_id]
	if not bool(r["unlocked"]):
		_open_unlock_modal(room_id)
	else:
		_enter_3d_room(room_id)

func _enter_3d_room(room_id: String) -> void:
	actors_layer.call("command_doctor_to_room", room_id)
	var pet_for_room: String = _find_waiting_pet_for_room(room_id)
	map_holder.visible = false
	room_interior_view.visible = true
	room_interior_view.call("enter_room", room_id, pet_for_room)

func _exit_room_to_map() -> void:
	room_interior_view.visible = false
	map_holder.visible = true
	_refresh_all()

func _find_waiting_pet_for_room(room_id: String) -> String:
	for p: Dictionary in waiting_patients:
		if String(p["room"]) == room_id:
			return String(p["pet"])
	return ""

func _open_unlock_modal(room_id: String) -> void:
	pending_unlock_room = room_id
	var r: Dictionary = GameState.rooms[room_id]
	var cost: int = int(r["unlock_cost"])
	unlock_modal_title.text = "🔒 " + String(r["name"])
	unlock_modal_desc.text = String(r["desc"]) + "\n\nKilidi açtığında odanın 3 boyutlu içine girip tozlarını süpürerek hizmete açabilirsin!"
	unlock_modal_status.text = "Açma Bedeli: %d 💰  |  Mevcut Altının: %d 💰" % [cost, GameState.coins]
	unlock_modal_btn.text = "🔓 Kilidi Aç ve Odaya Gir (%d 💰)" % cost
	unlock_modal_btn.disabled = (GameState.coins < cost)

	treat_modal.visible = false
	ach_modal.visible = false
	if sync_modal != null:
		sync_modal.visible = false
	unlock_modal.visible = true
	modal_backdrop.visible = true

func _on_unlock_room_confirmed() -> void:
	if pending_unlock_room == "":
		return
	if GameState.unlock_room(pending_unlock_room):
		SoundManager.play_unlock()
		var target_r: String = pending_unlock_room
		_close_modals()
		_spawn_floating_text("🔓 Oda Kilidi Açıldı! Şimdi içerideki tozları süpür!", Color("#5f783d"))
		_enter_3d_room(target_r)

func _layout_room_overlays() -> void:
	var map_rect: Rect2 = _get_drawn_map_rect()
	if actors_layer != null:
		actors_layer.call("set_drawn_map_rect", map_rect)

	for r_key: Variant in room_badges.keys():
		var room_id: String = String(r_key)
		var badge: Button = room_badges[room_id]
		var room_info: Dictionary = ROOM_POLYGONS[room_id]
		var center_norm: Vector2 = room_info["center"]
		var screen_pt: Vector2 = map_rect.position + Vector2(center_norm.x * map_rect.size.x, (center_norm.y - 0.06) * map_rect.size.y)
		badge.reset_size()
		var bsize: Vector2 = badge.get_combined_minimum_size()
		badge.position = screen_pt - bsize * 0.5
		badge.size = bsize

	overlay_canvas.queue_redraw()

func _refresh_all() -> void:
	var ward_occ: int = GameState.get_occupied_ward_count()
	var ward_txt: String = "  |  🛏️ Yatan: %d/3" % ward_occ if bool(GameState.rooms["ward"]["cleaned"]) else ""
	hud_info_lbl.text = "👩‍⚕️ %s  |  📅 Gün %d  |  💰 %d Altın  |  ⭐ %d İtibar%s" % [
		GameState.doctor_name,
		GameState.day,
		GameState.coins,
		GameState.reputation,
		ward_txt
	]
	ach_top_btn.text = "🏅 Kazanımlar (%d/%d)" % [GameState.unlocked_achievements.size(), GameState.ACHIEVEMENT_DEFS.size()]

	for r_key: Variant in room_badges.keys():
		var room_id: String = String(r_key)
		var r: Dictionary = GameState.rooms[room_id]
		var badge: Button = room_badges[room_id]
		var short_name: String = _short_room_name(room_id)
		var is_unlocked: bool = bool(r["unlocked"])
		var is_cleaned: bool = bool(r["cleaned"])

		if not is_unlocked:
			badge.text = "🔒 %s (%d 💰)" % [short_name, int(r["unlock_cost"])]
			_style_btn(badge, Color("#4a382b"), Color("#291d15"))
		elif not is_cleaned:
			badge.text = "🚪🧹 %s — Gir & Süpür" % short_name
			_style_btn(badge, Color("#9c6b30"), Color("#5e3e17"))
		else:
			if room_id == "ward":
				var ready_c: int = GameState.get_ready_to_discharge_ward_count()
				if ready_c > 0:
					badge.text = "🚪🛏️ %s (%d Taburcu Hazır!)" % [short_name, ready_c]
				else:
					badge.text = "🚪🛏️ %s (%d/3 Yatak)" % [short_name, ward_occ]
			else:
				badge.text = "🚪 %s • Sv.%d" % [short_name, int(r["level"])]
			_style_btn(badge, Color(0.35, 0.47, 0.23, 0.90), Color("#2c3b1b"))

	if not bool(GameState.rooms["reception"]["cleaned"]):
		quest_banner_lbl.text = "🧹 Görev 1/2: Kroki üzerindeki 'Resepsiyon'a tıklayıp 3D odanın içine gir ve tozları gezerek süpür!"
	elif not bool(GameState.rooms["exam"]["cleaned"]):
		quest_banner_lbl.text = "🧹 Görev 2/2: Şimdi 'Muayene Odası'nın içine girip 3D toz kümelerini süpür ve ilk hastanı karşıla!"
	elif not bool(GameState.rooms["lab"]["unlocked"]):
		quest_banner_lbl.text = "🎯 Hedef: Patiye batan pisi pisi otlarını çıkar, kazanımları topla ve 140 💰 ile 'Laboratuvar'ı aç!"
	elif not bool(GameState.rooms["ward"]["unlocked"]):
		quest_banner_lbl.text = "🎯 Hedef: 220 💰 biriktirerek sağ üstteki 3 yataklı 'Yatar Hasta Odası'nı hizmete aç!"
	elif not bool(GameState.rooms["ultrasound"]["unlocked"]):
		quest_banner_lbl.text = "🎯 Hedef: Son kilitli oda olan 'Ultrason & Görüntüleme'yi (320 💰) açarak Başhekim unvanını kazan!"
	else:
		quest_banner_lbl.text = "🏆 Elmalıturta Pet Kliniği tam kapasite! Odaların içine girip gezebilir ve tüm kazanım rozetlerini tamamlayabilirsin!"

	if GameState.is_clinic_ready_for_patients() and not first_patient_spawned and waiting_patients.is_empty():
		_spawn_patient(true)

	if room_interior_view != null and room_interior_view.visible:
		var cur_r: String = String(room_interior_view.get("current_room_id"))
		room_interior_view.call("set_room_patient_label", _find_waiting_pet_for_room(cur_r))

	call_patient_btn.disabled = (not GameState.is_clinic_ready_for_patients()) or (waiting_patients.size() >= 4)
	_rebuild_patient_cards()
	call_deferred("_layout_room_overlays")

func _short_room_name(room_id: String) -> String:
	match room_id:
		"reception": return "Resepsiyon"
		"exam": return "Muayene"
		"lab": return "Laboratuvar"
		"ultrasound": return "Ultrason"
		"ward": return "Yatar Hasta Odası"
	return room_id

func _close_modals() -> void:
	SoundManager.play_click()
	modal_backdrop.visible = false
	unlock_modal.visible = false
	treat_modal.visible = false
	ach_modal.visible = false
	if sync_modal != null:
		sync_modal.visible = false

func _open_sync_modal() -> void:
	SoundManager.play_click()
	sync_export_box.text = GameState.export_save_code()
	sync_import_box.text = ""
	sync_status_lbl.text = ""
	unlock_modal.visible = false
	treat_modal.visible = false
	ach_modal.visible = false
	sync_modal.visible = true
	modal_backdrop.visible = true

# KAZANIM POPUP VE DEFTERİ
func _on_achievement_unlocked(_ach_id: String, ach_data: Dictionary) -> void:
	SoundManager.play_unlock()
	var bonus: int = int(ach_data.get("bonus", 0))
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_panel_style(Color("#fff8e3"), Color("#c98a18"), 4, 16))
	card.anchor_left = 0.28
	card.anchor_right = 0.78
	card.anchor_top = 0.04
	card.anchor_bottom = 0.16
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = "🏅 YENİ KAZANIM: %s  (+%d 💰 Bonus!)" % [String(ach_data["title"]), bonus]
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color("#9c3022"))
	vb.add_child(t_lbl)

	var d_lbl: Label = Label.new()
	d_lbl.text = String(ach_data["desc"])
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 15)
	d_lbl.add_theme_color_override("font_color", Color("#4a321f"))
	vb.add_child(d_lbl)

	var tw: Tween = create_tween()
	tw.tween_property(card, "modulate:a", 0.0, 1.2).set_delay(3.2)
	tw.tween_callback(card.queue_free)

func _open_achievements_modal() -> void:
	SoundManager.play_click()
	for ch: Node in ach_list_vbox.get_children():
		ch.queue_free()

	for ach_key: Variant in GameState.ACHIEVEMENT_DEFS.keys():
		var aid: String = String(ach_key)
		var info: Dictionary = GameState.ACHIEVEMENT_DEFS[aid]
		var earned: bool = GameState.unlocked_achievements.has(aid)

		var row: PanelContainer = PanelContainer.new()
		var bg_c: Color = Color("#fff8e6") if earned else Color("#ebe2d1")
		var br_c: Color = Color("#c48820") if earned else Color("#a3927d")
		row.add_theme_stylebox_override("panel", _make_panel_style(bg_c, br_c, 2, 12))
		ach_list_vbox.add_child(row)

		var vb: VBoxContainer = VBoxContainer.new()
		row.add_child(vb)

		var tl: Label = Label.new()
		var prefix: String = "✅ " if earned else "🔒 "
		tl.text = "%s%s  (Ödül: +%d 💰)" % [prefix, String(info["title"]), int(info["bonus"])]
		tl.add_theme_font_size_override("font_size", 17)
		tl.add_theme_color_override("font_color", Color("#8e2c21") if earned else Color("#6b5c4c"))
		vb.add_child(tl)

		var dl: Label = Label.new()
		dl.text = String(info["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 14)
		dl.add_theme_color_override("font_color", Color("#4a3321") if earned else Color("#786a5c"))
		vb.add_child(dl)

	unlock_modal.visible = false
	treat_modal.visible = false
	if sync_modal != null:
		sync_modal.visible = false
	ach_modal.visible = true
	modal_backdrop.visible = true

# HASTA ÜRETİM VE TEDAVİ AKIŞI
func _on_spawn_timer() -> void:
	if not GameState.is_clinic_ready_for_patients():
		return
	if waiting_patients.size() < 3:
		_spawn_patient(true)

func _on_manual_call_patient() -> void:
	if GameState.is_clinic_ready_for_patients() and waiting_patients.size() < 4:
		_spawn_patient(true)

func _spawn_patient(ring_bell: bool = true) -> void:
	var active_rooms: Array[String] = GameState.get_unlocked_clean_rooms()
	if active_rooms.is_empty():
		return

	var chosen: Dictionary = {}
	# İlk hasta her zaman Pisi Pisi Otu vakası (Pamuk) olsun ki oyuncu hemen deneyimlesin!
	if not first_patient_spawned and GameState.treated_count == 0 and active_rooms.has("exam"):
		first_patient_spawned = true
		chosen = PATIENT_CASES[0].duplicate()
	else:
		first_patient_spawned = true
		var existing_pets: Array[String] = []
		for wp: Dictionary in waiting_patients:
			existing_pets.append(String(wp["pet"]))

		var eligible_unique: Array[Dictionary] = []
		var eligible_all: Array[Dictionary] = []
		for c: Dictionary in PATIENT_CASES:
			var r_need: String = String(c["room"])
			if r_need == "ward" and not GameState.has_free_ward_bed():
				continue
			if active_rooms.has(r_need):
				eligible_all.append(c)
				if not existing_pets.has(String(c["pet"])):
					eligible_unique.append(c)

		var pool: Array[Dictionary] = eligible_unique if not eligible_unique.is_empty() else eligible_all
		if pool.is_empty():
			return
		chosen = pool[rng.randi_range(0, pool.size() - 1)].duplicate()

	waiting_patients.append(chosen)
	if ring_bell:
		SoundManager.play_doorbell()
	_rebuild_patient_cards()
	if room_interior_view != null and room_interior_view.visible:
		var cur_r: String = String(room_interior_view.get("current_room_id"))
		room_interior_view.call("set_room_patient_label", _find_waiting_pet_for_room(cur_r))

func _rebuild_patient_cards() -> void:
	for ch: Node in patient_list_vbox.get_children():
		ch.queue_free()

	if not GameState.is_clinic_ready_for_patients():
		var info: Label = Label.new()
		info.text = "Hasta kabulüne başlamak için sağdaki krokiden Resepsiyon ve Muayene Odası'nın içine girip tozları süpür."
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_color_override("font_color", Color("#6b523d"))
		patient_list_vbox.add_child(info)
		return

	if waiting_patients.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Şu an bekleyen hasta yok.\nKapı çanı çaldığında yeni bir dostumuz gelecek!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_color_override("font_color", Color("#6b523d"))
		patient_list_vbox.add_child(empty_lbl)
		return

	for i: int in range(waiting_patients.size()):
		var p: Dictionary = waiting_patients[i]
		var card: PanelContainer = PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color("#fffaf0"), Color("#a68462"), 2, 12))
		patient_list_vbox.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(cv)

		var pet_lbl: Label = Label.new()
		pet_lbl.text = String(p["pet"])
		pet_lbl.add_theme_font_size_override("font_size", 16)
		pet_lbl.add_theme_color_override("font_color", Color("#8e2f23"))
		cv.add_child(pet_lbl)

		var target_r: String = String(p["room"])
		var room_tag: Label = Label.new()
		room_tag.text = "📍 Oda: " + _short_room_name(target_r)
		room_tag.add_theme_font_size_override("font_size", 13)
		room_tag.add_theme_color_override("font_color", Color("#567035"))
		cv.add_child(room_tag)

		var sym_lbl: Label = Label.new()
		sym_lbl.text = String(p["symptom"])
		sym_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sym_lbl.add_theme_font_size_override("font_size", 13)
		sym_lbl.add_theme_color_override("font_color", Color("#4a3423"))
		cv.add_child(sym_lbl)

		var idx: int = i
		var btn_label: String = "🛏️ Yatar Hasta Odasına Yatır" if target_r == "ward" else "🚪 Odaya Gir & Tedavi Et"
		var treat_btn: Button = _make_btn(btn_label, Color("#9e3528"), Color("#631e15"), 14)
		treat_btn.pressed.connect(func() -> void: _handle_patient_card_pressed(idx))
		cv.add_child(treat_btn)

func _handle_patient_card_pressed(patient_idx: int) -> void:
	if patient_idx < 0 or patient_idx >= waiting_patients.size():
		return
	var p: Dictionary = waiting_patients[patient_idx]
	var target_r: String = String(p["room"])

	# Önce 3D odanın içine gir!
	_enter_3d_room(target_r)

	if target_r == "ward":
		if GameState.has_free_ward_bed():
			var bed_i: int = GameState.admit_patient_to_ward(String(p["pet"]), String(p["symptom"]), int(p["base_reward"]), int(p["rep"]))
			if bed_i >= 0:
				SoundManager.play_heal_tick(1.1)
				waiting_patients.remove_at(patient_idx)
				_rebuild_patient_cards()
				room_interior_view.call("refresh_room_ui")
				_spawn_floating_text("🛏️ %s, Yatak %d'e yatırıldı!" % [String(p["pet"]), bed_i + 1], Color("#5f783d"))
		else:
			_spawn_floating_text("⚠️ Yatar Hasta Odası'ndaki 3 yatak da şu an dolu!", Color("#a3382b"))
	else:
		_open_treatment_modal(patient_idx)

func _on_interior_start_treatment(room_id: String) -> void:
	for i: int in range(waiting_patients.size()):
		if String(waiting_patients[i]["room"]) == room_id:
			_open_treatment_modal(i)
			return

func _on_interior_admit_to_ward() -> void:
	if not GameState.has_free_ward_bed():
		_spawn_floating_text("⚠️ Boş yatak yok!", Color("#a3382b"))
		return
	# Önce doğrudan ward hastası var mı bak, yoksa bekleyen herhangi bir hastayı gözleme yatır
	var found_idx: int = -1
	for i: int in range(waiting_patients.size()):
		if String(waiting_patients[i]["room"]) == "ward":
			found_idx = i
			break
	if found_idx == -1 and not waiting_patients.is_empty():
		found_idx = 0

	if found_idx == -1:
		_spawn_floating_text("ℹ️ Şu an bekleyen hasta yok; 'Sıradaki Hastayı Çağır' butonuna basabilirsin.", Color("#7b5a3e"))
		return

	var p: Dictionary = waiting_patients[found_idx]
	var rw: int = int(round(float(p["base_reward"]) * 1.45))
	var bed_i: int = GameState.admit_patient_to_ward(String(p["pet"]), String(p["symptom"]), rw, int(p["rep"]) + 3)
	if bed_i >= 0:
		SoundManager.play_heal_tick(1.1)
		waiting_patients.remove_at(found_idx)
		_rebuild_patient_cards()
		room_interior_view.call("refresh_room_ui")
		_spawn_floating_text("🛏️ %s, Yatak %d'e kabul edildi!" % [String(p["pet"]), bed_i + 1], Color("#5f783d"))

func _open_treatment_modal(patient_idx: int) -> void:
	if patient_idx < 0 or patient_idx >= waiting_patients.size():
		return
	SoundManager.play_click()
	active_patient_index = patient_idx
	minigame_done = false
	var p: Dictionary = waiting_patients[patient_idx]
	var target_room: String = String(p["room"])

	var room_dict: Dictionary = GameState.rooms[target_room]
	treat_title_lbl.text = "%s  —  %s" % [String(p["pet"]), String(room_dict["name"])]
	treat_symptom_lbl.text = "Şikayet: " + String(p["symptom"])
	treat_action_btn.disabled = true
	treat_action_btn.text = "🩺 Yukarıdaki Tedaviyi Tamamla"
	treat_admit_ward_btn.visible = false

	unlock_modal.visible = false
	ach_modal.visible = false
	if sync_modal != null:
		sync_modal.visible = false
	treat_modal.visible = true
	modal_backdrop.visible = true

	var mg_type: String = String(p.get("minigame", "pisi_pisi"))
	call_deferred("_start_active_minigame", mg_type)

func _start_active_minigame(mg_type: String) -> void:
	treat_minigame.call("start_minigame", mg_type)

func _on_minigame_progress(percent: float, hint_text: String) -> void:
	treat_progress.value = percent
	treat_diagnosis_lbl.text = hint_text

func _on_minigame_completed() -> void:
	if active_patient_index < 0 or active_patient_index >= waiting_patients.size():
		return
	minigame_done = true
	var p: Dictionary = waiting_patients[active_patient_index]
	var target_room: String = String(p["room"])
	var room_lvl: int = int(GameState.rooms[target_room]["level"])
	var recep_lvl: int = int(GameState.rooms["reception"]["level"])
	var multiplier: float = 1.0 + float(room_lvl - 1) * 0.25 + float(recep_lvl - 1) * 0.10
	var final_gold: int = int(round(float(p["base_reward"]) * multiplier))
	var final_rep: int = int(p["rep"])

	p["_calculated_gold"] = final_gold
	p["_calculated_rep"] = final_rep
	treat_action_btn.disabled = false
	treat_action_btn.text = "💰 Taburcu Et (+%d Altın  +%d ⭐)" % [final_gold, final_rep]

	# Eğer Yatar Hasta Odası açıksa ve boş yatak varsa ek yatış seçeneği göster!
	if GameState.has_free_ward_bed():
		var ward_gold: int = int(round(float(final_gold) * 1.5))
		treat_admit_ward_btn.visible = true
		treat_admit_ward_btn.text = "🛏️ Yatar Odaya Yatır (+%d 💰)" % ward_gold

func _on_transfer_treated_to_ward() -> void:
	if not minigame_done or active_patient_index < 0 or active_patient_index >= waiting_patients.size():
		return
	var p: Dictionary = waiting_patients[active_patient_index]
	var base_g: int = int(p.get("_calculated_gold", p["base_reward"]))
	var ward_gold: int = int(round(float(base_g) * 1.5))
	var ward_rep: int = int(p.get("_calculated_rep", p["rep"])) + 4

	var bed_i: int = GameState.admit_patient_to_ward(String(p["pet"]), "Tedavi sonrası gözetim ve dinlenme.", ward_gold, ward_rep)
	if bed_i >= 0:
		waiting_patients.remove_at(active_patient_index)
		active_patient_index = -1
		SoundManager.play_heal_tick(1.15)
		modal_backdrop.visible = false
		treat_modal.visible = false
		_enter_3d_room("ward")
		_spawn_floating_text("🛏️ Hasta Yatar Hasta Odası (Yatak %d)'e alındı!" % (bed_i + 1), Color("#5f783d"))

func _on_discharge_pressed() -> void:
	if not minigame_done or active_patient_index < 0 or active_patient_index >= waiting_patients.size():
		return
	var p: Dictionary = waiting_patients[active_patient_index]
	var gold: int = int(p.get("_calculated_gold", p["base_reward"]))
	var rep: int = int(p.get("_calculated_rep", p["rep"]))
	waiting_patients.remove_at(active_patient_index)
	active_patient_index = -1
	SoundManager.play_coin()
	modal_backdrop.visible = false
	treat_modal.visible = false
	GameState.add_reward(gold, rep)
	_spawn_floating_text("💰 +%d Altın  ⭐ +%d İtibar — Hasta Mutlu Taburcu Oldu!" % [gold, rep], Color("#4e7a27"))

func _pet_mascot_cat() -> void:
	SoundManager.play_purr()
	GameState.unlock_achievement("apple_charm")
	if mascot_cooldown <= 0.0:
		mascot_cooldown = 10.0
		GameState.coins += 5
		GameState.reputation += 1
		GameState.save_game()
		_refresh_all()
		_spawn_floating_text("🐱 %s mırladı: Mırrr! ♥ (+5 💰 Uğur Bonusu)" % GameState.cat_name, Color("#a3382b"))
	else:
		_spawn_floating_text("🐱 %s keyifle mırlıyor... Mırrr ♥" % GameState.cat_name, Color("#8a3a2b"))

func _spawn_floating_text(msg: String, col: Color) -> void:
	var slot: int = active_toasts
	active_toasts += 1

	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.99, 0.96, 0.89, 0.95), col, 2, 14))
	pill.anchor_left = 0.38
	pill.anchor_right = 0.88
	pill.anchor_top = 0.18
	pill.anchor_bottom = 0.235
	var y_start: float = float(slot) * 46.0
	pill.offset_top = y_start
	pill.offset_bottom = y_start
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)

	var lbl: Label = Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", col)
	pill.add_child(lbl)

	var tw: Tween = create_tween()
	tw.tween_property(pill, "offset_top", y_start - 36.0, 1.6)
	tw.parallel().tween_property(pill, "offset_bottom", y_start - 36.0, 1.6)
	tw.parallel().tween_property(pill, "modulate:a", 0.0, 1.6).set_delay(0.6)
	tw.tween_callback(func() -> void:
		active_toasts = max(0, active_toasts - 1)
		pill.queue_free()
	)

func _make_panel_style(bg_col: Color, border_col: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var st: StyleBoxFlat = StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(radius)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	return st

func _make_btn(txt: String, bg_col: Color, border_col: Color, fsize: int) -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", fsize)
	btn.add_theme_color_override("font_color", Color("#fff9ee"))
	_style_btn(btn, bg_col, border_col)
	return btn

func _style_btn(btn: Button, bg_col: Color, border_col: Color) -> void:
	var normal: StyleBoxFlat = StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = border_col
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(11)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 5
	normal.content_margin_bottom = 5

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.14)

	var disabled_st: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_st.bg_color = Color(0.55, 0.50, 0.44, 0.75)
	disabled_st.border_color = Color(0.38, 0.34, 0.30, 0.75)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("disabled", disabled_st)
