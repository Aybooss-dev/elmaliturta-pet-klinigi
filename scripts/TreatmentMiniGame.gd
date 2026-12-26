extends Control
class_name TreatmentMiniGame

signal progress_updated(percent: float, hint_text: String)
signal minigame_completed

var mode: String = "pisi_pisi" # "pisi_pisi", "bandage", "stethoscope", "microscope"
var completed: bool = false
var anim_t: float = 0.0
var mouse_pos: Vector2 = Vector2(64.0, 48.0)
var mouse_down: bool = false
var last_drag_pos: Vector2 = Vector2.ZERO
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

# 1. Stetoskop değişkenleri
var stetho_targets: Array[Vector2] = []
var stetho_index: int = 0
var stetho_hold: float = 0.0
var heartbeat_timer: float = 0.0

# 2. Pisi Pisi Otu + Sargı & Pansuman değişkenleri
var has_foxtail: bool = false
var foxtail_anchor: Vector2 = Vector2.ZERO
var foxtail_grabbed: bool = false
var foxtail_pull_offset: Vector2 = Vector2.ZERO
var wound_points: Array[Vector2] = []
var wound_dirt: Array[float] = []
var bandage_stage: int = 0 # -1: pisi pisi otu çıkar, 0: yaraları temizle, 1: sargı sar
var wrap_amount: float = 0.0

# 3. Mikroskop / Ultrason Odaklama değişkenleri
var current_focus: float = 0.15
var target_focus: float = 0.72
var focus_locked: bool = false
var focus_hold: float = 0.0
var specimen_points: Array[Vector2] = []
var specimen_clicked: Array[bool] = []

func _ready() -> void:
	rng.randomize()
	clip_contents = true
	custom_minimum_size = Vector2(520.0, 245.0)
	mouse_default_cursor_shape = Control.CURSOR_CROSS

func _get_canvas_center() -> Vector2:
	var w: float = size.x if size.x > 50.0 else 560.0
	var h: float = size.y if size.y > 50.0 else 280.0
	return Vector2(w * 0.5, h * 0.55)

func start_minigame(game_mode: String) -> void:
	mode = game_mode
	completed = false
	mouse_down = false
	foxtail_grabbed = false
	foxtail_pull_offset = Vector2.ZERO
	var center: Vector2 = _get_canvas_center()

	if mode == "stethoscope":
		mouse_pos = Vector2(64.0, 48.0)
		# Göreceli ofset olarak saklanır (_get_canvas_center() + offset)
		stetho_targets = [
			Vector2(rng.randf_range(-40.0, -10.0), rng.randf_range(-14.0, 16.0)),
			Vector2(rng.randf_range(20.0, 56.0), rng.randf_range(-16.0, 16.0))
		]
		stetho_index = 0
		stetho_hold = 0.0
		heartbeat_timer = 0.25
		emit_signal("progress_updated", 0.0, "🩺 Fareyle stetoskopu hayvanın göğsüne götür; kalp atışı hızlandığında sabit tut! (0/2)")
	elif mode == "pisi_pisi" or mode == "bandage":
		mouse_pos = Vector2(68.0, 54.0)
		wrap_amount = 0.0
		has_foxtail = (mode == "pisi_pisi")
		# Patinin tam parmak arasına denk gelen göreceli ofset!
		foxtail_anchor = Vector2(2.0, -48.0)
		if has_foxtail:
			bandage_stage = -1
			wound_points = [
				Vector2(2.0, -44.0),
				Vector2(-26.0, -6.0),
				Vector2(26.0, 2.0)
			]
			wound_dirt = [1.0, 1.0, 1.0]
			emit_signal("progress_updated", 0.0, "🌾 Adım 1: Patinin parmak arasına batan Pisi Pisi Otunu cımbızla tutup yukarı doğru çekip çıkar!")
		else:
			bandage_stage = 0
			wound_points = [
				Vector2(-38.0, -24.0),
				Vector2(36.0, -24.0),
				Vector2(-24.0, 20.0),
				Vector2(30.0, 18.0)
			]
			wound_dirt = [1.0, 1.0, 1.0, 1.0]
			emit_signal("progress_updated", 5.0, "🧼 Sol tuşu basılı tutup pamuğu 4 yaralı noktanın üzerinde gezdirerek temizle!")
	else:
		current_focus = 0.12
		target_focus = rng.randf_range(0.62, 0.84)
		if absf(current_focus - target_focus) < 0.25:
			target_focus = 0.78
		focus_locked = false
		focus_hold = 0.0
		specimen_points = [
			Vector2(-34.0, -22.0),
			Vector2(28.0, -14.0),
			Vector2(-4.0, 32.0)
		]
		specimen_clicked = [false, false, false]
		emit_signal("progress_updated", 10.0, "🔬 Sağdaki Odak Çubuğunu (veya merceği) fareyle sürükleyerek bulanık görüntüyü netleştir!")

	queue_redraw()

func _process(delta: float) -> void:
	anim_t += delta
	if completed:
		queue_redraw()
		return

	if mode == "stethoscope":
		_process_stethoscope(delta)
	elif mode == "microscope":
		_process_microscope(delta)

	queue_redraw()

func _process_stethoscope(delta: float) -> void:
	if stetho_index >= stetho_targets.size():
		return
	var target: Vector2 = _get_canvas_center() + stetho_targets[stetho_index]
	var dist: float = mouse_pos.distance_to(target)

	var closeness: float = clampf(1.0 - (dist / 160.0), 0.0, 1.0)
	if closeness > 0.15:
		heartbeat_timer -= delta
		if heartbeat_timer <= 0.0:
			SoundManager.play_heartbeat(0.90 + closeness * 0.25)
			heartbeat_timer = lerpf(0.85, 0.34, closeness)

	if dist <= 34.0:
		stetho_hold += delta
		var pct: float = (float(stetho_index) * 50.0) + clampf(stetho_hold / 1.25, 0.0, 1.0) * 50.0
		emit_signal("progress_updated", pct, "💓 Harika! Kalp atışı çok net, stetoskopu burada sabit tut... (%d/2)" % [stetho_index + 1])
		if stetho_hold >= 1.25:
			SoundManager.play_heal_tick(1.0 + float(stetho_index) * 0.18)
			stetho_index += 1
			stetho_hold = 0.0
			if stetho_index >= stetho_targets.size():
				GameState.unlock_achievement("heart_whisperer")
				_finish_game("✅ Kalp ve akciğer sesleri dinlendi, teşhis ve tedavi tamamlandı!")
			else:
				emit_signal("progress_updated", 50.0, "🩺 İlk odak tamam! Şimdi ikinci dinleme noktasını bul (1/2).")
	else:
		stetho_hold = maxf(0.0, stetho_hold - delta * 0.5)

func _process_microscope(delta: float) -> void:
	if not focus_locked:
		var err: float = absf(current_focus - target_focus)
		if err <= 0.055:
			focus_hold += delta
			var pct: float = clampf(focus_hold / 0.45, 0.0, 1.0) * 50.0
			emit_signal("progress_updated", pct, "✨ Çok net! Sabitleniyor...")
			if focus_hold >= 0.45:
				focus_locked = true
				SoundManager.play_heal_tick(1.1)
				emit_signal("progress_updated", 50.0, "🎯 Görüntü netleşti! Şimdi mercek içindeki 3 parlak bulguya fareyle tıkla (0/3)!")
		else:
			focus_hold = maxf(0.0, focus_hold - delta)

func _gui_input(event: InputEvent) -> void:
	if completed:
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		mouse_pos = mm.position
		if mouse_down:
			_handle_drag(mm.position)
			last_drag_pos = mm.position
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			mouse_down = mb.pressed
			mouse_pos = mb.position
			last_drag_pos = mb.position
			if mb.pressed:
				_handle_click(mb.position)
			else:
				if foxtail_grabbed:
					foxtail_grabbed = false
					foxtail_pull_offset = Vector2.ZERO
		elif mb.pressed and mode == "microscope" and not focus_locked:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				current_focus = clampf(current_focus + 0.04, 0.0, 1.0)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				current_focus = clampf(current_focus - 0.04, 0.0, 1.0)

func _handle_drag(pos: Vector2) -> void:
	var center: Vector2 = _get_canvas_center()
	if mode == "pisi_pisi" or mode == "bandage":
		var move_len: float = pos.distance_to(last_drag_pos)
		var ft_world: Vector2 = center + foxtail_anchor
		if bandage_stage == -1:
			# Pisi pisi otunu cımbızla çekip çıkarma aşaması!
			if not foxtail_grabbed and pos.distance_to(ft_world + Vector2(10.0, -18.0)) <= 46.0:
				foxtail_grabbed = true
				SoundManager.play_click()
			if foxtail_grabbed:
				foxtail_pull_offset = pos - ft_world
				var pull_len: float = foxtail_pull_offset.length()
				var ratio: float = clampf(pull_len / 62.0, 0.0, 1.0)
				emit_signal("progress_updated", ratio * 35.0, "🌾 Cımbızla tuttun! Dışarı doğru çekmeye devam et... (%%%d)" % int(ratio * 100.0))
				if pull_len >= 62.0:
					foxtail_grabbed = false
					bandage_stage = 0
					SoundManager.play_heal_tick(1.3)
					GameState.unlock_achievement("pisi_pisi_hunter")
					emit_signal("progress_updated", 35.0, "🎉 Pisi Pisi Otu Çıkarıldı! Şimdi pamukla kızarık noktaları silerek temizle!")
		elif bandage_stage == 0:
			var remaining: float = 0.0
			for i: int in range(wound_points.size()):
				var wp_world: Vector2 = center + wound_points[i]
				if wound_dirt[i] > 0.0 and pos.distance_to(wp_world) <= 36.0:
					var before: float = wound_dirt[i]
					wound_dirt[i] = maxf(0.0, wound_dirt[i] - move_len * 0.018)
					if before > 0.0 and wound_dirt[i] <= 0.0:
						SoundManager.play_heal_tick(0.95 + float(i) * 0.08)
				remaining += wound_dirt[i]
			var cleaned_ratio: float = 1.0 - (remaining / float(wound_points.size()))
			var base_p: float = 35.0 if has_foxtail else 0.0
			var span_p: float = 35.0 if has_foxtail else 55.0
			emit_signal("progress_updated", base_p + cleaned_ratio * span_p, "🧼 Antiseptik pamukla temizleniyor... (%%%d)" % int(cleaned_ratio * 100.0))
			if remaining <= 0.01:
				bandage_stage = 1
				SoundManager.play_heal_tick(1.2)
				emit_signal("progress_updated", 70.0 if has_foxtail else 55.0, "🩹 Tertemiz oldu! Şimdi fareyi basılı tutup patinin üzerinde sağa-sola gezdirerek sargı bezini sar!")
		else:
			if pos.distance_to(center) <= 115.0:
				wrap_amount = clampf(wrap_amount + move_len * 0.0048, 0.0, 1.0)
				var start_p: float = 70.0 if has_foxtail else 55.0
				emit_signal("progress_updated", start_p + wrap_amount * (100.0 - start_p), "🩹 Sargı bezi sarılıyor... (%%%d)" % int(wrap_amount * 100.0))
				if wrap_amount >= 1.0:
					_finish_game("✅ Pati tamamen temizlendi ve yumuşak sargı beziyle özenle sarıldı!")
	elif mode == "microscope" and not focus_locked:
		var slider_x: float = size.x * 0.84
		if absf(pos.x - slider_x) <= 48.0:
			var top_y: float = 34.0
			var bot_y: float = size.y - 34.0
			current_focus = clampf(1.0 - ((pos.y - top_y) / maxf(bot_y - top_y, 1.0)), 0.0, 1.0)
		else:
			var dx: float = pos.x - last_drag_pos.x
			current_focus = clampf(current_focus + dx * 0.0035, 0.0, 1.0)

func _handle_click(pos: Vector2) -> void:
	var center: Vector2 = _get_canvas_center()
	if (mode == "pisi_pisi" or mode == "bandage") and bandage_stage == -1:
		var ft_world: Vector2 = center + foxtail_anchor
		if pos.distance_to(ft_world + Vector2(10.0, -18.0)) <= 46.0:
			foxtail_grabbed = true
			SoundManager.play_click()
	elif mode == "microscope":
		if not focus_locked:
			var slider_x: float = size.x * 0.84
			if absf(pos.x - slider_x) <= 44.0:
				var top_y: float = 34.0
				var bot_y: float = size.y - 34.0
				current_focus = clampf(1.0 - ((pos.y - top_y) / maxf(bot_y - top_y, 1.0)), 0.0, 1.0)
		else:
			var lens_c: Vector2 = Vector2(size.x * 0.43, size.y * 0.50)
			var found_count: int = 0
			for i: int in range(specimen_points.size()):
				var sp_world: Vector2 = lens_c + specimen_points[i]
				if not specimen_clicked[i] and pos.distance_to(sp_world) <= 28.0:
					specimen_clicked[i] = true
					SoundManager.play_heal_tick(1.0 + float(i) * 0.12)
				if specimen_clicked[i]:
					found_count += 1
			var pct: float = 50.0 + (float(found_count) / 3.0) * 50.0
			emit_signal("progress_updated", pct, "🔬 Bulgu işaretlendi (%d/3)!" % found_count)
			if found_count >= 3:
				GameState.unlock_achievement("lens_master")
				_finish_game("✅ Tüm bulgular analiz edildi ve doğru tedavi uygulandı!")

func _finish_game(msg: String) -> void:
	completed = true
	SoundManager.play_unlock()
	emit_signal("progress_updated", 100.0, msg)
	emit_signal("minigame_completed")

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f3ead8"))
	draw_rect(Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), Color("#b79772"), false, 2.0)

	if mode == "stethoscope":
		_draw_stethoscope_game()
	elif mode == "pisi_pisi" or mode == "bandage":
		_draw_bandage_game()
	else:
		_draw_microscope_game()

func _draw_stethoscope_game() -> void:
	var c: Vector2 = _get_canvas_center()
	var breath: float = sin(anim_t * 3.0) * 2.5

	draw_rect(Rect2(c - Vector2(175.0, 82.0), Vector2(350.0, 164.0)), Color("#cad9b8"))
	draw_rect(Rect2(c - Vector2(175.0, 82.0), Vector2(350.0, 164.0)), Color("#8fa876"), false, 2.0)

	draw_circle(c + Vector2(-42.0, 48.0), 14.0, Color("#c4874e"))
	draw_circle(c + Vector2(44.0, 48.0), 14.0, Color("#c4874e"))
	draw_circle(c + Vector2(-22.0, 4.0), 50.0 + breath, Color("#d49a62"))
	draw_circle(c + Vector2(36.0, 6.0), 46.0 + breath * 0.8, Color("#d49a62"))
	draw_line(c + Vector2(78.0, 10.0), c + Vector2(122.0, -14.0 + sin(anim_t * 4.0) * 6.0), Color("#b97c45"), 10.0)
	draw_circle(c + Vector2(-95.0, -14.0), 35.0, Color("#d9a16a"))
	var ear_l: PackedVector2Array = PackedVector2Array([c + Vector2(-118.0, -34.0), c + Vector2(-125.0, -64.0), c + Vector2(-98.0, -44.0)])
	var ear_r: PackedVector2Array = PackedVector2Array([c + Vector2(-88.0, -44.0), c + Vector2(-72.0, -64.0), c + Vector2(-70.0, -34.0)])
	draw_colored_polygon(ear_l, Color("#b97c45"))
	draw_colored_polygon(ear_r, Color("#b97c45"))
	draw_circle(c + Vector2(-106.0, -18.0), 3.8, Color("#2f1e13"))
	draw_circle(c + Vector2(-126.0, -8.0), 4.5, Color("#b56565"))

	for i: int in range(stetho_index):
		var done_pt: Vector2 = c + stetho_targets[i]
		draw_circle(done_pt, 14.0, Color(0.28, 0.62, 0.28, 0.85))

	if stetho_index < stetho_targets.size():
		var target: Vector2 = c + stetho_targets[stetho_index]
		var dist: float = mouse_pos.distance_to(target)
		var closeness: float = clampf(1.0 - dist / 150.0, 0.0, 1.0)
		var pulse: float = 14.0 + sin(anim_t * (4.0 + closeness * 10.0)) * 5.0
		var sig_col: Color = Color("#d97c2b").lerp(Color("#2f8f38"), closeness)
		sig_col.a = 0.25 + closeness * 0.55
		draw_arc(mouse_pos, pulse + 10.0, 0.0, TAU, 24, sig_col, 3.5)
		if stetho_hold > 0.0:
			var hold_ratio: float = clampf(stetho_hold / 1.25, 0.0, 1.0)
			draw_arc(mouse_pos, 24.0, -PI * 0.5, -PI * 0.5 + TAU * hold_ratio, 24, Color("#2f8f38"), 5.0)

	var anchor_bottom: Vector2 = Vector2(size.x * 0.5, size.y + 10.0)
	var mid_pt: Vector2 = (anchor_bottom + mouse_pos) * 0.5 + Vector2(28.0, 20.0)
	draw_line(anchor_bottom, mid_pt, Color("#7a2822"), 6.0)
	draw_line(mid_pt, mouse_pos, Color("#7a2822"), 6.0)
	draw_circle(mouse_pos, 17.0, Color("#aeb6bf"))
	draw_circle(mouse_pos, 12.0, Color("#e8edf2"))
	draw_arc(mouse_pos, 17.0, 0.0, TAU, 24, Color("#4e565e"), 2.5)

func _draw_bandage_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Büyük sevimli hayvan patisi çizimi
	draw_circle(c + Vector2(0.0, 12.0), 66.0, Color("#dfb07c"))
	draw_circle(c + Vector2(-52.0, -46.0), 22.0, Color("#dfb07c"))
	draw_circle(c + Vector2(-18.0, -64.0), 23.0, Color("#dfb07c"))
	draw_circle(c + Vector2(20.0, -64.0), 23.0, Color("#dfb07c"))
	draw_circle(c + Vector2(54.0, -46.0), 22.0, Color("#dfb07c"))
	draw_circle(c + Vector2(0.0, 16.0), 34.0, Color("#e5989b"))

	# Yaralar / Kızarık noktalar
	for i: int in range(wound_points.size()):
		var wp: Vector2 = c + wound_points[i]
		var dirt: float = wound_dirt[i]
		if dirt > 0.0:
			draw_circle(wp, 14.0 * dirt + 4.0, Color(0.76, 0.24, 0.20, 0.78))
			if bandage_stage == 0:
				draw_arc(wp, 18.0, 0.0, TAU, 16, Color(0.95, 0.85, 0.50, 0.75), 2.0)
		else:
			draw_circle(wp, 8.5, Color(0.35, 0.72, 0.38, 0.75))

	# PİSİ PİSİ OTU (Başakçık) Çizimi — Tam parmakların arasında!
	if bandage_stage == -1:
		var base_pt: Vector2 = c + foxtail_anchor + (foxtail_pull_offset * 0.65 if foxtail_grabbed else Vector2.ZERO)
		var tip_pt: Vector2 = base_pt + Vector2(22.0, -36.0)
		# Parlayan hedef halkası
		var pulse_r: float = 24.0 + sin(anim_t * 6.0) * 3.5
		draw_arc(base_pt + Vector2(10.0, -18.0), pulse_r, 0.0, TAU, 20, Color("#d68910"), 2.5)
		# Ana sap
		draw_line(base_pt, tip_pt, Color("#9c7a24"), 3.5)
		# Başak kılçıkları (V şeklinde altın-sarı pisi pisi otu başakları!)
		for k: int in range(5):
			var t_ratio: float = 0.22 + float(k) * 0.16
			var sp: Vector2 = base_pt.lerp(tip_pt, t_ratio)
			draw_line(sp, sp + Vector2(-9.0, -14.0), Color("#d4ac2b"), 2.5)
			draw_line(sp, sp + Vector2(14.0, -8.0), Color("#d4ac2b"), 2.5)

	# Sargı katmanları
	if bandage_stage == 1 or completed:
		var strips: int = int(ceil(wrap_amount * 4.0))
		for s: int in range(strips):
			var y_off: float = -24.0 + float(s) * 16.0
			var rect_band: Rect2 = Rect2(c + Vector2(-68.0, y_off), Vector2(136.0, 18.0))
			draw_rect(rect_band, Color("#fffaf0"))
			draw_rect(rect_band, Color("#d4c5aa"), false, 2.0)
		if wrap_amount >= 1.0:
			draw_circle(c + Vector2(0.0, 4.0), 13.0, Color("#c0392b"))

	# Faredeki araç: Cımbız (-1), Pamuk (0) veya Sargı Rulosu (1)
	if not completed:
		if bandage_stage == -1:
			# Gümüş veteriner cımbızı çizimi
			var handle_top: Vector2 = mouse_pos + Vector2(26.0, -28.0)
			var gap: float = 2.0 if foxtail_grabbed else 7.0
			draw_line(handle_top, mouse_pos + Vector2(-gap, -2.0), Color("#7f8c8d"), 3.5)
			draw_line(handle_top, mouse_pos + Vector2(gap, 3.0), Color("#95a5a6"), 3.5)
			draw_circle(handle_top, 4.0, Color("#5d6d7e"))
		elif bandage_stage == 0:
			draw_circle(mouse_pos, 18.0, Color("#ffffff"))
			draw_arc(mouse_pos, 18.0, 0.0, TAU, 18, Color("#88b7c5"), 2.5)
		else:
			draw_rect(Rect2(mouse_pos - Vector2(20.0, 12.0), Vector2(40.0, 24.0)), Color("#fffdf7"))
			draw_rect(Rect2(mouse_pos - Vector2(20.0, 12.0), Vector2(40.0, 24.0)), Color("#b29e82"), false, 2.0)

func _draw_microscope_game() -> void:
	var lens_c: Vector2 = Vector2(size.x * 0.43, size.y * 0.50)
	var lens_r: float = 96.0

	draw_circle(lens_c, lens_r + 8.0, Color("#3a322c"))
	draw_circle(lens_c, lens_r, Color("#1f332c"))

	var err: float = 0.0 if focus_locked else absf(current_focus - target_focus)
	var spread: float = err * 48.0

	draw_line(lens_c - Vector2(lens_r, 0.0), lens_c + Vector2(lens_r, 0.0), Color(0.4, 0.7, 0.6, 0.22), 1.0)
	draw_line(lens_c - Vector2(0.0, lens_r), lens_c + Vector2(0.0, lens_r), Color(0.4, 0.7, 0.6, 0.22), 1.0)

	for i: int in range(specimen_points.size()):
		var pt: Vector2 = lens_c + specimen_points[i]
		var is_done: bool = specimen_clicked[i]
		if err > 0.03 and not focus_locked:
			draw_circle(pt + Vector2(spread, -spread * 0.6), 14.0 + spread * 0.4, Color(0.45, 0.88, 0.72, 0.22))
			draw_circle(pt - Vector2(spread * 0.8, spread * 0.5), 14.0 + spread * 0.4, Color(0.45, 0.88, 0.72, 0.22))
			draw_circle(pt, 12.0 + spread * 0.3, Color(0.55, 0.92, 0.76, 0.30))
		else:
			var col: Color = Color("#52d681") if is_done else Color("#ffcf56")
			draw_circle(pt, 13.0, col)
			draw_arc(pt, 18.0 + sin(anim_t * 6.0) * 2.5, 0.0, TAU, 18, col, 2.2)

	var sx: float = size.x * 0.84
	var top_y: float = 34.0
	var bot_y: float = size.y - 34.0
	draw_rect(Rect2(Vector2(sx - 8.0, top_y), Vector2(16.0, bot_y - top_y)), Color("#6e5742"))
	var knob_y: float = lerpf(bot_y, top_y, current_focus)
	var knob_col: Color = Color("#3b8c47") if (focus_locked or err <= 0.055) else Color("#b84335")
	draw_circle(Vector2(sx, knob_y), 15.0, knob_col)
	draw_arc(Vector2(sx, knob_y), 15.0, 0.0, TAU, 18, Color("#fff8eb"), 2.5)
