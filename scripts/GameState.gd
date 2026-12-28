extends Node

signal state_changed
signal achievement_unlocked(ach_id: String, ach_data: Dictionary)

const SAVE_PATH: String = "user://elmaliturta_save.json"

# Yaratıcı Kazanımlar (Başarımlar) Kataloğu (Web/Mobil %100 uyumlu ikon eşleşmeli)
const ACHIEVEMENT_DEFS: Dictionary = {
	"pisi_pisi_hunter": {
		"title": "Pisi Pisi Avcısı!",
		"icon": "paw",
		"desc": "Patiye batan sinsi pisi pisi otunu cımbızla tereyağından kıl çeker gibi çıkardın!",
		"bonus": 15
	},
	"dust_buster": {
		"title": "Toz Duman Fatihi",
		"icon": "broom",
		"desc": "Odanın içine girip yılların tozunu ve örümcek ağlarını kendi ellerinle süpürdün!",
		"bonus": 10
	},
	"heart_whisperer": {
		"title": "Kalp Fısıldayan",
		"icon": "cross",
		"desc": "Stetoskopla ilk minik hastanın kalp ritmini yakalayıp şefkatle iyileştirdin!",
		"bonus": 15
	},
	"lens_master": {
		"title": "Merceklerin Efendisi",
		"icon": "star",
		"desc": "Görüntüyü kristal netliğine kavuşturup gizli bulguları tek tek yakaladın!",
		"bonus": 20
	},
	"five_star_ward": {
		"title": "Beş Yıldızlı Pati Oteli",
		"icon": "bed",
		"desc": "Yatar Hasta Odası'nda yatan bir dostumuzun tüm bakımlarını yapıp sağlıkla taburcu ettin!",
		"bonus": 30
	},
	"apple_charm": {
		"title": "Elmalıturta'nın Uğuru",
		"icon": "apple",
		"desc": "Kliniğin maskot kedisini sevip mırlatarak tüm kliniğe neşe saçtın!",
		"bonus": 10
	},
	"town_chief_vet": {
		"title": "Sahil Kasabasının Başhekimi",
		"icon": "medal",
		"desc": "Kliniğin 5 odasını da açıp kasabanın en güvenilen veteriner kliniğini kurdun!",
		"bonus": 50
	},
	"tooth_fairy": {
		"title": "İnci Gibi Gülüşler",
		"icon": "star",
		"desc": "Diş taşlarını pırıl pırıl temizleyip minik dostumuza ferah bir gülüş kazandırdın!",
		"bonus": 20
	},
	"cool_healer": {
		"title": "Ateş Savar Hekim",
		"icon": "cross",
		"desc": "Yüksek ateşi ölçüp buz kompresiyle tam zamanında normale düşürdün!",
		"bonus": 20
	},
	"bubble_rescuer": {
		"title": "Köpük Banyosu Ustası",
		"icon": "paw",
		"desc": "Davetsiz pireleri temizleyip lavantalı köpük banyosuyla tüyleri mis gibi yaptın!",
		"bonus": 20
	},
	"xray_master": {
		"title": "Keskin Gözlü Ortopedist",
		"icon": "medal",
		"desc": "Röntgen taramasıyla kırık hattını bulup ateli kusursuzca sabitledin!",
		"bonus": 25
	}
}

var selected_gender: String = "female"
var selected_outfit: String = "casual"
# Zero retains the original material for that particular garment.
const FABRICS = ["", "78753c", "8f3139", "a96532", "424a30"]
const FABRIC_NAMES = ["Orijinal", "Zeytin", "Bordo", "Tarçın", "Orman"]
var clothing: Array = [0,0,0,0]
var layers:Array=[]
var look:Texture2D
const Closet=preload("res://scripts/Dolap.gd")
func set_layers(raw):
	layers=Closet.clean(raw,selected_gender)
	look=Closet.render(layers,selected_gender) if not layers.is_empty() else null

func custom_look()->bool:
	return selected_outfit=="casual" and look!=null


func fabric(piece: int, original: Color) -> Color:
	if custom_look():return Closet.color(layers,piece,original)
	var index := int(clothing[piece + (2 if selected_outfit == "scrubs" else 0)])
	return original if index == 0 else Color(FABRICS[index])

func read_clothing(raw: Variant) -> Array:
	var clean := [0,0,0,0]
	if raw is Array and raw.size()==4:
		for j in range(4):
			if typeof(raw[j]) in [TYPE_INT,TYPE_FLOAT] and int(raw[j]) in range(FABRICS.size()):
				clean[j]=int(raw[j])
	return clean

var doctor_name: String = "Dr. Elif"
const cat_name="Turta"
var cat_style:int=1
func choose_cat(value):
	cat_style=int(value) if (value is float or value is int) and value>=0 and value<=6 else 1

func update_wardrobe(new_name:String,outfit:String,tones:Array,pieces:Array,cat:int):
	doctor_name=new_name.strip_edges().left(36)
	selected_outfit=outfit
	clothing=read_clothing(tones)
	set_layers(pieces)
	choose_cat(cat)
	save_game()
	state_changed.emit()

var coins: int = 60
var reputation: int = 0
var day: int = 1
var treated_count: int = 0
var intro_completed: bool = false

var rooms: Dictionary = {}
var unlocked_achievements: Array[String] = []

# Yatar Hasta Odası — 6 kafes ve 2 yoğun bakım ünitesi
# Her dolu yatak: { "occupied": true, "pet": "...", "note": "...", "recovery": 0.0..100.0, "need": "" / "food" / "serum" / "love", "reward": 160, "rep": 10 }
var ward_beds: Array[Dictionary] = []

func _ready() -> void:
	reset_default_state()
	load_game()
	get_tree().root.size_changed.connect(_apply_mobile_ui_scale)
	call_deferred("_apply_mobile_ui_scale")

func _apply_mobile_ui_scale() -> void:
	var win_sz: Vector2i = DisplayServer.window_get_size()
	if win_sz.x <= 0 or win_sz.y <= 0:
		return
	# Telefon ekranlarında (dikey veya küçük yatay mobil ekran) yazıları ve butonları otomatik büyüt!
	if win_sz.y > win_sz.x * 1.05:
		get_tree().root.content_scale_factor = 1.48
	elif win_sz.x < 960 or win_sz.y < 500:
		get_tree().root.content_scale_factor = 1.22
	else:
		get_tree().root.content_scale_factor = 1.0

func reset_default_state() -> void:
	unlocked_achievements = []
	ward_beds.clear()
	for slot in range(8):
		ward_beds.append({"occupied": false, "pet": "", "note": "", "recovery": 0.0, "need": "", "reward": 0, "rep": 0})
	rooms = {
		"xray":{"name":"Röntgen","unlocked":true,"cleaned":true,"level":1,"unlock_cost":0,"clean_cost":0,"upgrade_cost":210,"desc":"Bodrum kattaki röntgen odası."},
		"reception": {
			"name": "Resepsiyon & Bekleme Odası",
			"unlocked": true,
			"cleaned": false,
			"level": 1,
			"unlock_cost": 0,
			"clean_cost": 0,
			"upgrade_cost": 120,
			"desc": "Hasta sahiplerinin karşılandığı, elmalı tasmalı maskot kedimizin misafirleri selamladığı sıcak giriş alanı."
		},
		"exam": {
			"name": "Muayene Odası",
			"unlocked": true,
			"cleaned": false,
			"level": 1,
			"unlock_cost": 0,
			"clean_cost": 15,
			"upgrade_cost": 150,
			"desc": "Pisi pisi otu çıkarma, pansuman, ateş ölçümü ve stetoskop muayenelerinin yapıldığı ana oda."
		},
		"lab": {
			"name": "Laboratuvar",
			"unlocked": false,
			"cleaned": false,
			"level": 1,
			"unlock_cost": 140,
			"clean_cost": 20,
			"upgrade_cost": 210,
			"desc": "Mikroskop incelemesi ve kan tahlili gerektiren vakaları açar ve tedavi gelirini artırır."
		},
		"ward": {
			"name": "Yatar Hasta Odası",
			"unlocked": false,
			"cleaned": false,
			"level": 1,
			"unlock_cost": 220,
			"clean_cost": 30,
			"upgrade_cost": 320,
			"desc": "6 kafes ve 2 yoğun bakım ünitesiyle yatarak tedavi gören hastaların dinlendiği, mama ve serum bakımı aldığı oda."
		},
		"ultrasound": {
			"name": "Ultrason & Görüntüleme",
			"unlocked": false,
			"cleaned": false,
			"level": 1,
			"unlock_cost": 320,
			"clean_cost": 40,
			"upgrade_cost": 380,
			"desc": "Ultrason cihazıyla anne adayı kedilerin ve iç hastalık vakalarının görüntülendiği uzmanlık odası."
		}
	}

func start_new_game(gender: String, outfit: String, garments: Array = [], chosen_name: String = "", pieces:Array=[],cat:int=1) -> void:
	clothing = read_clothing(garments)
	selected_gender = gender
	set_layers(pieces)
	selected_outfit = outfit
	doctor_name = "Dr. Elif" if gender == "female" else "Dr. Mert"
	if not chosen_name.strip_edges().is_empty():
		doctor_name = chosen_name.strip_edges()
	choose_cat(cat)
	coins = 60
	reputation = 0
	day = 1
	treated_count = 0
	intro_completed = false
	reset_default_state()
	save_game()
	emit_signal("state_changed")

func is_clinic_ready_for_patients() -> bool:
	return bool(rooms["reception"]["cleaned"]) and bool(rooms["exam"]["cleaned"])

func unlock_achievement(ach_id: String) -> bool:
	if not ACHIEVEMENT_DEFS.has(ach_id):
		return false
	if unlocked_achievements.has(ach_id):
		return false
	unlocked_achievements.append(ach_id)
	var ach_info: Dictionary = ACHIEVEMENT_DEFS[ach_id]
	var bonus: int = int(ach_info.get("bonus", 0))
	coins += bonus
	reputation += 2
	save_game()
	emit_signal("achievement_unlocked", ach_id, ach_info)
	emit_signal("state_changed")
	return true

func check_all_rooms_achievement() -> void:
	for k: Variant in rooms.keys():
		var r: Dictionary = rooms[String(k)]
		if not bool(r["unlocked"]) or not bool(r["cleaned"]):
			return
	unlock_achievement("town_chief_vet")

func unlock_room(room_id: String) -> bool:
	if not rooms.has(room_id):
		return false
	var r: Dictionary = rooms[room_id]
	if bool(r["unlocked"]):
		return false
	var cost: int = int(r["unlock_cost"])
	if coins < cost:
		return false
	coins -= cost
	r["unlocked"] = true
	save_game()
	emit_signal("state_changed")
	return true

func clean_room(room_id: String) -> bool:
	if not rooms.has(room_id):
		return false
	var r: Dictionary = rooms[room_id]
	if not bool(r["unlocked"]) or bool(r["cleaned"]):
		return false
	var cost: int = int(r["clean_cost"])
	if coins < cost:
		return false
	coins -= cost
	r["cleaned"] = true
	reputation += 2
	save_game()
	unlock_achievement("dust_buster")
	check_all_rooms_achievement()
	emit_signal("state_changed")
	return true

func upgrade_room(room_id: String) -> bool:
	if not rooms.has(room_id):
		return false
	var r: Dictionary = rooms[room_id]
	if not bool(r["unlocked"]) or not bool(r["cleaned"]):
		return false
	if int(r["level"]) >= 5:
		return false
	var cost: int = int(r["upgrade_cost"])
	if coins < cost:
		return false
	coins -= cost
	r["level"] = int(r["level"]) + 1
	r["upgrade_cost"] = int(round(float(cost) * 1.6))
	reputation += 5
	save_game()
	emit_signal("state_changed")
	return true

# Yatar Hasta Odası Yardımcıları
func has_free_ward_bed() -> bool:
	if not bool(rooms["ward"]["unlocked"]) or not bool(rooms["ward"]["cleaned"]):
		return false
	for b: Dictionary in ward_beds:
		if not bool(b["occupied"]):
			return true
	return false

func get_occupied_ward_count() -> int:
	var c: int = 0
	for b: Dictionary in ward_beds:
		if bool(b["occupied"]):
			c += 1
	return c

func get_ready_to_discharge_ward_count() -> int:
	var c: int = 0
	for b: Dictionary in ward_beds:
		if bool(b["occupied"]) and float(b["recovery"]) >= 100.0:
			c += 1
	return c

func admit_patient_to_ward(pet_name: String, note_text: String, base_reward: int, base_rep: int, preferred: int = -1) -> int:
	var needs: Array[String] = ["food", "serum", "love"]
	for i: int in range(ward_beds.size()):
		if (preferred == -1 or i == preferred) and not bool(ward_beds[i]["occupied"]):
			ward_beds[i] = {
				"occupied": true,
				"pet": pet_name,
				"note": note_text,
				"recovery": 15.0,
				"need": needs[i % needs.size()],
				"reward": base_reward,
				"rep": base_rep
			}
			save_game()
			emit_signal("state_changed")
			return i
	return -1

func care_ward_bed(bed_idx: int) -> bool:
	if bed_idx < 0 or bed_idx >= ward_beds.size():
		return false
	var b: Dictionary = ward_beds[bed_idx]
	if not bool(b["occupied"]):
		return false
	b["recovery"] = minf(100.0, float(b["recovery"]) + 38.0)
	b["need"] = ""
	save_game()
	emit_signal("state_changed")
	return true

func discharge_ward_bed(bed_idx: int) -> Dictionary:
	if bed_idx < 0 or bed_idx >= ward_beds.size():
		return {}
	var b: Dictionary = ward_beds[bed_idx]
	if not bool(b["occupied"]) or float(b["recovery"]) < 100.0:
		return {}
	var ward_lvl: int = int(rooms["ward"]["level"])
	var mult: float = 1.0 + float(ward_lvl - 1) * 0.25
	var final_gold: int = int(round(float(b["reward"]) * mult))
	var final_rep: int = int(b["rep"])
	var pet_str: String = String(b["pet"])

	ward_beds[bed_idx] = {"occupied": false, "pet": "", "note": "", "recovery": 0.0, "need": "", "reward": 0, "rep": 0}
	add_reward(final_gold, final_rep)
	unlock_achievement("five_star_ward")
	return {"gold": final_gold, "rep": final_rep, "pet": pet_str}

func tick_ward_recovery(delta: float) -> void:
	if not bool(rooms["ward"]["unlocked"]) or not bool(rooms["ward"]["cleaned"]):
		return
	var needs: Array[String] = ["food", "serum", "love"]
	var changed_complete: bool = false
	for i: int in range(ward_beds.size()):
		var b: Dictionary = ward_beds[i]
		if bool(b["occupied"]) and float(b["recovery"]) < 100.0:
			var before: float = float(b["recovery"])
			var speed: float = 3.2 if String(b["need"]) == "" else 1.4
			var after: float = minf(100.0, before + speed * delta)
			b["recovery"] = after
			if before < 55.0 and after >= 55.0 and String(b["need"]) == "":
				b["need"] = needs[(i + int(after)) % needs.size()]
			if before < 100.0 and after >= 100.0:
				b["need"] = ""
				changed_complete = true
	if changed_complete:
		save_game()
		emit_signal("state_changed")

func add_reward(gold: int, rep: int) -> void:
	coins += gold
	reputation += rep
	treated_count += 1
	if treated_count % 4 == 0:
		day += 1
	save_game()
	emit_signal("state_changed")

func get_unlocked_clean_rooms() -> Array[String]:
	var result: Array[String] = []
	for k: Variant in rooms.keys():
		var key_str: String = String(k)
		if bool(rooms[key_str]["unlocked"]) and bool(rooms[key_str]["cleaned"]):
			result.append(key_str)
	return result

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) and intro_completed

func load_art_texture(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var tex: Resource = load(res_path)
		if tex is Texture2D:
			return tex as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null

func save_game() -> void:
	var data: Dictionary = _build_save_dict()
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()

func _build_save_dict() -> Dictionary:
	return {
		"selected_gender": selected_gender,
		"selected_outfit": selected_outfit,
		"clothing": clothing.duplicate(),
		"layers":layers.duplicate(true),
		"doctor_name": doctor_name,
		"cat_name": cat_name,
		"cat_style":cat_style,
		"coins": coins,
		"reputation": reputation,
		"day": day,
		"treated_count": treated_count,
		"intro_completed": intro_completed,
		"rooms": rooms,
		"unlocked_achievements": unlocked_achievements,
		"ward_beds": ward_beds
	}

func export_save_code() -> String:
	var json_str: String = JSON.stringify(_build_save_dict())
	var raw: PackedByteArray = json_str.to_utf8_buffer()
	var comp: PackedByteArray = raw.compress(FileAccess.COMPRESSION_DEFLATE)
	return "ETK1:" + str(raw.size()) + ":" + Marshalls.raw_to_base64(comp)

func import_save_code(code_str: String) -> bool:
	var trimmed: String = code_str.strip_edges()
	if not trimmed.begins_with("ETK1:"):
		return false
	var parts: PackedStringArray = trimmed.split(":")
	if parts.size() != 3:
		return false
	var orig_size: int = int(parts[1])
	if orig_size <= 10 or orig_size > 500000:
		return false
	var comp: PackedByteArray = Marshalls.base64_to_raw(parts[2])
	if comp.is_empty():
		return false
	var raw: PackedByteArray = comp.decompress(orig_size, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty():
		return false
	var parsed: Variant = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	_apply_save_dict(parsed as Dictionary)
	save_game()
	emit_signal("state_changed")
	return true

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	_apply_save_dict(parsed as Dictionary)

func _apply_save_dict(dict: Dictionary) -> void:
	selected_gender = String(dict.get("selected_gender", "female"))
	selected_outfit = String(dict.get("selected_outfit", "casual"))
	clothing = read_clothing(dict.get("clothing",[]))
	set_layers(dict.get("layers",[]))
	doctor_name = String(dict.get("doctor_name", "Dr. Elif"))
	choose_cat(dict.get("cat_style",1))
	coins = int(dict.get("coins", 60))
	reputation = int(dict.get("reputation", 0))
	day = int(dict.get("day", 1))
	treated_count = int(dict.get("treated_count", 0))
	intro_completed = bool(dict.get("intro_completed", false))

	var saved_rooms: Variant = dict.get("rooms", {})
	if typeof(saved_rooms) == TYPE_DICTIONARY:
		var sr_dict: Dictionary = saved_rooms
		for k: Variant in rooms.keys():
			var key_str: String = String(k)
			if sr_dict.has(key_str) and typeof(sr_dict[key_str]) == TYPE_DICTIONARY:
				var saved_r: Dictionary = sr_dict[key_str]
				var target_r: Dictionary = rooms[key_str]
				for field: Variant in target_r.keys():
					var f_str: String = String(field)
					# Oda ismi ve açıklamasını yeni sürümden koruyalım, ilerleme verilerini yükleyelim
					if f_str in ["unlocked", "cleaned", "level", "upgrade_cost"] and saved_r.has(f_str):
						target_r[f_str] = saved_r[f_str]

	var saved_ach: Variant = dict.get("unlocked_achievements", [])
	if typeof(saved_ach) == TYPE_ARRAY:
		unlocked_achievements.clear()
		var ach_arr: Array = saved_ach
		for item: Variant in ach_arr:
			unlocked_achievements.append(String(item))

	var saved_beds: Variant = dict.get("ward_beds", [])
	if typeof(saved_beds) == TYPE_ARRAY:
		var b_arr: Array = saved_beds
		for i: int in range(mini(b_arr.size(), ward_beds.size())):
			if typeof(b_arr[i]) == TYPE_DICTIONARY:
				var sb: Dictionary = b_arr[i]
				ward_beds[i] = {
					"occupied": bool(sb.get("occupied", false)),
					"pet": String(sb.get("pet", "")),
					"note": String(sb.get("note", "")),
					"recovery": float(sb.get("recovery", 0.0)),
					"need": String(sb.get("need", "")),
					"reward": int(sb.get("reward", 0)),
					"rep": int(sb.get("rep", 0))
				}
