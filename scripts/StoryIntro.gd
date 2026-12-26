extends Control

var full_story_tex: Texture2D
var atlas_tex: AtlasTexture
var story_image: TextureRect

var step_index: int = 0

var speaker_lbl: Label
var dialog_lbl: Label
var next_btn: Button
var padlock_btn: Button
var naming_box: HBoxContainer
var cat_name_input: LineEdit

var story_steps := [
	{
		"panel": "top",
		"speaker": "📖 Hikaye Başlangıcı — Sahil Kasabası",
		"text": "Yıllardır hayalini kurduğun sahil kasabasındaki o küçük, taş duvarlı veteriner kliniğini sonunda tüm birikiminle satın aldın.",
		"btn": "İlerle ➜"
	},
	{
		"panel": "top",
		"speaker": "🗝️ Eski Pirinç Anahtar",
		"text": "Uzun zamandır kapalı olduğu için içerisi oldukça tozlu, ekipmanları eksik ve pek çok odası kilitli... Ama elindeki bu anahtarla kliniğe yeniden hayat verme vakti!",
		"btn": "Kapıya Yaklaş ➜"
	},
	{
		"panel": "bottom",
		"speaker": "🐾 Sürpriz Bir Karşılama!",
		"text": "Yeşil ahşap kapıya yaklaştığında tozlu camın arkasında bir çift meraklı göz fark ediyorsun! Boynunda kırmızı elmalı tasmasıyla küçük bir tekir kedi içeride seni izliyor...",
		"btn": "Cama Hafifçe Dokun ➜"
	},
	{
		"panel": "bottom_lock",
		"speaker": "🔒 Kilitli Klinik Kapısı",
		"text": "\"Miyav!\" Sanki yıllardır buranın nöbetçisi oymuş gibi sevinçle mırlıyor! Kapıdaki sarı asma kilide tıklayarak (veya aşağıdaki butona basarak) kilidi aç!",
		"btn": "🔓 Anahtarı Çevir ve Kilidi Aç"
	},
	{
		"panel": "bottom_unlocked",
		"speaker": "🍎 Kliniğin Yeni Maskotu!",
		"text": "Kapı aralanır aralanmaz küçük tekir ayaklarına sürtünüp seni selamlıyor. Artık o, Elmalıturta Pet Kliniği'nin ayrılmaz maskotu ve uğuru! Ona ne isim vermek istersin?",
		"btn": "🏥 Kliniğe Gir ve İşe Başla!"
	}
]

func _ready() -> void:
	full_story_tex = GameState.load_art_texture("res://assets/images/story_intro_cat.jpg")
	atlas_tex = AtlasTexture.new()
	atlas_tex.atlas = full_story_tex
	# Görsel 1024x1536: Üst panel (0, 0, 1024, 768), Alt panel (0, 768, 1024, 768)
	atlas_tex.region = Rect2(0, 0, 1024, 768)

	_build_ui()
	_show_step(0)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#2c221b")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	story_image = TextureRect.new()
	story_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	story_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	story_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	story_image.texture = atlas_tex
	add_child(story_image)

	# Kapıdaki asma kilidi kapatmadan tam üzerini altın çerçeveyle vurgulayan şeffaf buton
	padlock_btn = Button.new()
	padlock_btn.text = "🔑"
	padlock_btn.tooltip_text = "Asma kilidi açmak için tıkla!"
	padlock_btn.anchor_left = 0.825
	padlock_btn.anchor_top = 0.625
	padlock_btn.anchor_right = 0.945
	padlock_btn.anchor_bottom = 0.765
	padlock_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var lock_style := StyleBoxFlat.new()
	lock_style.bg_color = Color(1.0, 0.88, 0.42, 0.22)
	lock_style.border_color = Color("#ffe680")
	lock_style.set_border_width_all(4)
	lock_style.set_corner_radius_all(16)
	padlock_btn.add_theme_stylebox_override("normal", lock_style)
	var lock_hover := lock_style.duplicate() as StyleBoxFlat
	lock_hover.bg_color = Color(1.0, 0.90, 0.48, 0.38)
	padlock_btn.add_theme_stylebox_override("hover", lock_hover)
	padlock_btn.add_theme_font_size_override("font_size", 24)
	padlock_btn.visible = false
	padlock_btn.pressed.connect(_advance_step)
	add_child(padlock_btn)

	# Alt hikaye anlatım kutusu (asma kilidin alt ucunu kesmeyecek şekilde konumlandırıldı)
	var dialog_panel := PanelContainer.new()
	dialog_panel.anchor_left = 0.06
	dialog_panel.anchor_top = 0.775
	dialog_panel.anchor_right = 0.94
	dialog_panel.anchor_bottom = 0.975
	var dp_style := StyleBoxFlat.new()
	dp_style.bg_color = Color(0.96, 0.91, 0.81, 0.95)
	dp_style.border_color = Color("#6e472b")
	dp_style.set_border_width_all(4)
	dp_style.set_corner_radius_all(20)
	dp_style.content_margin_left = 26
	dp_style.content_margin_right = 26
	dp_style.content_margin_top = 16
	dp_style.content_margin_bottom = 16
	dialog_panel.add_theme_stylebox_override("panel", dp_style)
	add_child(dialog_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	dialog_panel.add_child(vbox)

	speaker_lbl = Label.new()
	speaker_lbl.add_theme_font_size_override("font_size", 22)
	speaker_lbl.add_theme_color_override("font_color", Color("#9c3024"))
	vbox.add_child(speaker_lbl)

	dialog_lbl = Label.new()
	dialog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dialog_lbl.add_theme_font_size_override("font_size", 20)
	dialog_lbl.add_theme_color_override("font_color", Color("#3b2618"))
	vbox.add_child(dialog_lbl)

	var bottom_row := HBoxContainer.new()
	bottom_row.add_theme_constant_override("separation", 16)
	vbox.add_child(bottom_row)

	# Kedi isimlendirme alanı (son adımda açılır)
	naming_box = HBoxContainer.new()
	naming_box.add_theme_constant_override("separation", 10)
	naming_box.visible = false
	bottom_row.add_child(naming_box)

	var cat_lbl := Label.new()
	cat_lbl.text = "🐱 Kedinin Adı:"
	cat_lbl.add_theme_font_size_override("font_size", 19)
	cat_lbl.add_theme_color_override("font_color", Color("#4e3320"))
	naming_box.add_child(cat_lbl)

	cat_name_input = LineEdit.new()
	cat_name_input.text = GameState.cat_name
	cat_name_input.custom_minimum_size = Vector2(200, 38)
	cat_name_input.add_theme_font_size_override("font_size", 19)
	var input_style := StyleBoxFlat.new()
	input_style.bg_color = Color("#fffaf0")
	input_style.border_color = Color("#8c5e3c")
	input_style.set_border_width_all(2)
	input_style.set_corner_radius_all(10)
	input_style.content_margin_left = 10
	cat_name_input.add_theme_stylebox_override("normal", input_style)
	cat_name_input.add_theme_color_override("font_color", Color("#3b2313"))
	naming_box.add_child(cat_name_input)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_row.add_child(spacer)

	next_btn = Button.new()
	next_btn.custom_minimum_size = Vector2(260, 44)
	next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	next_btn.add_theme_font_size_override("font_size", 19)
	next_btn.add_theme_color_override("font_color", Color("#fff9ee"))
	var btn_style := StyleBoxFlat.new()
	btn_style.bg_color = Color("#9e3528")
	btn_style.border_color = Color("#631e15")
	btn_style.set_border_width_all(3)
	btn_style.set_corner_radius_all(14)
	btn_style.content_margin_left = 18
	btn_style.content_margin_right = 18
	var btn_hover := btn_style.duplicate() as StyleBoxFlat
	btn_hover.bg_color = Color("#b84335")
	next_btn.add_theme_stylebox_override("normal", btn_style)
	next_btn.add_theme_stylebox_override("hover", btn_hover)
	next_btn.add_theme_stylebox_override("pressed", btn_style)
	next_btn.pressed.connect(_advance_step)
	bottom_row.add_child(next_btn)

	# Sağ üst: Hikayeyi Geç butonu
	var skip_btn := Button.new()
	skip_btn.text = "Geç ⏭"
	skip_btn.anchor_left = 0.89
	skip_btn.anchor_top = 0.025
	skip_btn.anchor_right = 0.98
	skip_btn.anchor_bottom = 0.075
	skip_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sk_style := StyleBoxFlat.new()
	sk_style.bg_color = Color(0.25, 0.18, 0.13, 0.78)
	sk_style.set_corner_radius_all(12)
	skip_btn.add_theme_stylebox_override("normal", sk_style)
	skip_btn.add_theme_color_override("font_color", Color("#f5ebd6"))
	skip_btn.pressed.connect(_finish_intro)
	add_child(skip_btn)

func _show_step(idx: int) -> void:
	step_index = idx
	var data: Dictionary = story_steps[idx]
	var panel_type: String = String(data["panel"])

	if idx == 2:
		SoundManager.play_purr()
	elif idx == 4:
		SoundManager.play_unlock()
	elif idx > 0:
		SoundManager.play_click()

	var target_region: Rect2 = Rect2(0, 0, 1024, 768)
	if panel_type.begins_with("bottom"):
		target_region = Rect2(0, 768, 1024, 768)

	if atlas_tex.region != target_region:
		var tw: Tween = create_tween()
		tw.tween_property(story_image, "modulate:a", 0.25, 0.18)
		tw.tween_callback(func() -> void: atlas_tex.region = target_region)
		tw.tween_property(story_image, "modulate:a", 1.0, 0.25)

	speaker_lbl.text = "%s  •  %s" % [GameState.doctor_name, String(data["speaker"])]
	dialog_lbl.text = String(data["text"])
	next_btn.text = String(data["btn"])

	padlock_btn.visible = (panel_type == "bottom_lock")
	naming_box.visible = (panel_type == "bottom_unlocked")

func _advance_step() -> void:
	if step_index + 1 < story_steps.size():
		_show_step(step_index + 1)
	else:
		_finish_intro()

func _finish_intro() -> void:
	SoundManager.play_doorbell()
	var chosen_cat: String = cat_name_input.text.strip_edges()
	if chosen_cat != "":
		GameState.cat_name = chosen_cat
	GameState.intro_completed = true
	GameState.save_game()
	get_tree().change_scene_to_file("res://scenes/ClinicMain.tscn")
