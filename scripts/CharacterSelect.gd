extends Control

const UIIconsScript = preload("res://scripts/UIIcons.gd")

var selected_gender: String = "female"
var selected_outfit: String = "casual"

var bg_rect: TextureRect
var female_frame: Panel
var male_frame: Panel
var left_apple_cover: ColorRect
var right_apple_badge: Panel
var outfit_btn: Button
var name_input: LineEdit
var continue_btn: Button
var code_popup: PanelContainer
var code_input: LineEdit
var code_msg_lbl: Label

var tex_casual: Texture2D
var tex_scrubs: Texture2D

func _ready() -> void:
	tex_casual = GameState.load_art_texture("res://assets/images/char_select_casual.jpg")
	tex_scrubs = GameState.load_art_texture("res://assets/images/char_select_scrubs.jpg")
	_build_ui()
	_select_gender("female")
	_apply_outfit()

func _build_ui() -> void:
	# Arka plan dolgu rengi (parşömen rengi)
	var bg_color := ColorRect.new()
	bg_color.color = Color("#efe5d0")
	bg_color.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg_color)

	# Ana illüstrasyon görseli — AspectRatioContainer içinde olduğu için dikey telefonda bile tüm çerçeve ve butonlar çizime %100 kilitlenir!
	var aspect_box := AspectRatioContainer.new()
	aspect_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	aspect_box.ratio = 1448.0 / 1086.0
	aspect_box.stretch_mode = AspectRatioContainer.STRETCH_FIT
	add_child(aspect_box)

	var art_root := Control.new()
	aspect_box.add_child(art_root)

	bg_rect = TextureRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	art_root.add_child(bg_rect)

	# Erkek seçildiğinde sol karttaki orijinal elma tikini nazikçe örten kağıt dokusu yaması
	left_apple_cover = ColorRect.new()
	left_apple_cover.color = Color("#efe2ca")
	left_apple_cover.anchor_left = 0.396
	left_apple_cover.anchor_top = 0.220
	left_apple_cover.anchor_right = 0.456
	left_apple_cover.anchor_bottom = 0.312
	left_apple_cover.visible = false
	art_root.add_child(left_apple_cover)

	# Erkek seçildiğinde sağ kartın sağ üstünde beliren kırmızı elma onay rozeti (WebGL uyumlu ikonlu!)
	right_apple_badge = Panel.new()
	right_apple_badge.anchor_left = 0.785
	right_apple_badge.anchor_top = 0.225
	right_apple_badge.anchor_right = 0.842
	right_apple_badge.anchor_bottom = 0.305
	var apple_style := StyleBoxFlat.new()
	apple_style.bg_color = Color("#a83228")
	apple_style.set_corner_radius_all(36)
	apple_style.border_color = Color("#5a2d1c")
	apple_style.set_border_width_all(3)
	right_apple_badge.add_theme_stylebox_override("panel", apple_style)
	var check_ic := TextureRect.new()
	check_ic.texture = UIIconsScript.get_icon("check", 28)
	check_ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	check_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_apple_badge.add_child(check_ic)
	right_apple_badge.visible = false
	art_root.add_child(right_apple_badge)

	# Seçim çerçevesi stili
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(1.0, 0.95, 0.8, 0.08)
	frame_style.border_color = Color("#a83228")
	frame_style.set_border_width_all(6)
	frame_style.set_corner_radius_all(22)

	# Kadın seçim çerçevesi ve tıklama alanı
	female_frame = Panel.new()
	female_frame.anchor_left = 0.132
	female_frame.anchor_top = 0.205
	female_frame.anchor_right = 0.482
	female_frame.anchor_bottom = 0.888
	female_frame.add_theme_stylebox_override("panel", frame_style)
	female_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_root.add_child(female_frame)

	var female_btn := Button.new()
	female_btn.anchor_left = 0.132
	female_btn.anchor_top = 0.205
	female_btn.anchor_right = 0.482
	female_btn.anchor_bottom = 0.888
	female_btn.flat = true
	female_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	female_btn.focus_mode = Control.FOCUS_NONE
	female_btn.pressed.connect(func(): _select_gender("female"))
	art_root.add_child(female_btn)

	# Erkek seçim çerçevesi ve tıklama alanı
	male_frame = Panel.new()
	male_frame.anchor_left = 0.512
	male_frame.anchor_top = 0.205
	male_frame.anchor_right = 0.862
	male_frame.anchor_bottom = 0.888
	male_frame.add_theme_stylebox_override("panel", frame_style)
	male_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_root.add_child(male_frame)

	var male_btn := Button.new()
	male_btn.anchor_left = 0.512
	male_btn.anchor_top = 0.205
	male_btn.anchor_right = 0.862
	male_btn.anchor_bottom = 0.888
	male_btn.flat = true
	male_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	male_btn.focus_mode = Control.FOCUS_NONE
	male_btn.pressed.connect(func(): _select_gender("male"))
	art_root.add_child(male_btn)

	# Üst sol boşluk: Kıyafet değiştirme butonu
	outfit_btn = _create_cozy_button("Kıyafet: Günlük", Color("#6b7f46"), Color("#4b5b2f"), "cross")
	outfit_btn.anchor_left = 0.015
	outfit_btn.anchor_top = 0.022
	outfit_btn.anchor_right = 0.205
	outfit_btn.anchor_bottom = 0.078
	outfit_btn.pressed.connect(_toggle_outfit)
	add_child(outfit_btn)

	# Başka bilgisayardan (Mac / PC) kayıt kodu yükleme butonu
	var sync_btn: Button = _create_cozy_button("Kod Yükle", Color("#4a6b82"), Color("#2b4152"), "sync")
	sync_btn.anchor_left = 0.015
	sync_btn.anchor_top = 0.088
	sync_btn.anchor_right = 0.185
	sync_btn.anchor_bottom = 0.142
	sync_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		code_popup.visible = not code_popup.visible
	)
	add_child(sync_btn)

	# Hekim isim kutusu (Alt sol boşlukta, 'Kliniğe başla' butonunun solunda)
	var name_panel := PanelContainer.new()
	name_panel.anchor_left = 0.125
	name_panel.anchor_top = 0.914
	name_panel.anchor_right = 0.305
	name_panel.anchor_bottom = 0.976
	var np_style := StyleBoxFlat.new()
	np_style.bg_color = Color(0.96, 0.92, 0.83, 0.96)
	np_style.border_color = Color("#7c5a3f")
	np_style.set_border_width_all(2)
	np_style.set_corner_radius_all(12)
	np_style.content_margin_left = 10
	np_style.content_margin_right = 10
	name_panel.add_theme_stylebox_override("panel", np_style)
	add_child(name_panel)

	name_input = LineEdit.new()
	name_input.text = "Dr. Elif"
	name_input.placeholder_text = "Hekim Adı..."
	name_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_input.flat = true
	name_input.add_theme_color_override("font_color", Color("#4a2c1d"))
	name_input.add_theme_font_size_override("font_size", 18)
	name_panel.add_child(name_input)

	# Kayıtlı oyun varsa alt sağda ('Kliniğe başla' butonunun sağında, logoyu hiç kapatmadan)
	if GameState.has_save():
		continue_btn = _create_cozy_button("Devam Et (Gün %d)" % GameState.day, Color("#8f3529"), Color("#5d2018"), "door")
		continue_btn.anchor_left = 0.695
		continue_btn.anchor_top = 0.914
		continue_btn.anchor_right = 0.895
		continue_btn.anchor_bottom = 0.976
		continue_btn.pressed.connect(_continue_saved_game)
		add_child(continue_btn)

	# Alt orta: Görseldeki "Kliniğe başla" butonunun tam üzerini kaplayan tıklama alanı (art_root içinde!)
	var start_btn := Button.new()
	start_btn.anchor_left = 0.33
	start_btn.anchor_top = 0.895
	start_btn.anchor_right = 0.67
	start_btn.anchor_bottom = 0.992
	start_btn.flat = true
	start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	start_btn.tooltip_text = "Yeni kliniğine doğru yola çık!"
	start_btn.pressed.connect(_on_start_pressed)
	art_root.add_child(start_btn)

	# Kayıt kodu yapıştırma penceresi
	code_popup = PanelContainer.new()
	code_popup.anchor_left = 0.25
	code_popup.anchor_top = 0.34
	code_popup.anchor_right = 0.75
	code_popup.anchor_bottom = 0.64
	var cp_style: StyleBoxFlat = StyleBoxFlat.new()
	cp_style.bg_color = Color("#fbf3e3")
	cp_style.border_color = Color("#4a6b82")
	cp_style.set_border_width_all(4)
	cp_style.set_corner_radius_all(18)
	cp_style.content_margin_left = 18
	cp_style.content_margin_right = 18
	cp_style.content_margin_top = 14
	cp_style.content_margin_bottom = 14
	code_popup.add_theme_stylebox_override("panel", cp_style)
	code_popup.visible = false
	add_child(code_popup)

	var cp_vb: VBoxContainer = VBoxContainer.new()
	cp_vb.add_theme_constant_override("separation", 10)
	code_popup.add_child(cp_vb)

	var cp_title: Label = Label.new()
	cp_title.text = "Başka Cihazdan (Telefon / Mac / PC) Kayıt Kodu Yükle"
	cp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cp_title.add_theme_font_size_override("font_size", 19)
	cp_title.add_theme_color_override("font_color", Color("#2d4c63"))
	cp_vb.add_child(cp_title)

	code_input = LineEdit.new()
	code_input.placeholder_text = "ETK1:... ile başlayan kayıt kodunu buraya yapıştır"
	cp_vb.add_child(code_input)

	code_msg_lbl = Label.new()
	code_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_msg_lbl.add_theme_color_override("font_color", Color("#962f23"))
	cp_vb.add_child(code_msg_lbl)

	var cp_hb: HBoxContainer = HBoxContainer.new()
	cp_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	cp_hb.add_theme_constant_override("separation", 14)
	cp_vb.add_child(cp_hb)

	var load_b: Button = _create_cozy_button("Kliniğime Gir »", Color("#5f783d"), Color("#3c4e24"), "check")
	load_b.pressed.connect(func() -> void:
		if GameState.import_save_code(code_input.text):
			SoundManager.play_unlock()
			get_tree().change_scene_to_file("res://scenes/ClinicMain.tscn")
		else:
			code_msg_lbl.text = "! Geçersiz kod! ETK1: ile başlayan kodu kontrol et."
	)
	cp_hb.add_child(load_b)

	var close_b: Button = _create_cozy_button("Kapat", Color("#7b5a3e"), Color("#4b3522"))
	close_b.pressed.connect(func() -> void: code_popup.visible = false)
	cp_hb.add_child(close_b)

func _create_cozy_button(label_text: String, bg_col: Color, border_col: Color, icon_name: String = "") -> Button:
	var btn := Button.new()
	btn.text = label_text
	if icon_name != "":
		btn.icon = UIIconsScript.get_icon(icon_name, 20)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", Color("#fff9ee"))

	var normal := StyleBoxFlat.new()
	normal.bg_color = bg_col
	normal.border_color = border_col
	normal.set_border_width_all(3)
	normal.set_corner_radius_all(14)
	normal.content_margin_left = 12
	normal.content_margin_right = 12

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = bg_col.lightened(0.12)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", normal)
	return btn

func _select_gender(gender: String) -> void:
	SoundManager.play_click()
	selected_gender = gender
	var is_female: bool = (gender == "female")
	female_frame.visible = is_female
	male_frame.visible = not is_female
	left_apple_cover.visible = not is_female
	right_apple_badge.visible = not is_female

	if is_female and (name_input.text == "" or name_input.text == "Dr. Mert"):
		name_input.text = "Dr. Elif"
	elif not is_female and (name_input.text == "" or name_input.text == "Dr. Elif"):
		name_input.text = "Dr. Mert"

func _toggle_outfit() -> void:
	SoundManager.play_click()
	if selected_outfit == "casual":
		selected_outfit = "scrubs"
		outfit_btn.text = "Kıyafet: Önlük"
	else:
		selected_outfit = "casual"
		outfit_btn.text = "Kıyafet: Günlük"
	_apply_outfit()

func _apply_outfit() -> void:
	if selected_outfit == "casual":
		bg_rect.texture = tex_casual
	else:
		bg_rect.texture = tex_scrubs

func _on_start_pressed() -> void:
	SoundManager.play_unlock()
	GameState.start_new_game(selected_gender, selected_outfit)
	var typed_name: String = name_input.text.strip_edges()
	if typed_name != "":
		GameState.doctor_name = typed_name
		GameState.save_game()
	get_tree().change_scene_to_file("res://scenes/StoryIntro.tscn")

func _continue_saved_game() -> void:
	get_tree().change_scene_to_file("res://scenes/ClinicMain.tscn")
