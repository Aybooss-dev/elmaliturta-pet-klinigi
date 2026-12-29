extends Control

const UIIconsScript = preload("res://scripts/UIIcons.gd")

var at_home=false
var member_names={"female":"Dr. Elif","male":"Mert"}
var member_modes={"female":"casual","male":"casual"}
var initialized=false
var viewed={"female":false,"male":false}
var restart_confirmed=false
var idle_spring=0.0
var idle_velocity=0.0
var idle_clock=0.0
var next_member: Button
var profile_panel: Control
var cat_style=1
var stacks={"male":[],"female":[]}
var pet_button:Button
signal finished
var selected_gender: String = "female"
var selected_outfit: String = "casual"

var bg_rect: TextureRect
var female_frame: Panel
var male_frame: Panel
var right_apple_badge: Panel
var editing := false
var palette := {"female":[0,0,0,0], "male":[0,0,0,0]}
var mat := ShaderMaterial.new()
var card: Control
var first_step: Array[Control] = []
var choose_button: Button
var enter_button: Button
var dress_controls: Control
var selected_style: StyleBoxFlat
var wardrobe_title: Label
var piece_labels: Array[Label] = []
var types: Array[Button] = []
var swatches: Array[Button] = []
var name_changed := false
const SERIF = preload("res://assets/fonts/NotoSerif-Bold.ttf")
const INK = Color("#582f20")
const RED = Color("#913329")
const GREEN = Color("#626337")
var name_input: LineEdit
var continue_btn: Button
var code_popup: PanelContainer
var code_input: LineEdit
var code_msg_lbl: Label

var tex_casual: Texture2D
var tex_scrubs: Texture2D

func _ready() -> void:
	tex_casual = GameState.load_art_texture("res://assets/images/char_select_casual_fixed.png")
	tex_scrubs = GameState.load_art_texture("res://assets/images/char_select_scrubs.jpg")
	_build_ui()
	_select_gender("female")
	if at_home or GameState.has_save():
		for role in ["female","male"]:
			var member=GameState.team_member(role)
			stacks[role]=member["layers"].duplicate(true)
			palette[role]=member["tones"].duplicate()
			member_names[role]=member["name"]
			member_modes[role]=member["outfit"]
		stack=stacks["female"]
		name_input.text=member_names["female"]
		selected_outfit=member_modes["female"]
		cat_style=GameState.cat_style
	if at_home:
		editing=true
		viewed={"female":true,"male":true}
		category=6 if stack.size() else -1
		_action(card,"Kaydet ve eve dön",.331,.902,.67,.992,_on_start_pressed,RED)
	initialized=true
	_apply_outfit()
	if not at_home:
		var cfg=ConfigFile.new()
		if cfg.load("user://profile.cfg")!=OK:_registration()

func _physics_process(delta:float) -> void:
	idle_clock+=delta
	var target=sin(idle_clock*1.55)*.8+sin(idle_clock*.55)*.35
	idle_velocity+=(target-idle_spring)*19.0*delta
	idle_velocity*=exp(-4.0*delta)
	idle_spring+=idle_velocity*delta
	if is_instance_valid(bg_rect):
		mat.set_shader_parameter("idle_motion",idle_spring)
		mat.set_shader_parameter("idle_clock",idle_clock)

var web_submit:JavaScriptObject
var web_form:JavaScriptObject

func _profile_submit(args:Array):
	var cfg=ConfigFile.new()
	cfg.set_value("profile","email",str(args[0]))
	cfg.set_value("profile","username",str(args[1]))
	if cfg.save("user://profile.cfg")!=OK:
		web_form.failed()
		return
	web_form.close()
	web_form=null
	set_process_input(true)

func _exit_tree():
	if web_form!=null:web_form.close()

func _registration():
	if OS.has_feature("web"):
		web_submit=JavaScriptBridge.create_callback(_profile_submit)
		JavaScriptBridge.eval("""
window.etkProfile =
(()=>{
 const overlay=document.createElement('div');
 overlay.id='etk-profile';
 overlay.innerHTML=`<style>
 #etk-profile{position:fixed;inset:0;z-index:99999;background:#2b180e99;display:flex;overflow:auto;box-sizing:border-box;padding:14px;color:#512f1d;font:16px Georgia,serif;text-align:left;touch-action:pan-y}
 #etk-profile *{box-sizing:border-box}
 #etk-profile form{margin:auto;width:min(100%,398px);padding:24px 28px;border:2px solid #69462c;border-radius:24px;background:radial-gradient(ellipse at top,#fff5dc,#f7e4c5);box-shadow:inset 0 0 0 5px #f7e4c5,inset 0 0 0 6px #b99870,0 10px 40px #26180d44}
 #etk-profile h2{text-align:center;color:#922e23;font:bold 28px Georgia;margin:0 0 18px}
 #etk-profile label{display:block;font-weight:bold;margin-top:14px}
 #etk-profile input{display:block;width:100%;border:1.5px solid #996e47;border-radius:10px;background:#fffaf0;color:#392416;font:17px system-ui;padding:11px;margin-top:6px;user-select:text;-webkit-user-select:text;touch-action:manipulation}
 #etk-profile input:focus{outline:3px solid #77844677;border-color:#596535}
 #etk-profile p{font:14px/1.4 system-ui;color:#654932;margin:14px 0}
 #etk-profile button{background:#9e3527;color:#fff4d9;border:2px solid #682017;border-radius:13px;font:bold 20px Georgia;padding:11px;width:100%;cursor:pointer}
 @media(max-height:460px){#etk-profile form{padding:14px 20px}#etk-profile h2,#etk-profile p,#etk-profile label{margin:6px 0} }
 </style><form><h2>Oyuncu kaydı</h2><label>E-posta adresi<input name="email" autocomplete="email" inputmode="email" enterkeyhint="next" autocapitalize="none" spellcheck="false" type="email" required maxlength="254" placeholder="isim@ornek.com"></label><label>Kullanıcı adı<input name="username" autocomplete="username" enterkeyhint="done" required maxlength="36" minlength="2" placeholder="Oyuncu adın"></label><p role="status">Profilin ve oyun kaydın bu cihazda saklanır.</p><button type="submit">Kaydol</button></form>`;
 const form=overlay.querySelector('form'),[mail,user]=form.querySelectorAll('input'),msg=form.querySelector('p'),canvas=document.querySelector('canvas');
 const viewport=window.visualViewport;
 function fit(){if(viewport){overlay.style.top=viewport.offsetTop+'px';overlay.style.height=viewport.height+'px';overlay.style.bottom='auto';if(overlay.contains(document.activeElement))document.activeElement.scrollIntoView({block:'nearest'})}}
 document.body.append(overlay);canvas.inert=true;canvas.blur();fit();
 viewport?.addEventListener('resize',fit);viewport?.addEventListener('scroll',fit);
 for(const event of ['keydown','keyup','keypress','touchstart','touchend','pointerdown','pointerup','input','paste'])overlay.addEventListener(event,e=>e.stopPropagation());
 mail.onkeydown=e=>{if(e.key==='Enter'&&!e.isComposing){e.preventDefault();user.focus()}};
 return {bind(cb){form.onsubmit=e=>{e.preventDefault();const a=mail.value.trim(),u=user.value.trim();if(!a.split('@')[1]?.includes('.')||u.length<2){msg.textContent='Geçerli bir e-posta ve en az iki karakterli bir ad gir.';return}cb(a,u)}},
 failed(){msg.textContent='Profil kaydedilemedi. Tarayıcının depolama izinlerini kontrol et.'},
 close(){viewport?.removeEventListener('resize',fit);viewport?.removeEventListener('scroll',fit);overlay.remove();delete window.etkProfile;canvas.inert=false;canvas.focus()}};
})()
""",true)
		web_form=JavaScriptBridge.get_interface("etkProfile")
		if web_form!=null:
			web_form.bind(web_submit)
			return
	var box=_dialog("Oyuncu kaydı")
	profile_panel=box
	var email=LineEdit.new()
	email.placeholder_text="E-posta adresi"
	email.max_length=254
	box.add_child(email)
	var user=LineEdit.new()
	user.placeholder_text="Kullanıcı adı"
	user.max_length=36
	box.add_child(user)
	var note=Label.new()
	note.add_theme_color_override("font_color",INK)
	note.text="Bu sürümde profil ve kayıtlar bu cihazda saklanır."
	note.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var submit=_create_cozy_button("Kaydol",RED,INK)
	box.add_child(submit)
	submit.pressed.connect(func():
		var address=email.text.strip_edges()
		var parts=address.split("@")
		if parts.size()!=2 or parts[0].is_empty() or not "." in parts[1] or " " in address or user.text.strip_edges().length()<2:
			note.text="Geçerli bir e-posta ve kullanıcı adı gir."
			return
		var cfg=ConfigFile.new()
		cfg.set_value("profile","email",address)
		cfg.set_value("profile","username",user.text.strip_edges())
		if cfg.save("user://profile.cfg")!=OK:
			note.text="Profil kaydedilemedi."
			return
		box.get_parent().get_parent().queue_free()
	)

func _dialog(heading:String) -> VBoxContainer:
	var overlay=ColorRect.new()
	overlay.color=Color(0.16,.09,.04,.72)
	_place(self,overlay,0,0,1,1)
	var panel=PanelContainer.new()
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#f7e8c9")
	style.border_color=INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	for side in [SIDE_TOP,SIDE_BOTTOM,SIDE_LEFT,SIDE_RIGHT]:style.set_content_margin(side,20)
	panel.add_theme_stylebox_override("panel",style)
	_place(overlay,panel,.29,.29,.71,.72)
	var box=VBoxContainer.new()
	box.add_theme_constant_override("separation",12)
	panel.add_child(box)
	var title=Label.new()
	title.text=heading
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font",SERIF)
	title.add_theme_color_override("font_color",RED)
	title.add_theme_font_size_override("font_size",26)
	box.add_child(title)
	return box

func _settings():
	var box=_dialog("Ayarlar")
	for i in 2:
		var btn=CheckButton.new()
		btn.text=["Ses efektleri","Müzik"][i]
		btn.button_pressed=not (SoundManager.muted if i==0 else SoundManager.music_muted)
		btn.add_theme_color_override("font_color",INK)
		box.add_child(btn)
		btn.toggled.connect(func(on):SoundManager.set_preferences(not on if i==0 else SoundManager.muted,not on if i==1 else SoundManager.music_muted))
	var resume=_create_cozy_button("Devam et",GREEN,INK)
	resume.disabled=not GameState.has_save()
	resume.pressed.connect(_continue_saved_game)
	box.add_child(resume)
	var fresh=_create_cozy_button("Yeni oyun",RED,INK)
	fresh.pressed.connect(func():
		box.get_parent().get_parent().queue_free()
		editing=false
		viewed={"female":false,"male":false}
		_apply_outfit()
	)
	box.add_child(fresh)
	var close=_create_cozy_button("Kapat",GREEN,INK)
	close.pressed.connect(box.get_parent().get_parent().queue_free)
	box.add_child(close)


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
	card=art_root

	bg_rect = TextureRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_SCALE
	art_root.add_child(bg_rect)
	mat.shader=preload("res://scripts/Wardrobe.gdshader")
	bg_rect.material=mat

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

	# Başka bilgisayardan (Mac / PC) kayıt kodu yükleme butonu
	var sync_btn: Button = _create_cozy_button("Kod Yükle", GREEN, INK, "sync")
	sync_btn.anchor_left = 0.015
	sync_btn.anchor_top = 0.088
	sync_btn.anchor_right = 0.185
	sync_btn.anchor_bottom = 0.142
	sync_btn.pressed.connect(func() -> void:
		SoundManager.play_click()
		code_popup.visible = not code_popup.visible
	)
	add_child(sync_btn)
	first_step.append_array([sync_btn,female_btn,male_btn])
	var tour := _create_cozy_button("Odaları gez", Color("#963931"),Color("#61291d"),"door")
	tour.anchor_left = .015
	tour.anchor_right = .185
	tour.anchor_top = .152
	tour.anchor_bottom = .206
	tour.pressed.connect(_show_tour)
	add_child(tour)
	first_step.append(tour)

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
	art_root.add_child(name_panel)

	name_input = LineEdit.new()
	name_input.text = "Dr. Elif"
	name_input.max_length = 36
	name_input.text_changed.connect(func(_value): name_changed=true)
	name_input.add_theme_font_override("font", SERIF)
	name_input.add_theme_color_override("caret_color", RED)
	name_input.placeholder_text = "Hekimin adı"
	name_input.add_theme_color_override("font_placeholder_color", INK)
	name_input.select_all_on_focus = true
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
		first_step.append(continue_btn)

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
	enter_button = start_btn
	start_btn.accessibility_name="Kombini onayla ve ilerle"
	_make_wardrobe()
	_make_layers()
	choose_button = _action(art_root,"Kıyafet seç",.333,.901,.667,.995,_open_wardrobe,RED)
	first_step.append(choose_button)
	if not at_home:
		var label=Label.new()
		label.text="Ekibini hazırla"
		label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_override("font",SERIF)
		label.add_theme_font_size_override("font_size",26)
		label.add_theme_color_override("font_color",INK)
		var paper=StyleBoxFlat.new()
		paper.bg_color=Color("#f4e3c8")
		label.add_theme_stylebox_override("normal",paper)
		_place(card,label,.385,.148,.615,.203)
		var technician=Label.new()
		technician.text="Tekniker"
		technician.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		technician.add_theme_font_override("font",SERIF)
		technician.add_theme_font_size_override("font_size",21)
		technician.add_theme_color_override("font_color",RED)
		technician.add_theme_stylebox_override("normal",paper)
		_place(card,technician,.59,.826,.77,.868)
		first_step.append_array([label,technician])
		var gear=Button.new()
		gear.flat=true
		gear.tooltip_text="Ayarlar"
		gear.accessibility_name="Ayarlar"
		gear.pressed.connect(_settings)
		_place(card,gear,.923,.008,.991,.104)
	next_member=_action(card,"Diğer karakter",.705,.915,.87,.978,_other_member, GREEN)
	_sizes()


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
	btn.add_theme_font_override("font",SERIF)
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
	if initialized:
		_remember_member()
	stack=stacks[gender]
	selected_outfit=member_modes[gender]
	history.clear()
	category=6 if stack.size() else -1
	picked=""
	page=0
	selected_gender = gender
	var is_female: bool = (gender == "female")
	female_frame.visible = is_female
	male_frame.visible = not is_female
	right_apple_badge.visible = not is_female
	name_input.text = member_names[gender]
	_apply_outfit()

func _place(parent: Control, node: Control, x: float,y: float,r: float,b: float) -> void:
	parent.add_child(node)
	node.anchor_left=x
	node.anchor_top=y
	node.anchor_right=r
	node.anchor_bottom=b

func _action(parent: Control, caption: String, x: float,y: float,r: float,b: float,fn: Callable, tone: Color=GREEN) -> Button:
	var btn := _create_cozy_button(caption,tone,INK)
	btn.pressed.connect(fn)
	_place(parent,btn,x,y,r,b)
	return btn

func _caption(parent: Control,caption: String, y: float, height: float) -> Label:
	var label:=Label.new()
	label.text=caption
	label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font",SERIF)
	label.add_theme_color_override("font_color",INK)
	label.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(parent,label,.025,y,.975,y+height)
	return label

func _make_wardrobe() -> void:
	selected_style=_create_selected_style()
	dress_controls=Control.new()
	_place(card,dress_controls,.54,.265,.82,.846)
	wardrobe_title=_caption(dress_controls,"Gardırop",.0,.105)
	wardrobe_title.add_theme_color_override("font_color",RED)
	for i in range(2):
		var x:=.025+i*.49
		types.append(_action(dress_controls,["Günlük","Önlük"][i],x,.134,x+.46,.243,_choose_type.bind(i)))
	for piece in range(2):
		var y:=.282+piece*.236
		piece_labels.append(_caption(dress_controls,"",y,.082))
		for j in range(5):
			var x:=.053+j*.184
			var button:=_action(dress_controls,"",x,y+.094,x+.151,y+.193,_pick.bind(piece,j), Color("#f6e3c4") if j==0 else Color(GameState.FABRICS[j]))
			button.tooltip_text=GameState.FABRIC_NAMES[j]
			button.accessibility_name=GameState.FABRIC_NAMES[j]
			swatches.append(button)
	_action(dress_controls,"Ana kombin",.09,.762,.91,.85,_restore,RED)
	_action(dress_controls,"Karakterlere dön",.09,.883,.91,.971,_back)
	var preview:=_action(card,"Odaları gez",.704,.918,.86,.977,_show_tour)
	preview.name="Tour"
	card.resized.connect(_sizes)
	_sizes()

func _sizes() -> void:
	var scale_factor:=clampf(card.size.x/1448.,.51,1.3)
	for child in dress_controls.get_children():
		child.add_theme_font_size_override("font_size",roundi((42 if child==wardrobe_title else 25)*scale_factor))
	if choose_button != null:
		choose_button.add_theme_font_size_override("font_size",roundi(40*scale_factor))

func _remember_member():
	stacks[selected_gender]=stack
	member_names[selected_gender]=name_input.text.strip_edges()
	member_modes[selected_gender]=selected_outfit

func _other_member():
	viewed[selected_gender]=true
	_select_gender("male" if selected_gender=="female" else "female")
	category=0 if stack.is_empty() else 6
	_apply_outfit()

func _open_wardrobe() -> void:
	editing=true
	viewed[selected_gender]=true
	name_input.release_focus()
	_apply_outfit()

func _back() -> void:
	if at_home:
		finished.emit()
		queue_free()
		return
	editing=false
	_apply_outfit()

func _choose_type(index:int) -> void:
	selected_outfit="casual" if index==0 else "scrubs"
	_apply_outfit()

func _pick(piece:int,value:int) -> void:
	palette[selected_gender][piece+(2 if selected_outfit=="scrubs" else 0)]=value
	_apply_outfit()

func _restore() -> void:
	picked=""
	history.clear()
	if selected_outfit=="casual":
		stack.clear()
		category=-1
	_pick(0,0)
	_pick(1,0)

func _apply_outfit() -> void:
	var female:=selected_gender=="female"
	var work:=selected_outfit=="scrubs"
	bg_rect.texture=tex_scrubs if work and editing else tex_casual
	for n in first_step: n.visible=not editing
	enter_button.visible=editing
	dress_controls.visible=editing
	card.get_node("Tour").visible=false
	if is_instance_valid(next_member):
		next_member.visible=editing
		next_member.text="Tekniker" if female else "Hekim"
	dress_controls.anchor_left=.54 if female else .17
	dress_controls.anchor_right=.82 if female else .45
	female_frame.visible=not editing and female
	male_frame.visible=not editing and not female
	right_apple_badge.visible=not female
	mat.set_shader_parameter("female",female)
	mat.set_shader_parameter("work",work)
	mat.set_shader_parameter("dressing",editing)
	for i in range(2):
		var active:=i==int(work)
		types[i].disabled=active
		types[i].add_theme_stylebox_override("disabled",selected_style)
		types[i].add_theme_color_override("font_disabled_color",Color("#fff3d7"))
		var dye:=int(palette[selected_gender][i+(2 if work else 0)])
		var garment: String = ("Üst" if work or female else "Ceket") if i==0 else ("Etek" if female and not work else "Pantolon")
		piece_labels[i].text=garment+"  ·  "+GameState.FABRIC_NAMES[dye]
		mat.set_shader_parameter("dye_top" if i==0 else "dye_bottom",dye!=0)
		mat.set_shader_parameter("upper" if i==0 else "lower",Color.WHITE if dye==0 else Color(GameState.FABRICS[dye]))
		for j in range(5):
			var btn:=swatches[5*i+j]
			btn.text=("✓" if dye==j else ("A" if j==0 else ""))
			btn.add_theme_color_override("font_color",INK if j==0 else Color.WHITE)
			btn.accessibility_name=garment+" "+GameState.FABRIC_NAMES[j]

	_refresh_layers()

func _create_selected_style() -> StyleBoxFlat:
	var style:=StyleBoxFlat.new()
	style.bg_color=RED
	style.border_color=INK
	style.set_border_width_all(3)
	style.set_corner_radius_all(14)
	return style

func _on_start_pressed() -> void:
	if name_input.text.strip_edges().is_empty():
		name_input.grab_focus()
		return
	SoundManager.play_unlock()
	viewed[selected_gender]=true
	_remember_member()
	if not at_home and not viewed["male" if selected_gender=="female" else "female"]:
		_other_member()
		return
	var team={}
	for role in ["female","male"]:
		team[role]={"name":member_names[role],"outfit":member_modes[role],"tones":palette[role],"layers":stacks[role]}
	if at_home:
		GameState.save_team(team,cat_style)
		_back()
		return
	if GameState.has_save() and not restart_confirmed:
		var confirm=ConfirmationDialog.new()
		confirm.title="Yeni oyun"
		confirm.dialog_text="Mevcut oyun yedeklenecek. Yeni bir başlangıç yapmak istiyor musun?"
		add_child(confirm)
		confirm.confirmed.connect(func():restart_confirmed=true; _on_start_pressed(); confirm.queue_free())
		confirm.canceled.connect(confirm.queue_free)
		confirm.popup_centered()
		return
	GameState.backup_save()
	GameState.start_new_game("female",member_modes["female"],palette["female"],member_names["female"],stacks["female"],cat_style)
	GameState.save_team(team,cat_style)
	get_tree().change_scene_to_file("res://scenes/StoryIntro.tscn")

func _continue_saved_game() -> void:
	GameState.load_game()
	get_tree().change_scene_to_file("res://scenes/ClinicMain.tscn" if GameState.intro_completed else "res://scenes/StoryIntro.tscn")

func _show_tour() -> void:
	var view := preload("res://scripts/RoomInteriorView.gd").new()
	view.tour_mode = true
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(view)
	view.back_to_map_requested.connect(view.queue_free)
	var gender := GameState.selected_gender
	var outfit := GameState.selected_outfit
	var clothing:=GameState.clothing
	var old_layers=GameState.layers
	var old_cat=GameState.cat_style
	GameState.choose_cat(cat_style)
	GameState.clothing=palette[selected_gender].duplicate()
	GameState.selected_gender = selected_gender
	GameState.set_layers(stack)
	view.call("_rebuild_3d_cat")
	GameState.selected_outfit = selected_outfit
	view.tree_exiting.connect(func():
		GameState.selected_gender = gender
		GameState.selected_outfit = outfit
		GameState.clothing = clothing
		GameState.set_layers(old_layers)
		GameState.choose_cat(old_cat)
	)
	view.next_room()

const Closet=preload("res://scripts/Dolap.gd")
const Catalog=preload("res://scripts/Parcalar.gd")
var stack:Array=[]
var category=-1
var page=0
var picked=""
var portrait:TextureRect
var extras:Control
var browse:Button
var history:Array=[]
var cached_stack:String=""

func _make_layers():
	pet_button=_action(card,"Turta",.013,.82,.126,.89,_pet_dialog,RED)
	portrait=TextureRect.new()
	portrait.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	portrait.mouse_filter=Control.MOUSE_FILTER_IGNORE
	_place(card,portrait,262./1448,234./1086,594./1448,898./1086)
	extras=Control.new()
	_place(dress_controls,extras,-.035,.025,1.035,.986)
	browse=_action(dress_controls,"Parçaları dene",.05,.012,.95,.116,_switch.bind(0),RED)
	card.resized.connect(_refresh_layers)
	for n in dress_controls.get_children():
		if n is Button and n.text in ["Ana kombin","Karakterlere dön"]:n.name="reset" if n.text=="Ana kombin" else "change"

func _switch(index):
	category=index
	page=0
	_refresh_layers()

func _mini(caption,x,y,w,h,action,tone=GREEN):
	var b=_action(extras,caption,x,y,x+w,y+h,action,tone)
	for key in ["normal","hover","pressed"]:
		var sty=b.get_theme_stylebox(key)
		sty.content_margin_left=1
		sty.content_margin_right=1
		sty.set_border_width_all(1)
	b.add_theme_font_size_override("font_size",maxi(10,roundi(21*card.size.x/1448.)))
	b.clip_text=true
	return b

func _step(delta):
	page+=delta
	_refresh_layers()

func _remember():
	history.push_back(stack.duplicate(true))
	if history.size()>48:history.pop_front()

func _undo():
	if history.size():stack=history.pop_back()
	picked=""
	_refresh_layers()

func _toggle(id):
	if id in Catalog.locks:return
	_remember()
	for e in stack:
		if e[0]==id:
			stack.erase(e)
			picked=""
			_refresh_layers()
			return
	if id in Catalog.glasses:
		stack=stack.filter(func(e):return not e[0] in Catalog.glasses)
	stack.append([id,0])
	picked=id
	_refresh_layers()

func _preset(id):
	_remember()
	stack=[]
	for item in _sets()[id]:stack.append([item,0])
	picked=""
	_refresh_layers()

func _focus_piece(id):
	picked=id
	_refresh_layers()

func _move_piece(offset):
	for i in stack.size():
		if stack[i][0]==picked and i+offset>=0 and i+offset<stack.size():
			_remember()
			stack.insert(i+offset,stack.pop_at(i))
			break
	_refresh_layers()

func _tone(index):
	for e in stack:
		if e[0]==picked:
			_remember()
			e[1]=index
	_refresh_layers()

func _refresh_layers():
	if not is_instance_valid(extras):return
	pet_button.visible=editing
	var man=selected_gender=="male"
	portrait.anchor_left=(810. if man else 262.)/1448.
	portrait.anchor_right=(1142. if man else 594.)/1448.
	var daily=editing and selected_outfit=="casual"
	var active=daily and category>=0
	browse.visible=daily and not active
	wardrobe_title.visible=not daily
	for n in dress_controls.get_children():
		if n!=extras and n!=browse and n!=wardrobe_title:n.visible=not active
	extras.visible=active
	portrait.visible=daily and stack.size()>0
	mat.set_shader_parameter("custom_doll",portrait.visible)
	if portrait.visible and cached_stack!=selected_gender+str(stack):
		cached_stack=selected_gender+str(stack)
		portrait.texture=Closet.render(stack,selected_gender)
	if not active:return
	for n in extras.get_children():
		extras.remove_child(n)
		n.queue_free()
	for i in 6:
		if i==2 and man:
			_mini("Turta",.672,0,.324,.082,_pet_dialog,RED)
			continue
		_mini(["Üst","Alt","Elbise","Ayakkabı","Aksesuar","Kombin"][i],(i%3)*.336,floori(i/3.)*.091,.324,.082,_switch.bind(i),RED if category==i else GREEN)
	var ids=[]
	if category==6:
		for e in stack:ids.push_front(e[0])
	elif category==5:ids=_sets().keys()
	else:
		for id in Catalog.items:
			if id.begins_with("m_")==man and Catalog.items[id][0]==category:ids.append(id)
	var pages=maxi(1,ceili(ids.size()/6.))
	page=clampi(page,0,pages-1)
	for i in mini(6,ids.size()-6*page):
		var id=ids[page*6+i]
		var item=_sets()[id][0] if category==5 else id
		var y=.192+floori(i/3.)*.193
		var x=i%3*.336
		var selected=stack.any(func(e):return e[0]==id)
		var title=id if category==5 else Catalog.items[id][1]
		var action=_preset if category==5 else (_focus_piece if category==6 else _toggle)
		var btn=_mini("",x,y,.324,.181,action.bind(id),RED if picked==id else (GREEN if selected else Color("#fff3db")))
		if item in Catalog.locks:
			btn.disabled=true
			title="Kilitli"
			btn.tooltip_text="Yakında"
			btn.add_theme_stylebox_override("disabled",btn.get_theme_stylebox("normal"))
		var icon=TextureRect.new()
		icon.texture=load("res://assets/dolap/"+("face_" if item in Catalog.glasses else "")+item+".png")
		icon.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_place(btn,icon,.06,.045,.94,.71)
		var label=_caption(btn,title,.71,.265)
		label.add_theme_font_size_override("font_size",maxi(9,roundi(17*card.size.x/1448.)))
		if selected:label.add_theme_color_override("font_color",Color.WHITE)
		btn.accessibility_name=title
	_mini("‹",0,.58,.15,.08,_step.bind(-1))
	_mini("Katlar "+str(stack.size())+"   ·   "+str(page+1)+"/"+str(pages),.166,.58,.662,.08,_switch.bind(6),RED if category==6 else GREEN)
	_mini("›",.844,.58,.15,.08,_step.bind(1))
	if picked!="":
		for i in Closet.DYES.size():
			_mini("A" if i==0 else "",i*.125,.678,.113,.073,_tone.bind(i),Color(Closet.DYES[i]) if i else INK)
		_mini("Alta",0,.767,.32,.089,_move_piece.bind(-1))
		_mini("Üste",.336,.767,.32,.089,_move_piece.bind(1))
		_mini("Çıkar",.672,.767,.32,.089,_toggle.bind(picked),RED)
	else:
		var note=_caption(extras,"Son seçtiğin en üstte." if category!=6 else "Üstten alta · Düzenlemek için seç",.69,.14)
		note.add_theme_font_size_override("font_size",maxi(10,roundi(20*card.size.x/1448.)))
	_mini("Geri al",0,.88,.32,.105,_undo)
	_mini("Ana kıyafet",.336,.88,.32,.105,_restore,RED)
	_mini("Önlük",.672,.88,.32,.105,_choose_type.bind(1))

func _sets():
	return Catalog.sets if selected_gender=="female" else Catalog.maleSets

func _pet_dialog():
	var cover=ColorRect.new()
	cover.color=Color(0.14,0.08,0.03,.74)
	_place(card,cover,0,0,1,1)
	var box=Panel.new()
	var paper=StyleBoxFlat.new()
	paper.bg_color=Color("#f7e8c9")
	paper.border_color=INK
	paper.set_corner_radius_all(22)
	paper.set_border_width_all(3)
	box.add_theme_stylebox_override("panel",paper)
	_place(cover,box,.16,.05,.84,.95)
	var title=_caption(box,"Turta  ·  "+Catalog.cats[cat_style],.01,.09)
	title.add_theme_font_size_override("font_size",roundi(card.size.x*.025))
	for i in 9:
		var x=.035+(i%3)*.315
		var y=.11+floori(i/3.)*.25
		var b=_action(box,"",x,y,x+.30,y+.235,_wear_cat.bind(i,cover),RED if i==cat_style else GREEN)
		var cat=TextureRect.new()
		cat.texture=load("res://assets/dolap/turta%d.png"%i)
		cat.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		cat.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		cat.mouse_filter=Control.MOUSE_FILTER_IGNORE
		_place(b,cat,.02,.03,.98,.76)
		var lbl=_caption(b,Catalog.cats[i] if i<7 else "Kilitli · Yakında",.76,.22)
		lbl.add_theme_color_override("font_color",Color("#fff6db"))
		lbl.add_theme_font_size_override("font_size",maxi(10,roundi(card.size.x*.016)))
		if i>=7:
			b.disabled=true
			b.add_theme_stylebox_override("disabled",b.get_theme_stylebox("normal"))
			b.modulate=Color(.78,.74,.7)
	_action(box,"Gardıroba dön",.24,.877,.76,.97,cover.queue_free,RED)

func _wear_cat(i,cover):
	if i>=7:return
	cat_style=i
	cover.queue_free()
	_pet_dialog()
