extends Control
class_name ClinicActorsLayer

signal cat_petted

# İzometrik kroki üzerindeki yürüyüş düğümleri (mobilyaların dışındaki gerçek boş zemin noktaları)
const WAYPOINTS: Dictionary = {
	"reception": Vector2(0.45, 0.68),
	"hallway": Vector2(0.53, 0.56),
	"exam": Vector2(0.61, 0.73),
	"upper_door": Vector2(0.58, 0.45),
	"lab": Vector2(0.38, 0.25),
	"ultrasound": Vector2(0.66, 0.28),
	"ward": Vector2(0.81, 0.33)
}

const UPPER_ROOMS: Array[String] = ["lab", "ultrasound", "ward"]

var map_rect: Rect2 = Rect2(0, 0, 800, 600)
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var anim_time: float = 0.0

# Hekim durumu (Resepsiyon bankosunun sağ önündeki boş taş zeminde başlar)
var doc_pos_norm: Vector2 = Vector2(0.45, 0.68)
var doc_current_node: String = "reception"
var doc_path: Array[Vector2] = []
var doc_facing: float = -1.0
var doc_walk_phase: float = 0.0
var doc_idle_timer: float = 4.0
var doc_is_walking: bool = false

# Maskot Kedi durumu (Resepsiyondaki bordo halının üzerinde başlar!)
var cat_pos_norm: Vector2 = Vector2(0.33, 0.74)
var cat_current_node: String = "reception"
var cat_path: Array[Vector2] = []
var cat_facing: float = 1.0
var cat_walk_phase: float = 0.0
var cat_idle_timer: float = 3.0
var cat_is_walking: bool = false
var cat_is_sleeping: bool = false
var cat_jump_offset: float = 0.0
var cat_heart_timer: float = 0.0
var cat_hover: bool = false

func _ready() -> void:
	rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func try_pet_cat_at(pos: Vector2) -> bool:
	var cat_pt: Vector2 = _get_cat_screen_pos() + Vector2(0.0, -14.0)
	if pos.distance_to(cat_pt) <= 32.0:
		cat_is_sleeping = false
		cat_jump_offset = 14.0
		cat_heart_timer = 1.6
		emit_signal("cat_petted")
		return true
	return false

func update_cat_hover(pos: Vector2) -> bool:
	var cat_pt: Vector2 = _get_cat_screen_pos() + Vector2(0.0, -14.0)
	var near_cat: bool = pos.distance_to(cat_pt) <= 28.0
	if near_cat != cat_hover:
		cat_hover = near_cat
		queue_redraw()
	return near_cat

func set_drawn_map_rect(r: Rect2) -> void:
	map_rect = r
	queue_redraw()

func command_doctor_to_room(target_room: String) -> void:
	if not WAYPOINTS.has(target_room):
		return
	doc_path = _build_path(doc_current_node, target_room, Vector2(-0.02, 0.01))
	doc_current_node = target_room
	doc_idle_timer = 7.0

func command_cat_to_room(target_room: String) -> void:
	if not WAYPOINTS.has(target_room):
		return
	cat_is_sleeping = false
	cat_path = _build_path(cat_current_node, target_room, Vector2(0.04, 0.03))
	cat_current_node = target_room
	cat_idle_timer = 6.0

func _build_path(from_node: String, to_node: String, final_offset: Vector2) -> Array[Vector2]:
	var steps: Array[String] = []
	if from_node != to_node:
		var from_upper: bool = UPPER_ROOMS.has(from_node)
		var to_upper: bool = UPPER_ROOMS.has(to_node)
		if from_upper and to_upper:
			steps.append("upper_door")
			steps.append(to_node)
		elif from_upper and not to_upper:
			steps.append("upper_door")
			steps.append("hallway")
			if to_node != "hallway":
				steps.append(to_node)
		elif not from_upper and to_upper:
			if from_node != "hallway":
				steps.append("hallway")
			steps.append("upper_door")
			steps.append(to_node)
		else:
			if from_node != "hallway" and to_node != "hallway":
				steps.append("hallway")
			steps.append(to_node)
	else:
		steps.append(to_node)

	var pts: Array[Vector2] = []
	for i: int in range(steps.size()):
		var node_name: String = steps[i]
		var base_pt: Vector2 = WAYPOINTS[node_name]
		if i == steps.size() - 1:
			base_pt += final_offset
		pts.append(base_pt)
	return pts

func _process(delta: float) -> void:
	anim_time += delta
	_update_doctor(delta)
	_update_cat(delta)
	queue_redraw()

func _update_doctor(delta: float) -> void:
	if not doc_path.is_empty():
		doc_is_walking = true
		var target: Vector2 = doc_path[0]
		var diff: Vector2 = target - doc_pos_norm
		var dist: float = diff.length()
		var speed: float = 0.20
		if absf(diff.x) > 0.002:
			doc_facing = 1.0 if diff.x >= 0.0 else -1.0
		if dist <= speed * delta:
			doc_pos_norm = target
			doc_path.remove_at(0)
		else:
			doc_pos_norm += (diff / dist) * speed * delta
		doc_walk_phase += delta * 11.0
	else:
		doc_is_walking = false
		doc_idle_timer -= delta
		if doc_idle_timer <= 0.0:
			var open_rooms: Array[String] = GameState.get_unlocked_clean_rooms()
			if open_rooms.size() > 1:
				var pick: String = open_rooms[rng.randi_range(0, open_rooms.size() - 1)]
				command_doctor_to_room(pick)
			doc_idle_timer = rng.randf_range(7.0, 11.0)

func _update_cat(delta: float) -> void:
	if cat_heart_timer > 0.0:
		cat_heart_timer = maxf(0.0, cat_heart_timer - delta)
	if cat_jump_offset > 0.0:
		cat_jump_offset = maxf(0.0, cat_jump_offset - delta * 45.0)

	if not cat_path.is_empty():
		cat_is_walking = true
		cat_is_sleeping = false
		var target: Vector2 = cat_path[0]
		var diff: Vector2 = target - cat_pos_norm
		var dist: float = diff.length()
		var speed: float = 0.14
		if absf(diff.x) > 0.002:
			cat_facing = 1.0 if diff.x >= 0.0 else -1.0
		if dist <= speed * delta:
			cat_pos_norm = target
			cat_path.remove_at(0)
		else:
			cat_pos_norm += (diff / dist) * speed * delta
		cat_walk_phase += delta * 14.0
	else:
		cat_is_walking = false
		cat_idle_timer -= delta
		if cat_idle_timer <= 0.0:
			var open_rooms: Array[String] = GameState.get_unlocked_clean_rooms()
			if open_rooms.is_empty():
				cat_idle_timer = 4.0
				return
			if rng.randf() < 0.35:
				cat_is_sleeping = true
				cat_idle_timer = rng.randf_range(4.5, 7.0)
			else:
				var pick: String = open_rooms[rng.randi_range(0, open_rooms.size() - 1)]
				var jitter: Vector2 = Vector2(rng.randf_range(-0.04, 0.05), rng.randf_range(-0.02, 0.04))
				cat_is_sleeping = false
				cat_path = _build_path(cat_current_node, pick, jitter)
				cat_current_node = pick
				cat_idle_timer = rng.randf_range(5.0, 9.0)

func _get_cat_screen_pos() -> Vector2:
	return map_rect.position + Vector2(cat_pos_norm.x * map_rect.size.x, cat_pos_norm.y * map_rect.size.y)

func _get_doc_screen_pos() -> Vector2:
	return map_rect.position + Vector2(doc_pos_norm.x * map_rect.size.x, doc_pos_norm.y * map_rect.size.y)

func _gui_input(event: InputEvent) -> void:
	var cat_pt: Vector2 = _get_cat_screen_pos() + Vector2(0.0, -14.0)
	if event is InputEventMouseMotion:
		var motion: InputEventMouseMotion = event as InputEventMouseMotion
		var near_cat: bool = motion.position.distance_to(cat_pt) <= 28.0
		if near_cat != cat_hover:
			cat_hover = near_cat
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if cat_hover else Control.CURSOR_ARROW
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.position.distance_to(cat_pt) <= 30.0:
				cat_is_sleeping = false
				cat_jump_offset = 14.0
				cat_heart_timer = 1.6
				emit_signal("cat_petted")
				accept_event()

func _draw() -> void:
	if map_rect.size.x <= 10.0:
		return
	var doc_pt: Vector2 = _get_doc_screen_pos()
	var cat_pt: Vector2 = _get_cat_screen_pos()

	# Y eksenine göre derinlik sıralaması (önde olan sonra çizilir)
	if doc_pt.y < cat_pt.y:
		_draw_doctor(doc_pt)
		_draw_cat(cat_pt)
	else:
		_draw_cat(cat_pt)
		_draw_doctor(doc_pt)

func _draw_ellipse_shadow(center: Vector2, rx: float, ry: float) -> void:
	var pts: PackedVector2Array = PackedVector2Array()
	for i: int in range(16):
		var a: float = TAU * float(i) / 16.0
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, Color(0.18, 0.13, 0.09, 0.30))

func _draw_doctor(feet_pos: Vector2) -> void:
	var bob: float = absf(sin(doc_walk_phase)) * 3.5 if doc_is_walking else sin(anim_time * 2.4) * 1.0
	var leg_swing: float = sin(doc_walk_phase) * 5.0 if doc_is_walking else 0.0

	_draw_ellipse_shadow(feet_pos, 15.0, 6.0)

	var is_female: bool = (GameState.selected_gender == "female")
	var is_scrubs: bool = (GameState.selected_outfit == "scrubs")

	var top_col: Color = Color("#657644") if is_female else Color("#8d332a")
	var bottom_col: Color = Color("#7d2e2b") if (is_female and not is_scrubs) else top_col.darkened(0.15)
	if not is_female and not is_scrubs:
		top_col = Color("#9b6234")
		bottom_col = Color("#3e4d34")

	var base: Vector2 = feet_pos - Vector2(0.0, bob)

	# Ayaklar / Bacaklar
	draw_circle(base + Vector2(-5.0 + leg_swing, -3.0), 4.2, Color("#2f241d"))
	draw_circle(base + Vector2(5.0 - leg_swing, -3.0), 4.2, Color("#2f241d"))
	draw_rect(Rect2(base + Vector2(-7.0 + leg_swing * 0.5, -16.0), Vector2(5.5, 13.0)), bottom_col)
	draw_rect(Rect2(base + Vector2(1.5 - leg_swing * 0.5, -16.0), Vector2(5.5, 13.0)), bottom_col)

	# Gövde / Kıyafet
	if is_female and not is_scrubs:
		# Ekose bordo etek konisi
		var skirt: PackedVector2Array = PackedVector2Array([
			base + Vector2(-9.0, -24.0),
			base + Vector2(9.0, -24.0),
			base + Vector2(13.0, -11.0),
			base + Vector2(-13.0, -11.0)
		])
		draw_colored_polygon(skirt, Color("#852d30"))
	draw_rect(Rect2(base + Vector2(-10.0, -37.0), Vector2(20.0, 18.0)), top_col)

	# Stetoskop halkası
	draw_arc(base + Vector2(0.0, -34.0), 6.0, 0.2, PI - 0.2, 10, Color("#d8dde2"), 2.0)

	# Kadın uzun saç arka katman
	var head_c: Vector2 = base + Vector2(0.0, -47.0)
	if is_female:
		draw_circle(head_c + Vector2(-6.0 * doc_facing, 6.0), 10.5, Color("#6b3e26"))
		draw_circle(head_c + Vector2(-8.0 * doc_facing, 14.0), 8.5, Color("#6b3e26"))

	# Baş
	draw_circle(head_c, 10.5, Color("#f7d6b5"))
	# Yanak allığı ve gözler
	draw_circle(head_c + Vector2(4.5 * doc_facing, 2.0), 2.2, Color(0.92, 0.55, 0.48, 0.55))
	draw_circle(head_c + Vector2(3.5 * doc_facing, -1.5), 1.5, Color("#2d1d14"))
	draw_circle(head_c + Vector2(-2.5 * doc_facing, -1.5), 1.5, Color("#2d1d14"))

	if is_female:
		# Kahkül + Sarı Gözlük + Bordo Bere
		draw_arc(head_c, 10.5, PI, TAU, 12, Color("#6b3e26"), 4.5)
		draw_circle(head_c + Vector2(3.5 * doc_facing, -1.5), 3.6, Color(0.92, 0.72, 0.24, 0.35))
		draw_arc(head_c + Vector2(3.5 * doc_facing, -1.5), 3.6, 0.0, TAU, 12, Color("#d69e2e"), 1.5)
		draw_arc(head_c + Vector2(-2.8 * doc_facing, -1.5), 3.6, 0.0, TAU, 12, Color("#d69e2e"), 1.5)
		if not is_scrubs:
			draw_circle(head_c + Vector2(-2.0 * doc_facing, -9.5), 8.0, Color("#88292f"))
	else:
		# Kıvırcık Koyu Saç + Küpe
		draw_circle(head_c + Vector2(0.0, -9.0), 6.0, Color("#2e221b"))
		draw_circle(head_c + Vector2(-6.0, -7.0), 5.0, Color("#2e221b"))
		draw_circle(head_c + Vector2(6.0, -7.0), 5.0, Color("#2e221b"))
		draw_arc(head_c + Vector2(-8.5 * doc_facing, 2.5), 2.2, 0.0, TAU, 8, Color("#e2e6ea"), 1.3)

	# İsim Etiketi (Arka planlı zarif krem hap etiketi — suluboya mobilyalarla karışmaz!)
	var font: Font = ThemeDB.fallback_font
	if font:
		draw_rect(Rect2(head_c + Vector2(-28.0, -29.0), Vector2(56.0, 15.0)), Color(0.98, 0.94, 0.85, 0.88))
		draw_rect(Rect2(head_c + Vector2(-28.0, -29.0), Vector2(56.0, 15.0)), Color("#6e492d"), false, 1.2)
		draw_string(font, head_c + Vector2(-26.0, -17.5), GameState.doctor_name, HORIZONTAL_ALIGNMENT_CENTER, 52.0, 11, Color("#3e2616"))

func _draw_cat(feet_pos: Vector2) -> void:
	_draw_ellipse_shadow(feet_pos, 13.0, 5.0)

	var bounce: float = absf(sin(cat_walk_phase)) * 2.5 if cat_is_walking else sin(anim_time * 2.0) * 0.7
	var base: Vector2 = feet_pos - Vector2(0.0, bounce + cat_jump_offset)
	var fur: Color = Color("#c8884c")
	var stripe: Color = Color("#7d4c25")

	# Sallanan Kuyruk
	var tail_wag: float = sin(anim_time * (7.0 if cat_heart_timer > 0.0 else 3.5)) * 5.0
	var tail_start: Vector2 = base + Vector2(-10.0 * cat_facing, -8.0)
	var tail_end: Vector2 = tail_start + Vector2(-9.0 * cat_facing, -10.0 + tail_wag)
	draw_line(tail_start, tail_end, fur, 4.2)

	# Gövde
	draw_circle(base + Vector2(-3.0 * cat_facing, -8.5), 8.5, fur)
	draw_circle(base + Vector2(3.0 * cat_facing, -9.0), 8.0, fur)
	# Tekir Sırt Çizgileri
	draw_line(base + Vector2(-3.0, -16.0), base + Vector2(-3.0, -11.0), stripe, 2.0)
	draw_line(base + Vector2(1.0, -16.0), base + Vector2(1.0, -11.0), stripe, 2.0)

	# Minik Patiler
	if not cat_is_sleeping:
		var paw_step: float = sin(cat_walk_phase) * 3.0 if cat_is_walking else 0.0
		draw_circle(base + Vector2(-6.0 + paw_step, -2.0), 2.8, Color("#f4dfc4"))
		draw_circle(base + Vector2(5.0 - paw_step, -2.0), 2.8, Color("#f4dfc4"))

	# Kedi Başı ve Kulaklar
	var head_c: Vector2 = base + Vector2(8.0 * cat_facing, -16.5 if not cat_is_sleeping else -11.5)
	var ear1: PackedVector2Array = PackedVector2Array([
		head_c + Vector2(-6.0, -4.0),
		head_c + Vector2(-8.0, -13.0),
		head_c + Vector2(-1.0, -7.0)
	])
	var ear2: PackedVector2Array = PackedVector2Array([
		head_c + Vector2(1.0, -7.0),
		head_c + Vector2(7.0, -13.0),
		head_c + Vector2(7.0, -4.0)
	])
	draw_colored_polygon(ear1, fur)
	draw_colored_polygon(ear2, fur)
	draw_circle(head_c, 7.8, fur)

	# Gözler
	if cat_is_sleeping:
		draw_line(head_c + Vector2(1.0 * cat_facing, -1.0), head_c + Vector2(4.5 * cat_facing, -1.0), Color("#362214"), 1.6)
	else:
		draw_circle(head_c + Vector2(3.2 * cat_facing, -1.5), 1.5, Color("#2a1b10"))
		draw_circle(head_c + Vector2(-1.5 * cat_facing, -1.5), 1.5, Color("#2a1b10"))

	# Yeşil Tasma ve Kırmızı Elma Madalyonu!
	var neck: Vector2 = head_c + Vector2(-2.0 * cat_facing, 6.5)
	draw_line(neck + Vector2(-5.0, 0.0), neck + Vector2(5.0, 0.0), Color("#4c6b36"), 2.6)
	draw_circle(neck + Vector2(2.0 * cat_facing, 3.2), 3.2, Color("#b83227"))

	# Üzerine gelince veya sevince efektler (Web/Mobil %100 uyumlu semboller)
	var font: Font = ThemeDB.fallback_font
	if font:
		if cat_heart_timer > 0.0:
			var rise: float = (1.6 - cat_heart_timer) * 18.0
			draw_string(font, head_c + Vector2(-22.0, -16.0 - rise), "Mırrr! +", HORIZONTAL_ALIGNMENT_CENTER, 56.0, 14, Color("#b83227"))
		elif cat_is_sleeping:
			draw_string(font, head_c + Vector2(-14.0, -15.0), "Zzz...", HORIZONTAL_ALIGNMENT_CENTER, 36.0, 12, Color("#5b4636"))
		elif cat_hover:
			draw_string(font, head_c + Vector2(-28.0, -15.0), GameState.cat_name, HORIZONTAL_ALIGNMENT_CENTER, 64.0, 12, Color("#8e2c22"))
