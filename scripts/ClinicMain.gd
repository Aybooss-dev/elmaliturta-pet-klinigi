extends Control

const ClinicActorsLayerScript = preload("res://scripts/ClinicActorsLayer.gd")
const TreatmentMiniGameScript = preload("res://scripts/TreatmentMiniGame.gd")
const RoomInteriorViewScript = preload("res://scripts/RoomInteriorView.gd")
const UIIconsScript = preload("res://scripts/UIIcons.gd")

const MAP_ASPECT=1.5
const ROOM_POLYGONS={
	"home":{"center":Vector2(0.503,0.143),"poly":[Vector2(0.215,0.055),Vector2(0.79,0.055),Vector2(0.79,0.238),Vector2(0.215,0.238)]},
	"lab":{"center":Vector2(0.198,0.337),"poly":[Vector2(0.07,0.249),Vector2(0.325,0.249),Vector2(0.325,0.47),Vector2(0.07,0.47)]},
	"ultrasound":{"center":Vector2(0.459,0.337),"poly":[Vector2(0.326,0.249),Vector2(0.591,0.249),Vector2(0.591,0.47),Vector2(0.326,0.47)]},
	"ward":{"center":Vector2(0.762,0.337),"poly":[Vector2(0.593,0.249),Vector2(0.932,0.249),Vector2(0.932,0.47),Vector2(0.593,0.47)]},
	"reception":{"center":Vector2(0.309,0.578),"poly":[Vector2(0.07,0.49),Vector2(0.549,0.49),Vector2(0.549,0.75),Vector2(0.07,0.75)]},
	"exam":{"center":Vector2(0.741,0.578),"poly":[Vector2(0.55,0.49),Vector2(0.932,0.49),Vector2(0.932,0.75),Vector2(0.55,0.75)]},
	"xray":{"center":Vector2(0.501,0.858),"poly":[Vector2(0.192,0.77),Vector2(0.81,0.77),Vector2(0.81,1),Vector2(0.192,1)]},
}

const FORM_THEMES: Dictionary = {
	"pisi_pisi": {
		"badge": "YABANCI CİSİM FORMU",
		"urgency": "Öncelikli",
		"card_bg": "#fff7ec",
		"card_border": "#d68910",
		"modal_bg": "#fdf6ea",
		"modal_border": "#b9770e",
		"accent": "#9c640c",
		"btn_bg": "#c87a19",
		"btn_border": "#7e4a0b",
		"btn_label": "Cımbızla Müdahale Et"
	},
	"bandage": {
		"badge": "PANSUMAN & SARGI FORMU",
		"urgency": "Normal",
		"card_bg": "#fff5f2",
		"card_border": "#cd6155",
		"modal_bg": "#fdf2ef",
		"modal_border": "#a93226",
		"accent": "#922b21",
		"btn_bg": "#b03a2e",
		"btn_border": "#6e2119",
		"btn_label": "Yarayı Sar & Pansuman Yap"
	},
	"stethoscope": {
		"badge": "KALP & SOLUNUM FORMU",
		"urgency": "Özenli",
		"card_bg": "#f3f9f1",
		"card_border": "#58995b",
		"modal_bg": "#eef7eb",
		"modal_border": "#3d7a40",
		"accent": "#2d6130",
		"btn_bg": "#468249",
		"btn_border": "#284f2a",
		"btn_label": "Stetoskopla Muayene Et"
	},
	"dental": {
		"badge": "DİŞ & AĞIZ BAKIM FORMU",
		"urgency": "Estetik & Sağlık",
		"card_bg": "#ebfbfa",
		"card_border": "#26a69a",
		"modal_bg": "#e4f8f7",
		"modal_border": "#00897b",
		"accent": "#00695c",
		"btn_bg": "#00897b",
		"btn_border": "#004d40",
		"btn_label": "Diş Taşlarını Temizle"
	},
	"vaccine": {
		"badge": "AŞI & HASSAS DOZ FORMU",
		"urgency": "Koruyucu",
		"card_bg": "#eef5fd",
		"card_border": "#4a89dc",
		"modal_bg": "#e8f1fc",
		"modal_border": "#2e6da4",
		"accent": "#1f4e79",
		"btn_bg": "#357ebd",
		"btn_border": "#1d4b75",
		"btn_label": "Doz Ayarla & Aşı Yap"
	},
	"thermometer_fever": {
		"badge": "ACİL ATEŞ & KOMPRES FORMU",
		"urgency": "ACİL VAKA!",
		"card_bg": "#fff1eb",
		"card_border": "#e74c3c",
		"modal_bg": "#fdece6",
		"modal_border": "#c0392b",
		"accent": "#a93226",
		"btn_bg": "#d35400",
		"btn_border": "#873600",
		"btn_label": "Ateşi Ölç & Düşür"
	},
	"flea_bath": {
		"badge": "PARAZİT & KÖPÜK BANYOSU",
		"urgency": "Kaşıntılı!",
		"card_bg": "#f5f0ff",
		"card_border": "#8e6cef",
		"modal_bg": "#efe9fc",
		"modal_border": "#6c47d9",
		"accent": "#512da8",
		"btn_bg": "#7c55e6",
		"btn_border": "#482999",
		"btn_label": "Damla & Köpük Banyosu"
	},
	"xray_bone": {
		"badge": "RÖNTGEN & ORTOPEDİ FORMU",
		"urgency": "ACİL KIRIK!",
		"card_bg": "#edf3f8",
		"card_border": "#2980b9",
		"modal_bg": "#e6eff7",
		"modal_border": "#1b4f72",
		"accent": "#154360",
		"btn_bg": "#1f618d",
		"btn_border": "#103652",
		"btn_label": "Röntgen Çek & Atelle"
	},
	"ultrasound_scan": {
		"badge": "CANLI ULTRASON FORMU",
		"urgency": "Uzmanlık",
		"card_bg": "#eaf9fd",
		"card_border": "#00acc1",
		"modal_bg": "#e3f6fb",
		"modal_border": "#00838f",
		"accent": "#006064",
		"btn_bg": "#0097a7",
		"btn_border": "#005662",
		"btn_label": "Ultrason Probuyla Tara"
	},
	"microscope": {
		"badge": "LABORATUVAR TAHLİL FORMU",
		"urgency": "Analiz",
		"card_bg": "#eef8f0",
		"card_border": "#43a047",
		"modal_bg": "#e8f5ea",
		"modal_border": "#2e7d32",
		"accent": "#1b5e20",
		"btn_bg": "#388e3c",
		"btn_border": "#1e5220",
		"btn_label": "Mikroskopta İncele"
	},
	"inpatient_direct": {
		"badge": "YATAR HASTA YATIŞ FORMU",
		"urgency": "Yoğun Bakım",
		"card_bg": "#fdf5e6",
		"card_border": "#8d6e63",
		"modal_bg": "#fbf3e3",
		"modal_border": "#6e472b",
		"accent": "#5d4037",
		"btn_bg": "#795548",
		"btn_border": "#4e342e",
		"btn_label": "Yatağa Yatır"
	}
}

const PATIENT_CASES: Array[Dictionary] = [
	{
		"room": "exam",
		"minigame": "thermometer_fever",
		"pet": "Tarçın (Yavru Tekir)",
		"symptom": "Kulakları ateş gibi yanıyor ve halsiz! Dijital dereceyle ateşini ölçüp buz kompresi yapmalıyız.",
		"base_reward": 52,
		"rep": 5
	},
	{
		"room": "exam",
		"minigame": "dental",
		"pet": "Köpük (Maltese Terrier)",
		"symptom": "Dişlerinde yoğun sarı tartar birikmiş, sert mama yiyemiyor. Diş fırçalama ve florür parlatma lazım!",
		"base_reward": 50,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "vaccine",
		"pet": "Mochi (Scottish Fold)",
		"symptom": "Karma aşı ve vitamin günü geldi! Ürkütmeden yeşil sakinleşme anında dozu kilitleyip şırıngayı uygula.",
		"base_reward": 48,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "flea_bath",
		"pet": "Çakıl (Jack Russell)",
		"symptom": "Orman gezisinden sonra durmadan kaşınıyor! Pirelere bitkisel damla damlatıp lavantalı köpük banyosu yaptır.",
		"base_reward": 54,
		"rep": 5
	},
	{
		"room": "xray",
		"minigame": "xray_bone",
		"pet": "Bisküvi (Corgi)",
		"symptom": "Merdivenden atlarken ön patisini burktu; röntgenle kırık hattını bulup 3 atel klipsini sabitle!",
		"base_reward": 58,
		"rep": 5
	},
	{
		"room": "exam",
		"minigame": "pisi_pisi",
		"pet": "Pamuk (Van Kedisi)",
		"symptom": "Bahçede otların arasında koşarken patisine sinsi bir Pisi Pisi Otu batmış! Topallayarak yardım bekliyor.",
		"base_reward": 45,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "stethoscope",
		"pet": "Badem (Yavru Golden)",
		"symptom": "Sabah mamasını yememiş ve biraz hırıltılı soluyor; stetoskopla kalp ve akciğer dinlemesi lazım.",
		"base_reward": 46,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "bandage",
		"pet": "Pofuduk (Cüce Tavşan)",
		"symptom": "Ön patisinde hafif sıyrık ve tozlanma var; antiseptik temizlik ve yumuşak sargı gerekiyor.",
		"base_reward": 44,
		"rep": 3
	},
	{
		"room": "exam",
		"minigame": "dental",
		"pet": "Karamel (Cocker)",
		"symptom": "Nefesi biraz ağırlaşmış ve arka azı dişlerinde plak var; ultrasonik fırçalama ve cila gerekiyor.",
		"base_reward": 52,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "thermometer_fever",
		"pet": "Mırnav (British Shorthair)",
		"symptom": "Üşütmüş ve burnu kuru; ateşini kontrol edip soğuk jel kompresle rahatlatmamız şart.",
		"base_reward": 50,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "vaccine",
		"pet": "Limon (Sultan Papağanı)",
		"symptom": "Tüy dökümü döneminde; hassas ölçekli güçlendirici vitamin enjeksiyonu yapılması gerekiyor.",
		"base_reward": 49,
		"rep": 4
	},
	{
		"room": "exam",
		"minigame": "flea_bath",
		"pet": "Boncuk (Toy Poodle)",
		"symptom": "Kıvırcık tüylerinin arasına bahçe keneleri saklanmış! Önce damla, sonra bol köpüklü banyo lazım.",
		"base_reward": 55,
		"rep": 5
	},
	{
		"room": "lab",
		"minigame": "microscope",
		"pet": "Zeytin (Smokin Kedi)",
		"symptom": "Tüylerinde bölgesel dökülme var; mikroskop merceğini odaklayıp mantar sporlarını işaretle!",
		"base_reward": 86,
		"rep": 5
	},
	{
		"room": "lab",
		"minigame": "microscope",
		"pet": "Fındık (Sevimli Pug)",
		"symptom": "Son günlerde çabuk yoruluyor; kan numunesini mikroskopta netleştirip hücreleri incele!",
		"base_reward": 92,
		"rep": 6
	},
	{
		"room": "lab",
		"minigame": "vaccine",
		"pet": "Lokum (Siyam Kedisi)",
		"symptom": "Alerji testi sonucuna göre özel hazırlanan duyarsızlaştırma aşısının tam dozda uygulanması lazım.",
		"base_reward": 94,
		"rep": 6
	},
	{
		"room": "lab",
		"minigame": "thermometer_fever",
		"pet": "Mars (Beagle)",
		"symptom": "Enfeksiyon kaynaklı ani ateş yükselmesi var; laboratuvar gözleminde ateşini hızla düşürmeliyiz!",
		"base_reward": 90,
		"rep": 6
	},
	{
		"room": "lab",
		"minigame": "flea_bath",
		"pet": "Gofret (Pomeranian)",
		"symptom": "Deri kazıntısında yoğun dış parazit saptandı; medikal şampuanla köpük kürünü uygula!",
		"base_reward": 95,
		"rep": 6
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "Bulut (İran Kedisi)",
		"symptom": "Operasyon sonrası Yatar Hasta Odası'nda sıcak yatakta serum ve mama bakımına ihtiyacı var.",
		"base_reward": 175,
		"rep": 11
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "Paşa (Emektar Kangal)",
		"symptom": "Yorgun düşmüş, Yatar Hasta Odası'nda dinlenip düzenli gözetim altında toparlanması gerekiyor.",
		"base_reward": 195,
		"rep": 12
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "Maya (Labrador)",
		"symptom": "Bozuk bir şey yemiş; mide rahatlatıcı tedavi sonrası Yatar Hasta Odası'nda serum takibi gerekiyor.",
		"base_reward": 185,
		"rep": 11
	},
	{
		"room": "ward",
		"minigame": "inpatient_direct",
		"pet": "Poyraz (Sibirya Kurdu)",
		"symptom": "Sıvı kaybı var; serin ve sakin yatakta serum desteğiyle dinlenmesi şart.",
		"base_reward": 200,
		"rep": 12
	},
	{
		"room": "ultrasound",
		"minigame": "ultrasound_scan",
		"pet": "Şeftali (Sarman Anne Adayı)",
		"symptom": "Yavruların sağlık kontrolü için ultrason probunu karında gezdirip 3 kalp atışını yakala!",
		"base_reward": 155,
		"rep": 9
	},
	{
		"room": "xray",
		"minigame": "xray_bone",
		"pet": "Korsan (Terrier)",
		"symptom": "Bahçe duvarından atlarken arka bacağını incitmiş; dijital röntgen taraması ve ortopedik atel lazım!",
		"base_reward": 165,
		"rep": 10
	},
	{
		"room": "ultrasound",
		"minigame": "ultrasound_scan",
		"pet": "Sütlaç (Ankara Kedisi)",
		"symptom": "Yuttuğu küçük plastik topu bulmak için karın bölgesini ultrason probuyla detaylıca tara!",
		"base_reward": 158,
		"rep": 9
	},
	{
		"room": "xray",
		"minigame": "xray_bone",
		"pet": "Duman (Rus Mavisi)",
		"symptom": "Pati tarak kemiğinde çatlak şüphesi var; röntgen merceğiyle kırığı bulup 3 noktadan sabitle!",
		"base_reward": 168,
		"rep": 10
	}
]

var clinic_tex: Texture2D
var top_bar: PanelContainer
var quest_bar: PanelContainer
var left_panel: PanelContainer
var map_frame: PanelContainer

var map_holder: Control
var map_tex_rect: TextureRect
var overlay_canvas: Control
var actors_layer: Control
var room_interior_view: Control

var hud_info_lbl: Label
var ach_top_btn: Button
var sound_btn: Button
var quest_banner_lbl: Label
var patient_scroll: ScrollContainer
var patient_list_box: BoxContainer
var call_patient_btn: Button

var is_portrait_mode: bool = false
var room_badges: Dictionary = {}
var hovered_room: String = ""

var waiting_patients: Array[Dictionary] = []
var recent_minigames: Array[String] = []
var recent_pets: Array[String] = []
var case_serial_counter: int = 100
var first_patient_spawned: bool = false
var spawn_timer: Timer
var mascot_cooldown: float = 0.0
var active_toasts: int = 0
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# Modallar
var modal_backdrop: ColorRect
var unlock_modal: PanelContainer
var unlock_modal_title: Label
var unlock_modal_desc: Label
var unlock_modal_status: Label
var unlock_modal_btn: Button
var pending_unlock_room: String = ""

var treat_modal: PanelContainer
var treat_form_banner: PanelContainer
var treat_form_badge_lbl: Label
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
	GameState.use_role("female")
	for patient in GameState.waiting_queue:
		if patient is Dictionary:waiting_patients.append(patient)
	GameState.waiting_queue=waiting_patients
	GameState.report_ready.connect(_show_day_report)
	clinic_tex = GameState.load_art_texture("res://assets/images/house.png")

	_build_ui()
	resized.connect(_apply_responsive_layout)
	GameState.state_changed.connect(_refresh_all)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)

	spawn_timer = Timer.new()
	spawn_timer.wait_time = 7.0
	spawn_timer.autostart = true
	spawn_timer.timeout.connect(_on_spawn_timer)
	add_child(spawn_timer)

	_apply_responsive_layout()
	_refresh_all()
	if GameState.is_clinic_ready_for_patients() and waiting_patients.is_empty():
		_spawn_patient(false)

func _process(delta: float) -> void:
	if mascot_cooldown > 0.0:
		mascot_cooldown = maxf(0.0, mascot_cooldown - delta)
	GameState.tick_ward_recovery(delta)

func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = Color("#e7dac2")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# 1. ÜST BİLGİ ÇUBUĞU (HUD)
	top_bar = PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#f8f0e2"), Color("#785233"), 3, 14))
	add_child(top_bar)

	var top_hbox: HBoxContainer = HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 8)
	top_bar.add_child(top_hbox)

	var apple_icon: TextureRect = TextureRect.new()
	apple_icon.texture = UIIconsScript.get_icon("apple", 24)
	apple_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	top_hbox.add_child(apple_icon)

	var title_lbl: Label = Label.new()
	title_lbl.text = "Elmalıturta"
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.add_theme_color_override("font_color", Color("#9a2f23"))
	top_hbox.add_child(title_lbl)

	hud_info_lbl = Label.new()
	hud_info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud_info_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	hud_info_lbl.add_theme_font_size_override("font_size", 16)
	hud_info_lbl.add_theme_color_override("font_color", Color("#3f2818"))
	top_hbox.add_child(hud_info_lbl)

	ach_top_btn = _make_btn("0/7", Color("#b57c24"), Color("#6e4910"), 14, "medal")
	ach_top_btn.tooltip_text = "Klinik Kazanımları ve Rozetler"
	ach_top_btn.pressed.connect(_open_achievements_modal)
	top_hbox.add_child(ach_top_btn)

	var sync_top_btn: Button = _make_btn("Aktar", Color("#4a6b82"), Color("#2b4152"), 14, "sync")
	sync_top_btn.pressed.connect(_open_sync_modal)
	top_hbox.add_child(sync_top_btn)

	var pet_cat_top_btn: Button = _make_btn(GameState.cat_name, Color("#a3382b"), Color("#611d15"), 14, "cat")
	pet_cat_top_btn.pressed.connect(_pet_mascot_cat)
	top_hbox.add_child(pet_cat_top_btn)

	sound_btn = _make_btn("Ses", Color("#5f783d"), Color("#3c4e24"), 14, "sound")
	sound_btn.pressed.connect(_on_toggle_sound)
	top_hbox.add_child(sound_btn)

	var menu_btn: Button = _make_btn("Menü", Color("#7b5a3e"), Color("#4f3825"), 14)
	menu_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		GameState.save_game()
		get_tree().change_scene_to_file("res://scenes/CharacterSelect.tscn")
	)
	top_hbox.add_child(menu_btn)
	var report_btn=_make_btn("Gün sonu",Color("#626337"),Color("#473e25"),14)
	report_btn.pressed.connect(func():
		if not GameState.last_report.is_empty():_show_day_report(GameState.last_report)
		else:_show_day_report({"day":GameState.day,"patients":GameState.daily_patients,"gold":GameState.daily_gold,"rep":GameState.daily_rep,"waiting":waiting_patients.size(),"ward":GameState.get_occupied_ward_count()})
	)
	top_hbox.add_child(report_btn)

	# 2. GÖREV / REHBER ŞERİDİ
	quest_bar = PanelContainer.new()
	quest_bar.add_theme_stylebox_override("panel", _make_panel_style(Color("#fdf7ea"), Color("#a57c52"), 2, 12))
	add_child(quest_bar)

	quest_banner_lbl = Label.new()
	quest_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quest_banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quest_banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	quest_banner_lbl.add_theme_font_size_override("font_size", 14)
	quest_banner_lbl.add_theme_color_override("font_color", Color("#54361f"))
	quest_bar.add_child(quest_banner_lbl)

	# 3. BEKLEYEN HASTALAR PANELİ (Masaüstünde Solda, Dikey Telefonda Altta!)
	left_panel = PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color("#f8f0e2"), Color("#785233"), 3, 16))
	add_child(left_panel)

	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 6)
	left_panel.add_child(left_vbox)

	var q_head: HBoxContainer = HBoxContainer.new()
	q_head.alignment = BoxContainer.ALIGNMENT_CENTER
	q_head.add_theme_constant_override("separation", 8)
	left_vbox.add_child(q_head)

	var paw_ic: TextureRect = TextureRect.new()
	paw_ic.texture = UIIconsScript.get_icon("paw", 20)
	paw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	q_head.add_child(paw_ic)

	var queue_title: Label = Label.new()
	queue_title.text = "Bekleyen Hastalar"
	queue_title.add_theme_font_size_override("font_size", 18)
	queue_title.add_theme_color_override("font_color", Color("#8e2f23"))
	q_head.add_child(queue_title)

	call_patient_btn = _make_btn("+ Hasta Çağır", Color("#5f783d"), Color("#3e5026"), 14)
	call_patient_btn.pressed.connect(_on_manual_call_patient)
	q_head.add_child(call_patient_btn)

	patient_scroll = ScrollContainer.new()
	patient_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	patient_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vbox.add_child(patient_scroll)

	patient_list_box = VBoxContainer.new()
	patient_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	patient_list_box.add_theme_constant_override("separation", 8)
	patient_scroll.add_child(patient_list_box)

	# 4. ANA HARİTA VE 3D ODA ALANI
	map_frame = PanelContainer.new()
	map_frame.add_theme_stylebox_override("panel", _make_panel_style(Color("#dfd0b4"), Color("#785233"), 3, 16))
	add_child(map_frame)

	var right_stack: Control = Control.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_frame.add_child(right_stack)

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
		var badge: Button = _make_btn("", Color("#5e432d"), Color("#362416"), 12)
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

# TELEFON (DİKEY & YATAY) VE MASAÜSTÜ TAM DUYARLI (RESPONSIVE) YERLEŞİM!
func _apply_responsive_layout() -> void:
	if top_bar == null:
		return
	var portrait: bool = (size.y > size.x * 1.02)
	var orientation_changed: bool = (portrait != is_portrait_mode)
	is_portrait_mode = portrait

	top_bar.anchor_left = 0.01
	top_bar.anchor_right = 0.99
	top_bar.anchor_top = 0.008
	top_bar.anchor_bottom = 0.078 if not portrait else 0.072

	quest_bar.anchor_left = 0.01
	quest_bar.anchor_right = 0.99
	quest_bar.anchor_top = 0.086 if not portrait else 0.078
	quest_bar.anchor_bottom = 0.145 if not portrait else 0.138

	if portrait:
		# Dikey Telefon Modu: Üstte tam genişlik Harita / 3D Oda, Altta yatay Hasta Kartları!
		map_frame.anchor_left = 0.012
		map_frame.anchor_right = 0.988
		map_frame.anchor_top = 0.145
		map_frame.anchor_bottom = 0.695

		left_panel.anchor_left = 0.012
		left_panel.anchor_right = 0.988
		left_panel.anchor_top = 0.705
		left_panel.anchor_bottom = 0.992
	else:
		# Yatay Telefon / Tablet / Masaüstü Modu
		left_panel.anchor_left = 0.01
		left_panel.anchor_right = 0.255
		left_panel.anchor_top = 0.155
		left_panel.anchor_bottom = 0.988

		map_frame.anchor_left = 0.265
		map_frame.anchor_right = 0.99
		map_frame.anchor_top = 0.155
		map_frame.anchor_bottom = 0.988

	# Modal pencereleri dikey telefonda daha geniş yap
	if treat_modal != null:
		treat_modal.anchor_left = 0.03 if portrait else 0.18
		treat_modal.anchor_right = 0.97 if portrait else 0.84
		unlock_modal.anchor_left = 0.06 if portrait else 0.28
		unlock_modal.anchor_right = 0.94 if portrait else 0.72
		ach_modal.anchor_left = 0.05 if portrait else 0.20
		ach_modal.anchor_right = 0.95 if portrait else 0.80
		sync_modal.anchor_left = 0.05 if portrait else 0.22
		sync_modal.anchor_right = 0.95 if portrait else 0.78

	if orientation_changed:
		_swap_patient_box_orientation()
		_rebuild_patient_cards()

	call_deferred("_layout_room_overlays")

func _swap_patient_box_orientation() -> void:
	if patient_list_box != null:
		patient_list_box.queue_free()
	if is_portrait_mode:
		var hb: HBoxContainer = HBoxContainer.new()
		hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 10)
		patient_scroll.add_child(hb)
		patient_list_box = hb
	else:
		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 8)
		patient_scroll.add_child(vb)
		patient_list_box = vb

func _build_modals() -> void:
	modal_backdrop = ColorRect.new()
	modal_backdrop.color = Color(0.12, 0.08, 0.05, 0.62)
	modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	modal_backdrop.visible = false
	add_child(modal_backdrop)

	# 1. KİLİTLİ ODA AÇMA MODALI
	unlock_modal = PanelContainer.new()
	unlock_modal.anchor_left = 0.28
	unlock_modal.anchor_top = 0.26
	unlock_modal.anchor_right = 0.72
	unlock_modal.anchor_bottom = 0.70
	unlock_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#6e472b"), 4, 20))
	unlock_modal.visible = false
	modal_backdrop.add_child(unlock_modal)

	var um_vbox: VBoxContainer = VBoxContainer.new()
	um_vbox.add_theme_constant_override("separation", 14)
	unlock_modal.add_child(um_vbox)

	unlock_modal_title = Label.new()
	unlock_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_title.add_theme_font_size_override("font_size", 23)
	unlock_modal_title.add_theme_color_override("font_color", Color("#962f23"))
	um_vbox.add_child(unlock_modal_title)

	unlock_modal_desc = Label.new()
	unlock_modal_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	unlock_modal_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_desc.add_theme_font_size_override("font_size", 17)
	unlock_modal_desc.add_theme_color_override("font_color", Color("#47301e"))
	um_vbox.add_child(unlock_modal_desc)

	unlock_modal_status = Label.new()
	unlock_modal_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	unlock_modal_status.add_theme_font_size_override("font_size", 17)
	unlock_modal_status.add_theme_color_override("font_color", Color("#5c7439"))
	um_vbox.add_child(unlock_modal_status)

	var um_spacer: Control = Control.new()
	um_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	um_vbox.add_child(um_spacer)

	var um_btns: HBoxContainer = HBoxContainer.new()
	um_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	um_btns.add_theme_constant_override("separation", 14)
	um_vbox.add_child(um_btns)

	unlock_modal_btn = _make_btn("Kilidi Aç ve İçeri Gir", Color("#5f783d"), Color("#3c4e24"), 17, "coin")
	unlock_modal_btn.custom_minimum_size = Vector2(220.0, 44.0)
	unlock_modal_btn.pressed.connect(_on_unlock_room_confirmed)
	um_btns.add_child(unlock_modal_btn)

	var um_close: Button = _make_btn("Vazgeç", Color("#8a6a4f"), Color("#56402e"), 16)
	um_close.custom_minimum_size = Vector2(110.0, 44.0)
	um_close.pressed.connect(_close_modals)
	um_btns.add_child(um_close)

	# 2. TEDAVİ MİNİ OYUN MODALI
	treat_modal = PanelContainer.new()
	treat_modal.anchor_left = 0.18
	treat_modal.anchor_top = 0.10
	treat_modal.anchor_right = 0.84
	treat_modal.anchor_bottom = 0.90
	treat_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#6e472b"), 4, 20))
	treat_modal.visible = false
	modal_backdrop.add_child(treat_modal)

	var tr_vbox: VBoxContainer = VBoxContainer.new()
	tr_vbox.add_theme_constant_override("separation", 8)
	treat_modal.add_child(tr_vbox)

	treat_form_banner = PanelContainer.new()
	treat_form_banner.add_theme_stylebox_override("panel", _make_panel_style(Color("#962f23"), Color("#5e1912"), 2, 10))
	tr_vbox.add_child(treat_form_banner)

	treat_form_badge_lbl = Label.new()
	treat_form_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_form_badge_lbl.add_theme_font_size_override("font_size", 13)
	treat_form_badge_lbl.add_theme_color_override("font_color", Color("#ffffff"))
	treat_form_banner.add_child(treat_form_badge_lbl)

	treat_title_lbl = Label.new()
	treat_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_title_lbl.add_theme_font_size_override("font_size", 21)
	treat_title_lbl.add_theme_color_override("font_color", Color("#962f23"))
	tr_vbox.add_child(treat_title_lbl)

	treat_symptom_lbl = Label.new()
	treat_symptom_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	treat_symptom_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_symptom_lbl.add_theme_font_size_override("font_size", 15)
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
	treat_progress.custom_minimum_size = Vector2(0.0, 20.0)
	tr_vbox.add_child(treat_progress)

	treat_diagnosis_lbl = Label.new()
	treat_diagnosis_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	treat_diagnosis_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	treat_diagnosis_lbl.add_theme_font_size_override("font_size", 15)
	treat_diagnosis_lbl.add_theme_color_override("font_color", Color("#4e6b2c"))
	tr_vbox.add_child(treat_diagnosis_lbl)

	var tr_btns: HBoxContainer = HBoxContainer.new()
	tr_btns.alignment = BoxContainer.ALIGNMENT_CENTER
	tr_btns.add_theme_constant_override("separation", 10)
	tr_vbox.add_child(tr_btns)

	treat_action_btn = _make_btn("Taburcu Et", Color("#5f783d"), Color("#3c4e24"), 15, "coin")
	treat_action_btn.custom_minimum_size = Vector2(210.0, 42.0)
	treat_action_btn.disabled = true
	treat_action_btn.pressed.connect(_on_discharge_pressed)
	tr_btns.add_child(treat_action_btn)

	treat_admit_ward_btn = _make_btn("Yatar Odaya Yatır (+%50)", Color("#b56727"), Color("#703c11"), 14, "bed")
	treat_admit_ward_btn.custom_minimum_size = Vector2(210.0, 42.0)
	treat_admit_ward_btn.visible = false
	treat_admit_ward_btn.pressed.connect(_on_transfer_treated_to_ward)
	tr_btns.add_child(treat_admit_ward_btn)

	var tr_close: Button = _make_btn("Beklet", Color("#8a6a4f"), Color("#56402e"), 15)
	tr_close.custom_minimum_size = Vector2(85.0, 42.0)
	tr_close.pressed.connect(_close_modals)
	tr_btns.add_child(tr_close)

	# 3. KAZANIMLAR MODALI
	ach_modal = PanelContainer.new()
	ach_modal.anchor_left = 0.20
	ach_modal.anchor_top = 0.12
	ach_modal.anchor_right = 0.80
	ach_modal.anchor_bottom = 0.88
	ach_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#8c6223"), 4, 20))
	ach_modal.visible = false
	modal_backdrop.add_child(ach_modal)

	var ac_vbox: VBoxContainer = VBoxContainer.new()
	ac_vbox.add_theme_constant_override("separation", 10)
	ach_modal.add_child(ac_vbox)

	var ac_title: Label = Label.new()
	ac_title.text = "Klinik Kazanımları ve Hekimlik Rozetleri"
	ac_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ac_title.add_theme_font_size_override("font_size", 22)
	ac_title.add_theme_color_override("font_color", Color("#962f23"))
	ac_vbox.add_child(ac_title)

	var ac_scroll: ScrollContainer = ScrollContainer.new()
	ac_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ac_vbox.add_child(ac_scroll)

	ach_list_vbox = VBoxContainer.new()
	ach_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ach_list_vbox.add_theme_constant_override("separation", 8)
	ac_scroll.add_child(ach_list_vbox)

	var ac_close: Button = _make_btn("Kapat", Color("#7b5a3e"), Color("#4b3522"), 16)
	ac_close.custom_minimum_size = Vector2(130.0, 40.0)
	ac_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ac_close.pressed.connect(_close_modals)
	ac_vbox.add_child(ac_close)

	# 4. CİHAZLAR ARASI AKTARIM MODALI
	sync_modal = PanelContainer.new()
	sync_modal.anchor_left = 0.22
	sync_modal.anchor_top = 0.20
	sync_modal.anchor_right = 0.78
	sync_modal.anchor_bottom = 0.80
	sync_modal.add_theme_stylebox_override("panel", _make_panel_style(Color("#fbf3e3"), Color("#4a6b82"), 4, 20))
	sync_modal.visible = false
	modal_backdrop.add_child(sync_modal)

	var sy_vbox: VBoxContainer = VBoxContainer.new()
	sy_vbox.add_theme_constant_override("separation", 10)
	sync_modal.add_child(sy_vbox)

	var sy_title: Label = Label.new()
	sy_title.text = "Telefon / Mac / PC Arası Kliniği Aktar"
	sy_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sy_title.add_theme_font_size_override("font_size", 21)
	sy_title.add_theme_color_override("font_color", Color("#2d4c63"))
	sy_vbox.add_child(sy_title)

	var sy_lbl1: Label = Label.new()
	sy_lbl1.text = "1) Bu cihazdaki kliniğini kopyalamak için:"
	sy_lbl1.add_theme_color_override("font_color", Color("#47301e"))
	sy_vbox.add_child(sy_lbl1)

	var exp_row: HBoxContainer = HBoxContainer.new()
	exp_row.add_theme_constant_override("separation", 8)
	sy_vbox.add_child(exp_row)

	sync_export_box = LineEdit.new()
	sync_export_box.editable = false
	sync_export_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	exp_row.add_child(sync_export_box)

	var copy_btn: Button = _make_btn("Kodu Kopyala", Color("#4a6b82"), Color("#2b4152"), 14, "sync")
	copy_btn.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(sync_export_box.text)
		SoundManager.play_heal_tick(1.1)
		sync_status_lbl.text = "Kayıt kodu kopyalandı!"
	)
	exp_row.add_child(copy_btn)

	var sy_lbl2: Label = Label.new()
	sy_lbl2.text = "2) Başka cihazdan aldığın kodu buraya yapıştır:"
	sy_lbl2.add_theme_color_override("font_color", Color("#47301e"))
	sy_vbox.add_child(sy_lbl2)

	var imp_row: HBoxContainer = HBoxContainer.new()
	imp_row.add_theme_constant_override("separation", 8)
	sy_vbox.add_child(imp_row)

	sync_import_box = LineEdit.new()
	sync_import_box.placeholder_text = "ETK1:... ile başlayan kodu yapıştır"
	sync_import_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	imp_row.add_child(sync_import_box)

	var load_code_btn: Button = _make_btn("Yükle »", Color("#5f783d"), Color("#3c4e24"), 14, "check")
	load_code_btn.pressed.connect(func() -> void:
		if GameState.import_save_code(sync_import_box.text):
			SoundManager.play_unlock()
			_close_modals()
			_exit_room_to_map()
			_spawn_floating_text("Klinik Kaydı Başarıyla Yüklendi!", Color("#4e7a27"))
		else:
			sync_status_lbl.text = "! Geçersiz kayıt kodu!"
	)
	imp_row.add_child(load_code_btn)

	sync_status_lbl = Label.new()
	sync_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sync_status_lbl.add_theme_color_override("font_color", Color("#4e6b2c"))
	sy_vbox.add_child(sync_status_lbl)

	var sy_close: Button = _make_btn("Kapat", Color("#7b5a3e"), Color("#4b3522"), 15)
	sy_close.custom_minimum_size = Vector2(120.0, 38.0)
	sy_close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sy_close.pressed.connect(_close_modals)
	sy_vbox.add_child(sy_close)

func _on_toggle_sound() -> void:
	var is_muted: bool = SoundManager.toggle_mute()
	sound_btn.text = "Sessiz" if is_muted else "Ses"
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
		if room_id=="home":continue
		var r: Dictionary = GameState.rooms[room_id]
		var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
		var is_hover: bool = (hovered_room == room_id)
		var is_unlocked: bool = bool(r["unlocked"])
		var is_cleaned: bool = bool(r["cleaned"])

		if not is_unlocked:
			# Detayları öldürmeyen zarif yarı saydam sepya kilit örtüsü
			var col: Color = Color(0.22, 0.16, 0.12, 0.44 if not is_hover else 0.30)
			overlay_canvas.draw_colored_polygon(poly, col)
			_draw_poly_outline(poly, Color("#d4b483"), 2.2)
		elif not is_cleaned:
			# Resmi soldurmayan hafif sıcak kehribar çerçeve!
			var dust_col: Color = Color(0.65, 0.52, 0.34, 0.24 if not is_hover else 0.14)
			overlay_canvas.draw_colored_polygon(poly, dust_col)
			_draw_poly_outline(poly, Color("#ffd166"), 2.8)
		else:
			if is_hover:
				overlay_canvas.draw_colored_polygon(poly, Color(1.0, 0.95, 0.76, 0.16))
				_draw_poly_outline(poly, Color("#ffd97d"), 3.2)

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
		var over_cat: bool = bool(actors_layer.call("update_cat_hover", mm.position))
		var found: String = ""
		for r_key: Variant in ROOM_POLYGONS.keys():
			var room_id: String = String(r_key)
			var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
			if Geometry2D.is_point_in_polygon(mm.position, poly):
				found = room_id
				break
		if found != hovered_room:
			hovered_room = found
			overlay_canvas.queue_redraw()
		overlay_canvas.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (found != "" or over_cat) else Control.CURSOR_ARROW
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if bool(actors_layer.call("try_pet_cat_at", mb.position)):
				return
			for r_key: Variant in ROOM_POLYGONS.keys():
				var room_id: String = String(r_key)
				var poly: PackedVector2Array = _get_room_screen_polygon(room_id, map_rect)
				if Geometry2D.is_point_in_polygon(mb.position, poly):
					_on_room_clicked(room_id)
					break

func _on_room_clicked(room_id: String) -> void:
	if room_id=="home":
		_go_home()
		return
	SoundManager.play_click()
	var r: Dictionary = GameState.rooms[room_id]
	if not bool(r["unlocked"]):
		_open_unlock_modal(room_id)
	else:
		_enter_3d_room(room_id)

func _enter_3d_room(room_id: String, patient_index: int = -1) -> void:
	GameState.use_role("male" if room_id in ["lab", "xray"] else "female")
	actors_layer.call("command_doctor_to_room", room_id)
	var pet_for_room: String = _find_waiting_pet_for_room(room_id)
	map_holder.visible = false
	room_interior_view.visible = true
	room_interior_view.call("enter_room", room_id, pet_for_room if patient_index < 0 else String(waiting_patients[patient_index]["pet"]), _is_xray(room_id, patient_index))

func _exit_room_to_map() -> void:
	GameState.use_role("female")
	room_interior_view.visible = false
	map_holder.visible = true
	_refresh_all()

func _is_xray(room_id: String, idx: int = -1) -> bool:
	if room_id=="xray":return true
	if idx >= 0:
		return waiting_patients[idx].get("minigame") == "xray_bone"
	for patient: Dictionary in waiting_patients:
		if patient["room"] == room_id:
			return patient.get("minigame") == "xray_bone"
	return false

func _find_waiting_pet_for_room(room_id: String) -> String:
	for p: Dictionary in waiting_patients:
		if String(p["room"]) == room_id:
			return String(p["pet"])
	return ""

func _open_unlock_modal(room_id: String) -> void:
	pending_unlock_room = room_id
	var r: Dictionary = GameState.rooms[room_id]
	var cost: int = int(r["unlock_cost"])
	unlock_modal_title.text = String(r["name"])
	unlock_modal_desc.text = String(r["desc"]) + "\n\nKilidi açtığında odanın 3 boyutlu içine girip tozlarını süpürerek hizmete açabilirsin!"
	unlock_modal_status.text = "Açma Bedeli: %d Altın  |  Mevcut Altının: %d Altın" % [cost, GameState.coins]
	unlock_modal_btn.text = "Kilidi Aç ve Odaya Gir (%d)" % cost
	unlock_modal_btn.disabled = (GameState.coins < cost)

	treat_modal.visible = false
	ach_modal.visible = false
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
		_spawn_floating_text("+ Oda Kilidi Açıldı! Şimdi içerideki tozları süpür!", Color("#5f783d"))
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
		var screen_pt: Vector2 = map_rect.position + Vector2(center_norm.x * map_rect.size.x, (center_norm.y - 0.04) * map_rect.size.y)
		badge.reset_size()
		var bsize: Vector2 = badge.get_combined_minimum_size()
		var scale_factor=clampf(map_rect.size.x*.24/maxf(1,bsize.x),.48,1.)
		badge.scale=Vector2.ONE*scale_factor
		badge.position = screen_pt - bsize * 0.5 * scale_factor
		badge.size = bsize

	overlay_canvas.queue_redraw()

func _refresh_all() -> void:
	var ward_occ: int = GameState.get_occupied_ward_count()
	var ward_txt: String = " • Yatan %d/8" % ward_occ if bool(GameState.rooms["ward"]["cleaned"]) else ""
	if is_portrait_mode:
		hud_info_lbl.text = "Gün %d • %d Altın • %d İtibar" % [GameState.day, GameState.coins, GameState.reputation]
	else:
		hud_info_lbl.text = "%s • Gün %d • %d Altın • %d İtibar%s" % [
			GameState.doctor_name,
			GameState.day,
			GameState.coins,
			GameState.reputation,
			ward_txt
		]
	ach_top_btn.text = "%d/%d" % [GameState.unlocked_achievements.size(), GameState.ACHIEVEMENT_DEFS.size()]

	# Dar odalardan taşmayan kompakt, ikonlu harita rozetleri!
	for r_key: Variant in room_badges.keys():
		var room_id: String = String(r_key)
		if room_id=="home":
			room_badges[room_id].text="Çatı katı · Evim"
			_style_btn(room_badges[room_id],Color("#923127"),Color("#502b1c"))
			continue
		var r: Dictionary = GameState.rooms[room_id]
		var badge: Button = room_badges[room_id]
		var short_name: String = _compact_badge_name(room_id)
		var is_unlocked: bool = bool(r["unlocked"])
		var is_cleaned: bool = bool(r["cleaned"])

		if not is_unlocked:
			badge.icon = UIIconsScript.get_icon("lock", 16)
			badge.text = "%s (%d)" % [short_name, int(r["unlock_cost"])]
			_style_btn(badge, Color(0.28, 0.21, 0.16, 0.92), Color("#d4b483"))
		elif not is_cleaned:
			badge.icon = UIIconsScript.get_icon("broom", 16)
			badge.text = "%s • Süpür" % short_name
			_style_btn(badge, Color("#a36b26"), Color("#5e3c12"))
		else:
			if room_id == "ward":
				badge.icon = UIIconsScript.get_icon("bed", 16)
				var ready_c: int = GameState.get_ready_to_discharge_ward_count()
				badge.text = "%s (%d Hazır!)" % [short_name, ready_c] if ready_c > 0 else "%s %d/8" % [short_name, ward_occ]
			else:
				badge.icon = UIIconsScript.get_icon("door", 16)
				badge.text = "%s Sv.%d" % [short_name, int(r["level"])]
			_style_btn(badge, Color(0.32, 0.46, 0.22, 0.92), Color("#233316"))

	if not bool(GameState.rooms["reception"]["cleaned"]):
		quest_banner_lbl.text = "Görev 1/2: Haritada 'Resepsiyon'a dokunup 3D odanın içine gir ve tozları süpür!"
	elif not bool(GameState.rooms["exam"]["cleaned"]):
		quest_banner_lbl.text = "Görev 2/2: Şimdi 'Muayene' odasının içine girip 3D toz kümelerini süpür ve ilk hastanı karşıla!"
	elif not bool(GameState.rooms["lab"]["unlocked"]):
		quest_banner_lbl.text = "Hedef: Patiye batan pisi pisi otlarını çıkar, kazanımları topla ve 140 Altın ile 'Lab' odasını aç!"
	elif not bool(GameState.rooms["ward"]["unlocked"]):
		quest_banner_lbl.text = "Hedef: 220 Altın biriktirerek 8 yataklı 'Yatar Hasta Odası'nı hizmete aç!"
	elif not bool(GameState.rooms["ultrasound"]["unlocked"]):
		quest_banner_lbl.text = "Hedef: Son kilitli oda olan 'Ultrason'u (320 Altın) açarak Başhekim rozetini kazan!"
	else:
		quest_banner_lbl.text = "Elmalıturta Pet Kliniği tam kapasite! Odaların içine girip gezebilir ve tüm kazanımları tamamlayabilirsin!"

	if GameState.is_clinic_ready_for_patients() and not first_patient_spawned and waiting_patients.is_empty():
		_spawn_patient(true)

	if room_interior_view != null and room_interior_view.visible:
		var cur_r: String = String(room_interior_view.get("current_room_id"))
		room_interior_view.call("set_room_patient_label", _find_waiting_pet_for_room(cur_r), _is_xray(cur_r))

	call_patient_btn.disabled = (not GameState.is_clinic_ready_for_patients()) or (waiting_patients.size() >= 4)
	_rebuild_patient_cards()
	call_deferred("_layout_room_overlays")

func _compact_badge_name(room_id: String) -> String:
	match room_id:
		"reception": return "Resepsiyon"
		"exam": return "Muayene"
		"xray": return "Röntgen"
		"lab": return "Lab"
		"ultrasound": return "Ultrason"
		"ward": return "Yatış"
	return room_id

func _short_room_name(room_id: String) -> String:
	match room_id:
		"reception": return "Resepsiyon"
		"exam": return "Muayene"
		"xray": return "Röntgen"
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

func _on_achievement_unlocked(_ach_id: String, ach_data: Dictionary) -> void:
	SoundManager.play_unlock()
	var bonus: int = int(ach_data.get("bonus", 0))
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_panel_style(Color("#fff8e3"), Color("#c98a18"), 4, 16))
	card.anchor_left = 0.15 if is_portrait_mode else 0.28
	card.anchor_right = 0.85 if is_portrait_mode else 0.78
	card.anchor_top = 0.04
	card.anchor_bottom = 0.16
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var t_lbl: Label = Label.new()
	t_lbl.text = "YENİ KAZANIM: %s (+%d Altın!)" % [String(ach_data["title"]), bonus]
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t_lbl.add_theme_font_size_override("font_size", 18)
	t_lbl.add_theme_color_override("font_color", Color("#9c3022"))
	vb.add_child(t_lbl)

	var d_lbl: Label = Label.new()
	d_lbl.text = String(ach_data["desc"])
	d_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_lbl.add_theme_font_size_override("font_size", 14)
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

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		row.add_child(hb)

		var ic: TextureRect = TextureRect.new()
		var ic_name: String = String(info.get("icon", "medal")) if earned else "lock"
		ic.texture = UIIconsScript.get_icon(ic_name, 26)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hb.add_child(ic)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(vb)

		var tl: Label = Label.new()
		var prefix: String = "[Açık] " if earned else ""
		tl.text = "%s%s (Ödül: +%d Altın)" % [prefix, String(info["title"]), int(info["bonus"])]
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", Color("#8e2c21") if earned else Color("#6b5c4c"))
		vb.add_child(tl)

		var dl: Label = Label.new()
		dl.text = String(info["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", Color("#4a3321") if earned else Color("#786a5c"))
		vb.add_child(dl)

	unlock_modal.visible = false
	treat_modal.visible = false
	sync_modal.visible = false
	ach_modal.visible = true
	modal_backdrop.visible = true

func _on_spawn_timer() -> void:
	if not GameState.is_clinic_ready_for_patients():
		return
	if waiting_patients.size() < 3:
		_spawn_patient(true)

func _on_manual_call_patient() -> void:
	if GameState.is_clinic_ready_for_patients() and waiting_patients.size() < 4:
		_spawn_patient(true)

func _get_form_theme(mg_type: String) -> Dictionary:
	if FORM_THEMES.has(mg_type):
		return FORM_THEMES[mg_type] as Dictionary
	return FORM_THEMES["pisi_pisi"] as Dictionary

func _spawn_patient(ring_bell: bool = true) -> void:
	var active_rooms: Array[String] = GameState.get_unlocked_clean_rooms()
	if active_rooms.is_empty():
		return

	first_patient_spawned = true
	var existing_pets: Array[String] = []
	var existing_mgs: Array[String] = []
	for wp: Dictionary in waiting_patients:
		existing_pets.append(String(wp["pet"]).strip_edges())
		existing_mgs.append(String(wp.get("minigame", "")))

	var fresh_both: Array[Dictionary] = []
	var diff_mg_only: Array[Dictionary] = []
	var eligible_all: Array[Dictionary] = []

	for c: Dictionary in PATIENT_CASES:
		var r_need: String = String(c["room"])
		if r_need == "ward" and not GameState.has_free_ward_bed():
			continue
		if not active_rooms.has(r_need):
			continue
		eligible_all.append(c)
		var pet_key: String = String(c["pet"]).strip_edges()
		var mg_key: String = String(c.get("minigame", "pisi_pisi"))
		if existing_pets.has(pet_key):
			continue
		if not existing_mgs.has(mg_key):
			diff_mg_only.append(c)
			if not recent_minigames.has(mg_key) and not recent_pets.has(pet_key):
				fresh_both.append(c)

	var pool: Array[Dictionary] = fresh_both
	if pool.is_empty():
		pool = diff_mg_only
	if pool.is_empty():
		pool = eligible_all
	if pool.is_empty():
		return

	var chosen: Dictionary = pool[rng.randi_range(0, pool.size() - 1)].duplicate()
	chosen["pet"] = String(chosen["pet"]).replace("Bسكüvi / ", "").strip_edges()
	case_serial_counter += 1
	chosen["form_no"] = case_serial_counter

	var chosen_mg: String = String(chosen.get("minigame", "pisi_pisi"))
	recent_minigames.append(chosen_mg)
	if recent_minigames.size() > 3:
		recent_minigames.remove_at(0)

	var chosen_pet: String = String(chosen["pet"])
	recent_pets.append(chosen_pet)
	if recent_pets.size() > 6:
		recent_pets.remove_at(0)

	waiting_patients.append(chosen)
	GameState.save_game()
	if ring_bell:
		SoundManager.play_doorbell()
	_rebuild_patient_cards()
	if room_interior_view != null and room_interior_view.visible:
		var cur_r: String = String(room_interior_view.get("current_room_id"))
		room_interior_view.call("set_room_patient_label", _find_waiting_pet_for_room(cur_r), _is_xray(cur_r))

func _rebuild_patient_cards() -> void:
	if patient_list_box == null:
		return
	for ch: Node in patient_list_box.get_children():
		ch.queue_free()

	if not GameState.is_clinic_ready_for_patients():
		var info: Label = Label.new()
		info.text = "Hasta kabulüne başlamak için haritadan Resepsiyon ve Muayene Odası'nın içine girip tozları süpür."
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(maxf(size.x - 64.0, 300.0) if is_portrait_mode else 0.0, 0.0)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		info.add_theme_color_override("font_color", Color("#5e4632"))
		patient_list_box.add_child(info)
		return

	if waiting_patients.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Şu an bekleyen hasta yok. Kapı çanı çaldığında yeni bir dostumuz gelecek!"
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.custom_minimum_size = Vector2(maxf(size.x - 64.0, 300.0) if is_portrait_mode else 0.0, 0.0)
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_color_override("font_color", Color("#5e4632"))
		patient_list_box.add_child(empty_lbl)
		return

	for i: int in range(waiting_patients.size()):
		var p: Dictionary = waiting_patients[i]
		var mg_type: String = String(p.get("minigame", "pisi_pisi"))
		var theme_d: Dictionary = _get_form_theme(mg_type)
		var card: PanelContainer = PanelContainer.new()
		if is_portrait_mode:
			card.custom_minimum_size = Vector2(255.0, 0.0)
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(String(theme_d["card_bg"])), Color(String(theme_d["card_border"])), 2, 12))
		patient_list_box.add_child(card)

		var cv: VBoxContainer = VBoxContainer.new()
		cv.add_theme_constant_override("separation", 4)
		card.add_child(cv)

		# Üst Form Başlık Rozeti (Hastalığa göre renk ve form adı değişir!)
		var badge_bar: PanelContainer = PanelContainer.new()
		badge_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(String(theme_d["card_border"])), Color(String(theme_d["btn_border"])), 1, 7))
		cv.add_child(badge_bar)

		var badge_lbl: Label = Label.new()
		var f_no: int = int(p.get("form_no", 101 + i))
		badge_lbl.text = "#%d • %s (%s)" % [f_no, String(theme_d["badge"]), String(theme_d["urgency"])]
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 11)
		badge_lbl.add_theme_color_override("font_color", Color("#ffffff"))
		badge_bar.add_child(badge_lbl)

		var pet_lbl: Label = Label.new()
		pet_lbl.text = String(p["pet"])
		pet_lbl.add_theme_font_size_override("font_size", 15)
		pet_lbl.add_theme_color_override("font_color", Color(String(theme_d["accent"])))
		cv.add_child(pet_lbl)

		var target_r: String = String(p["room"])
		var room_tag: Label = Label.new()
		room_tag.text = "Birim: %s  |  Ödül: +%d Altın" % [_short_room_name(target_r), int(p["base_reward"])]
		room_tag.add_theme_font_size_override("font_size", 12)
		room_tag.add_theme_color_override("font_color", Color("#4e6e2d"))
		cv.add_child(room_tag)

		var sym_lbl: Label = Label.new()
		sym_lbl.text = String(p["symptom"])
		sym_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sym_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sym_lbl.add_theme_font_size_override("font_size", 12)
		sym_lbl.add_theme_color_override("font_color", Color("#3b2a1d"))
		cv.add_child(sym_lbl)

		var idx: int = i
		var btn_label: String = "Yatağa Yatır" if target_r == "ward" else String(theme_d["btn_label"])
		var ic_type: String = "bed" if target_r == "ward" else "cross"
		var treat_btn: Button = _make_btn(btn_label, Color(String(theme_d["btn_bg"])), Color(String(theme_d["btn_border"])), 13, ic_type)
		treat_btn.pressed.connect(func() -> void: _handle_patient_card_pressed(idx))
		cv.add_child(treat_btn)

func _handle_patient_card_pressed(patient_idx: int) -> void:
	if patient_idx < 0 or patient_idx >= waiting_patients.size():
		return
	var p: Dictionary = waiting_patients[patient_idx]
	var target_r: String = String(p["room"])

	_enter_3d_room(target_r, patient_idx)

	if target_r == "ward":
		if GameState.has_free_ward_bed():
			var bed_i: int = GameState.admit_patient_to_ward(String(p["pet"]), String(p["symptom"]), int(p["base_reward"]), int(p["rep"]))
			if bed_i >= 0:
				SoundManager.play_heal_tick(1.1)
				waiting_patients.remove_at(patient_idx)
				GameState.save_game()
				_rebuild_patient_cards()
				room_interior_view.call("refresh_room_ui")
				_spawn_floating_text("+ %s, Yatak %d'e yatırıldı!" % [String(p["pet"]), bed_i + 1], Color("#5f783d"))
		else:
			_spawn_floating_text("! Yatar Hasta Odası'ndaki 8 yatak da dolu!", Color("#a3382b"))
	else:
		_open_treatment_modal(patient_idx)

func _on_interior_start_treatment(room_id: String) -> void:
	for i: int in range(waiting_patients.size()):
		if String(waiting_patients[i]["room"]) == room_id:
			_open_treatment_modal(i)
			return

func _on_interior_admit_to_ward(slot: int) -> void:
	if not GameState.has_free_ward_bed():
		_spawn_floating_text("! Boş yatak yok!", Color("#a3382b"))
		return
	var found_idx: int = -1
	for i: int in range(waiting_patients.size()):
		if String(waiting_patients[i]["room"]) == "ward":
			found_idx = i
			break
	if found_idx == -1 and not waiting_patients.is_empty():
		found_idx = 0

	if found_idx == -1:
		_spawn_floating_text("Şu an bekleyen hasta yok; '+ Hasta Çağır' butonuna basabilirsin.", Color("#7b5a3e"))
		return

	var p: Dictionary = waiting_patients[found_idx]
	var rw: int = int(round(float(p["base_reward"]) * 1.45))
	var bed_i: int = GameState.admit_patient_to_ward(String(p["pet"]), String(p["symptom"]), rw, int(p["rep"]) + 3, slot)
	if bed_i >= 0:
		SoundManager.play_heal_tick(1.1)
		waiting_patients.remove_at(found_idx)
		GameState.save_game()
		_rebuild_patient_cards()
		room_interior_view.call("refresh_room_ui")
		_spawn_floating_text("+ %s, Yatak %d'e kabul edildi!" % [String(p["pet"]), bed_i + 1], Color("#5f783d"))

func _open_treatment_modal(patient_idx: int) -> void:
	if patient_idx < 0 or patient_idx >= waiting_patients.size():
		return
	SoundManager.play_click()
	active_patient_index = patient_idx
	minigame_done = false
	var p: Dictionary = waiting_patients[patient_idx]
	var target_room: String = String(p["room"])
	var mg_type: String = String(p.get("minigame", "pisi_pisi"))
	var theme_d: Dictionary = _get_form_theme(mg_type)

	# Tedavi penceresinin form tasarımını aktif hastalığa göre dönüştür!
	treat_modal.add_theme_stylebox_override("panel", _make_panel_style(Color(String(theme_d["modal_bg"])), Color(String(theme_d["modal_border"])), 4, 20))
	if treat_form_banner != null:
		treat_form_banner.add_theme_stylebox_override("panel", _make_panel_style(Color(String(theme_d["btn_bg"])), Color(String(theme_d["btn_border"])), 2, 10))
		var f_no: int = int(p.get("form_no", 101))
		treat_form_badge_lbl.text = "KLİNİK DOSYA #%d  •  %s  •  DURUM: %s" % [f_no, String(theme_d["badge"]), String(theme_d["urgency"])]

	var room_dict: Dictionary = GameState.rooms[target_room]
	treat_title_lbl.text = "%s — %s" % [String(p["pet"]), String(room_dict["name"])]
	treat_title_lbl.add_theme_color_override("font_color", Color(String(theme_d["accent"])))
	treat_symptom_lbl.text = "Klinik Bulgular: " + String(p["symptom"])
	treat_diagnosis_lbl.add_theme_color_override("font_color", Color(String(theme_d["accent"])))
	treat_action_btn.disabled = true
	treat_action_btn.text = "Yukarıdaki Tedaviyi Tamamla"
	treat_admit_ward_btn.visible = false

	unlock_modal.visible = false
	ach_modal.visible = false
	sync_modal.visible = false
	treat_modal.visible = true
	modal_backdrop.visible = true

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
	treat_action_btn.text = "Taburcu Et (+%d Altın  +%d İtibar)" % [final_gold, final_rep]

	if GameState.has_free_ward_bed():
		var ward_gold: int = int(round(float(final_gold) * 1.5))
		treat_admit_ward_btn.visible = true
		treat_admit_ward_btn.text = "Yatar Odaya Yatır (+%d)" % ward_gold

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
		GameState.save_game()
		active_patient_index = -1
		SoundManager.play_heal_tick(1.15)
		modal_backdrop.visible = false
		treat_modal.visible = false
		_enter_3d_room("ward")
		_spawn_floating_text("+ Hasta Yatar Hasta Odası (Yatak %d)'e alındı!" % (bed_i + 1), Color("#5f783d"))

func _on_discharge_pressed() -> void:
	if not minigame_done or active_patient_index < 0 or active_patient_index >= waiting_patients.size():
		return
	var p: Dictionary = waiting_patients[active_patient_index]
	var gold: int = int(p.get("_calculated_gold", p["base_reward"]))
	var rep: int = int(p.get("_calculated_rep", p["rep"]))
	waiting_patients.remove_at(active_patient_index)
	GameState.save_game()
	active_patient_index = -1
	SoundManager.play_coin()
	modal_backdrop.visible = false
	treat_modal.visible = false
	GameState.add_reward(gold, rep,str(p["pet"]))
	_spawn_floating_text("+%d Altın  +%d İtibar — Hasta Mutlu Taburcu Oldu!" % [gold, rep], Color("#4e7a27"))

func _pet_mascot_cat() -> void:
	SoundManager.play_purr()
	GameState.unlock_achievement("apple_charm")
	if mascot_cooldown <= 0.0:
		mascot_cooldown = 10.0
		GameState.coins += 5
		GameState.reputation += 1
		GameState.save_game()
		_refresh_all()
		_spawn_floating_text("%s mırladı: Mırrr! (+5 Altın Uğur Bonusu)" % GameState.cat_name, Color("#a3382b"))
	else:
		_spawn_floating_text("%s keyifle mırlıyor... Mırrr!" % GameState.cat_name, Color("#8a3a2b"))

func _spawn_floating_text(msg: String, col: Color) -> void:
	var slot: int = active_toasts
	active_toasts += 1

	var pill: PanelContainer = PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _make_panel_style(Color(0.99, 0.96, 0.89, 0.95), col, 2, 14))
	pill.anchor_left = 0.12 if is_portrait_mode else 0.36
	pill.anchor_right = 0.88
	pill.anchor_top = 0.17
	pill.anchor_bottom = 0.225
	var y_start: float = float(slot) * 44.0
	pill.offset_top = y_start
	pill.offset_bottom = y_start
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pill)

	var lbl: Label = Label.new()
	lbl.text = msg
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", col)
	pill.add_child(lbl)

	var tw: Tween = create_tween()
	tw.tween_property(pill, "offset_top", y_start - 34.0, 1.6)
	tw.parallel().tween_property(pill, "offset_bottom", y_start - 34.0, 1.6)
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
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st

func _make_btn(txt: String, bg_col: Color, border_col: Color, fsize: int, icon_name: String = "") -> Button:
	var btn: Button = Button.new()
	btn.text = txt
	if icon_name != "":
		btn.icon = UIIconsScript.get_icon(icon_name, 18)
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
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4

	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.14)

	var disabled_st: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	disabled_st.bg_color = Color(0.45, 0.40, 0.35, 0.85)
	disabled_st.border_color = Color(0.32, 0.28, 0.24, 0.85)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_stylebox_override("disabled", disabled_st)

var attic:Control
var home_cat:TextureRect
var home_doc:TextureRect

func _go_home():
	if is_instance_valid(attic):return
	SoundManager.play_click()
	spawn_timer.paused=true
	attic=ColorRect.new()
	attic.color=Color("#402519")
	attic.name="Evim"
	attic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(attic)
	var fit=AspectRatioContainer.new()
	fit.ratio=1.5
	fit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	attic.add_child(fit)
	var scene=TextureRect.new()
	scene.texture=load("res://assets/images/attic.png")
	scene.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	fit.add_child(scene)
	home_cat=_home_sprite(scene,.31,.71,.42,.93)
	home_doc=_home_sprite(scene,.455,.315,.665,.967)
	_refresh_home()
	var leave=_make_btn("Kliniğe dön",Color("#784937"),Color("#482a1c"),17)
	_home_place(scene,leave,.025,.035,.265,.125)
	leave.pressed.connect(_leave_home)
	var dress=_make_btn("Gardırop",Color("#8e3126"),Color("#592b20"),19)
	_home_place(scene,dress,.68,.705,.89,.8)
	dress.pressed.connect(_edit_home)
	var closet=Button.new()
	closet.flat=true
	closet.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	_home_place(scene,closet,.685,.13,.86,.7)
	closet.pressed.connect(_edit_home)

func _home_place(parent,node,l,t,r,b):
	parent.add_child(node)
	node.anchor_left=l
	node.anchor_top=t
	node.anchor_right=r
	node.anchor_bottom=b

func _home_sprite(parent,l,t,r,b):
	var img=TextureRect.new()
	img.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	img.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	img.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_home_place(parent,img,l,t,r,b)
	return img

func _refresh_home():
	home_cat.texture=load("res://assets/dolap/turta%d.png"%GameState.cat_style)
	home_doc.texture=GameState.look if GameState.custom_look() else null

func _edit_home():
	if not is_instance_valid(attic) or attic.has_node("Giyin"):return
	var wardrobe=load("res://scenes/CharacterSelect.tscn").instantiate()
	wardrobe.name="Giyin"
	wardrobe.at_home=true
	wardrobe.finished.connect(_refresh_home)
	attic.add_child(wardrobe)

func _leave_home():
	attic.queue_free()
	spawn_timer.paused=false
	_refresh_all()


func _show_day_report(report:Dictionary):
	if has_node("DayReport"):get_node("DayReport").queue_free()
	var dialog=AcceptDialog.new()
	dialog.name="DayReport"
	dialog.title="Klinik defteri · Gün %d"%int(report["day"])
	var lines: Array[String]=[]
	for patient in report["patients"]:lines.append("• "+str(patient))
	dialog.dialog_text="Tamamlanan tedaviler: %d\n%s\n\nKazanılan altın: %d\nİtibar: +%d\nBekleyen: %d  ·  Yatan: %d"%[lines.size(),"\n".join(lines),int(report["gold"]),int(report["rep"]),int(report["waiting"]),int(report["ward"])]
	dialog.ok_button_text="Kliniğe dön"
	add_child(dialog)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(520,380))
