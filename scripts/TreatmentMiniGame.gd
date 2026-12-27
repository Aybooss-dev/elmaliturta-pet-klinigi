extends Control
class_name TreatmentMiniGame

signal progress_updated(percent: float, hint_text: String)
signal minigame_completed

# Desteklenen oyun modları:
# "pisi_pisi", "bandage", "stethoscope", "microscope",
# "dental", "vaccine", "thermometer_fever", "flea_bath", "xray_bone", "ultrasound_scan"
var mode: String = "pisi_pisi"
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

# 3. Mikroskop Odaklama değişkenleri
var current_focus: float = 0.15
var target_focus: float = 0.72
var focus_locked: bool = false
var focus_hold: float = 0.0
var specimen_points: Array[Vector2] = []
var specimen_clicked: Array[bool] = []

# 4. Diş Temizliği (Dental) değişkenleri
var dental_stage: int = 0 # 0: plak fırçala, 1: florür parlatma tıkla
var plaque_points: Array[Vector2] = []
var plaque_dirt: Array[float] = []
var sparkle_points: Array[Vector2] = []
var sparkle_clicked: Array[bool] = []

# 5. Aşı & Hassas Doz (Vaccine) değişkenleri
var vaccine_stage: int = 0 # 0: yeşil sakinleşme barında tıkla (2 kez), 1: omuz noktasında basılı tut
var vaccine_cursor: float = 0.0
var vaccine_dir: float = 1.0
var vaccine_zone_center: float = 0.5
var vaccine_locks: int = 0
var vaccine_inject_pos: Vector2 = Vector2(18.0, -8.0)
var vaccine_inject_hold: float = 0.0

# 6. Ateş Ölçümü & Buz Kompresi (Thermometer & Fever) değişkenleri
var fever_stage: int = 0 # 0: termometre tut, 1: buz torbası gezdir
var thermo_hold: float = 0.0
var body_temp: float = 39.9 # Hedef: 38.2
var cool_sparkles: float = 0.0

# 7. Pire Damlası & Köpük Banyosu (Flea Bath) değişkenleri
var flea_stage: int = 0 # 0: 5 pireye damla tıkla, 1: süngerle köpürt
var flea_bases: Array[Vector2] = []
var flea_cleared: Array[bool] = []
var foam_points: Array[Vector2] = []
var foam_amount: Array[float] = []

# 8. Röntgen & Kırık Kemik Ateli (X-Ray & Splint) değişkenleri
var xray_stage: int = 0 # 0: röntgen penceresiyle kırığı bul, 1: 3 sabitleme pimine tıkla
var xray_scan_progress: float = 0.0
var fracture_offset: Vector2 = Vector2(12.0, -4.0)
var pin_points: Array[Vector2] = []
var pin_locked: Array[bool] = []

# 9. Canlı Ultrason & Yavru Tarama (Ultrasound Scan) değişkenleri
var us_targets: Array[Vector2] = []
var us_found: Array[bool] = []
var us_hold_idx: int = -1
var us_hold_time: float = 0.0

func _ready() -> void:
	rng.randomize()
	clip_contents = true
	custom_minimum_size = Vector2(520.0, 245.0)
	mouse_default_cursor_shape = Control.CURSOR_CROSS

func _get_canvas_center() -> Vector2:
	var w: float = size.x if size.x > 50.0 else 560.0
	var h: float = size.y if size.y > 50.0 else 280.0
	return Vector2(w * 0.5, h * 0.54)

func start_minigame(game_mode: String) -> void:
	mode = game_mode
	completed = false
	mouse_down = false
	foxtail_grabbed = false
	foxtail_pull_offset = Vector2.ZERO
	mouse_pos = Vector2(72.0, 56.0)

	if mode == "stethoscope":
		stetho_targets = [
			Vector2(rng.randf_range(-40.0, -10.0), rng.randf_range(-14.0, 16.0)),
			Vector2(rng.randf_range(20.0, 56.0), rng.randf_range(-16.0, 16.0))
		]
		stetho_index = 0
		stetho_hold = 0.0
		heartbeat_timer = 0.25
		emit_signal("progress_updated", 0.0, "» Stetoskopu hayvanın göğsüne götür; kalp atışı hızlandığında sabit tut! (0/2)")
	elif mode == "pisi_pisi" or mode == "bandage":
		wrap_amount = 0.0
		has_foxtail = (mode == "pisi_pisi")
		foxtail_anchor = Vector2(2.0, -48.0)
		if has_foxtail:
			bandage_stage = -1
			wound_points = [Vector2(2.0, -44.0), Vector2(-26.0, -6.0), Vector2(26.0, 2.0)]
			wound_dirt = [1.0, 1.0, 1.0]
			emit_signal("progress_updated", 0.0, "» Adım 1: Parmak arasına batan Pisi Pisi Otunu cımbızla tutup yukarı doğru çek!")
		else:
			bandage_stage = 0
			wound_points = [Vector2(-38.0, -24.0), Vector2(36.0, -24.0), Vector2(-24.0, 20.0), Vector2(30.0, 18.0)]
			wound_dirt = [1.0, 1.0, 1.0, 1.0]
			emit_signal("progress_updated", 5.0, "» Basılı tutup pamuğu 4 yaralı noktanın üzerinde gezdirerek temizle!")
	elif mode == "dental":
		dental_stage = 0
		plaque_points = [
			Vector2(-78.0, -28.0),
			Vector2(-26.0, -32.0),
			Vector2(28.0, -32.0),
			Vector2(78.0, -26.0),
			Vector2(-46.0, 28.0),
			Vector2(46.0, 28.0)
		]
		plaque_dirt = [1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
		sparkle_points = [Vector2(-52.0, -30.0), Vector2(0.0, -32.0), Vector2(52.0, 26.0)]
		sparkle_clicked = [false, false, false]
		emit_signal("progress_updated", 0.0, "» Adım 1: Basılı tutup diş fırçasını sarı diş taşlarının üzerinde gezdirerek fırçala!")
	elif mode == "vaccine":
		vaccine_stage = 0
		vaccine_cursor = 0.15
		vaccine_dir = 1.0
		vaccine_zone_center = rng.randf_range(0.35, 0.68)
		vaccine_locks = 0
		vaccine_inject_pos = Vector2(rng.randf_range(6.0, 34.0), rng.randf_range(-20.0, 6.0))
		vaccine_inject_hold = 0.0
		emit_signal("progress_updated", 0.0, "» Adım 1: İbre üstteki YEŞİL bölgeye geldiğinde ekrana TIKLA ve dozu hazırla! (0/2)")
	elif mode == "thermometer_fever":
		fever_stage = 0
		thermo_hold = 0.0
		body_temp = 39.9
		cool_sparkles = 0.0
		emit_signal("progress_updated", 0.0, "» Adım 1: Dijital termometreyi alnındaki hedef halkasının üzerine götürüp 1 sn tut!")
	elif mode == "flea_bath":
		flea_stage = 0
		flea_bases = [
			Vector2(-68.0, -24.0),
			Vector2(-18.0, -38.0),
			Vector2(42.0, -22.0),
			Vector2(-36.0, 22.0),
			Vector2(34.0, 26.0)
		]
		flea_cleared = [false, false, false, false, false]
		foam_points = [
			Vector2(-60.0, -14.0),
			Vector2(-18.0, -20.0),
			Vector2(26.0, -16.0),
			Vector2(62.0, -8.0),
			Vector2(-38.0, 20.0),
			Vector2(18.0, 22.0)
		]
		foam_amount = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
		emit_signal("progress_updated", 0.0, "» Adım 1: Zıplayan 5 pirenin üzerine tıklayarak bitkisel damla uygula! (0/5)")
	elif mode == "xray_bone":
		xray_stage = 0
		xray_scan_progress = 0.0
		fracture_offset = Vector2(rng.randf_range(-28.0, 28.0), rng.randf_range(-12.0, 12.0))
		pin_points = [
			fracture_offset + Vector2(-42.0, -6.0),
			fracture_offset + Vector2(0.0, 2.0),
			fracture_offset + Vector2(42.0, 6.0)
		]
		pin_locked = [false, false, false]
		emit_signal("progress_updated", 0.0, "» Adım 1: Basılı tutup Röntgen Merceğini kemiğin üzerinde gezdirerek kırık hattını tara!")
	elif mode == "ultrasound_scan":
		us_targets = [
			Vector2(-48.0, -10.0),
			Vector2(6.0, 18.0),
			Vector2(54.0, -12.0)
		]
		us_found = [false, false, false]
		us_hold_idx = -1
		us_hold_time = 0.0
		heartbeat_timer = 0.2
		emit_signal("progress_updated", 0.0, "» Ultrason probunu jel sürülmüş karın üzerinde gezdirip 3 yavru/organ yankısını odakla! (0/3)")
	else:
		current_focus = 0.12
		target_focus = rng.randf_range(0.62, 0.84)
		if absf(current_focus - target_focus) < 0.25:
			target_focus = 0.78
		focus_locked = false
		focus_hold = 0.0
		specimen_points = [Vector2(-34.0, -22.0), Vector2(28.0, -14.0), Vector2(-4.0, 32.0)]
		specimen_clicked = [false, false, false]
		emit_signal("progress_updated", 10.0, "» Sağdaki Odak Çubuğunu sürükleyerek bulanık mikroskop görüntüsünü netleştir!")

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
	elif mode == "vaccine":
		_process_vaccine(delta)
	elif mode == "thermometer_fever":
		_process_thermometer_fever(delta)
	elif mode == "ultrasound_scan":
		_process_ultrasound_scan(delta)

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
		emit_signal("progress_updated", pct, "Harika! Kalp atışı çok net, stetoskopu sabit tut... (%d/2)" % [stetho_index + 1])
		if stetho_hold >= 1.25:
			SoundManager.play_heal_tick(1.0 + float(stetho_index) * 0.18)
			stetho_index += 1
			stetho_hold = 0.0
			if stetho_index >= stetho_targets.size():
				GameState.unlock_achievement("heart_whisperer")
				_finish_game("Kalp ve akciğer sesleri dinlendi, teşhis ve tedavi tamamlandı!")
			else:
				emit_signal("progress_updated", 50.0, "» İlk odak tamam! Şimdi ikinci dinleme noktasını bul (1/2).")
	else:
		stetho_hold = maxf(0.0, stetho_hold - delta * 0.5)

func _process_microscope(delta: float) -> void:
	if not focus_locked:
		var err: float = absf(current_focus - target_focus)
		if err <= 0.055:
			focus_hold += delta
			var pct: float = clampf(focus_hold / 0.45, 0.0, 1.0) * 50.0
			emit_signal("progress_updated", pct, "Çok net! Sabitleniyor...")
			if focus_hold >= 0.45:
				focus_locked = true
				SoundManager.play_heal_tick(1.1)
				emit_signal("progress_updated", 50.0, "Görüntü netleşti! Şimdi mercek içindeki 3 parlak bulguya tıkla (0/3)!")
		else:
			focus_hold = maxf(0.0, focus_hold - delta)

func _process_vaccine(delta: float) -> void:
	if vaccine_stage == 0:
		var speed: float = 0.85 + float(vaccine_locks) * 0.30
		vaccine_cursor += vaccine_dir * speed * delta
		if vaccine_cursor >= 1.0:
			vaccine_cursor = 1.0
			vaccine_dir = -1.0
		elif vaccine_cursor <= 0.0:
			vaccine_cursor = 0.0
			vaccine_dir = 1.0
	elif vaccine_stage == 1:
		var target_pt: Vector2 = _get_canvas_center() + vaccine_inject_pos
		if mouse_down and mouse_pos.distance_to(target_pt) <= 44.0:
			vaccine_inject_hold += delta
			var ratio: float = clampf(vaccine_inject_hold / 1.15, 0.0, 1.0)
			emit_signal("progress_updated", 50.0 + ratio * 50.0, "» Şırınga pistonu yavaşça itiliyor, sabit tut... (%%%d)" % int(ratio * 100.0))
			if vaccine_inject_hold >= 1.15:
				SoundManager.play_purr()
				_finish_game("Aşı ve koruyucu vitamin dozu hiç acıtmadan başarıyla uygulandı!")
		else:
			vaccine_inject_hold = maxf(0.0, vaccine_inject_hold - delta * 0.4)

func _process_thermometer_fever(delta: float) -> void:
	if fever_stage == 0:
		var forehead_pt: Vector2 = _get_canvas_center() + Vector2(-18.0, -34.0)
		if mouse_pos.distance_to(forehead_pt) <= 42.0:
			thermo_hold += delta
			var ratio: float = clampf(thermo_hold / 0.95, 0.0, 1.0)
			emit_signal("progress_updated", ratio * 35.0, "» Ateş ölçülüyor... Sabit tut (%%%d)" % int(ratio * 100.0))
			if thermo_hold >= 0.95:
				fever_stage = 1
				SoundManager.play_heal_tick(0.95)
				emit_signal("progress_updated", 35.0, "Ateş 39.9°C! Şimdi basılı tutup BUZ TORBASINI alnında gezdirerek ateşi 38.2°C'ye düşür!")
		else:
			thermo_hold = maxf(0.0, thermo_hold - delta * 0.5)

func _process_ultrasound_scan(delta: float) -> void:
	var c: Vector2 = _get_canvas_center()
	var active_i: int = -1
	for i: int in range(us_targets.size()):
		if not us_found[i] and mouse_pos.distance_to(c + us_targets[i]) <= 36.0:
			active_i = i
			break

	if active_i != -1:
		heartbeat_timer -= delta
		if heartbeat_timer <= 0.0:
			SoundManager.play_heartbeat(1.15)
			heartbeat_timer = 0.36
		if us_hold_idx != active_i:
			us_hold_idx = active_i
			us_hold_time = 0.0
		us_hold_time += delta
		var done_cnt: int = _count_true(us_found)
		var base_pct: float = (float(done_cnt) / 3.0) * 100.0
		var sub_pct: float = clampf(us_hold_time / 0.85, 0.0, 1.0) * (100.0 / 3.0)
		emit_signal("progress_updated", base_pct + sub_pct, "» Eko sinyali yakalandı! Probu burada sabit tut... (%d/3)" % [done_cnt + 1])
		if us_hold_time >= 0.85:
			us_found[active_i] = true
			us_hold_idx = -1
			us_hold_time = 0.0
			SoundManager.play_heal_tick(1.05 + float(done_cnt) * 0.12)
			var after_cnt: int = _count_true(us_found)
			if after_cnt >= 3:
				GameState.unlock_achievement("lens_master")
				_finish_game("Ultrason taraması tamamlandı; tüm iç bulgular ve kalp atışları sağlıklı!")
			else:
				emit_signal("progress_updated", (float(after_cnt) / 3.0) * 100.0, "» %d/3 bölge görüntülendi! Probu gezdirerek sıradaki ekoyu bul." % after_cnt)
	else:
		us_hold_time = maxf(0.0, us_hold_time - delta * 0.6)

func _count_true(arr: Array[bool]) -> int:
	var n: int = 0
	for v: bool in arr:
		if v:
			n += 1
	return n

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
	var move_len: float = pos.distance_to(last_drag_pos)

	if mode == "pisi_pisi" or mode == "bandage":
		var ft_world: Vector2 = center + foxtail_anchor
		if bandage_stage == -1:
			if not foxtail_grabbed and pos.distance_to(ft_world + Vector2(10.0, -18.0)) <= 46.0:
				foxtail_grabbed = true
				SoundManager.play_click()
			if foxtail_grabbed:
				foxtail_pull_offset = pos - ft_world
				var pull_len: float = foxtail_pull_offset.length()
				var ratio: float = clampf(pull_len / 62.0, 0.0, 1.0)
				emit_signal("progress_updated", ratio * 35.0, "» Cımbızla tuttun! Dışarı doğru çekmeye devam et... (%%%d)" % int(ratio * 100.0))
				if pull_len >= 62.0:
					foxtail_grabbed = false
					bandage_stage = 0
					SoundManager.play_heal_tick(1.3)
					GameState.unlock_achievement("pisi_pisi_hunter")
					emit_signal("progress_updated", 35.0, "Pisi Pisi Otu Çıkarıldı! Şimdi pamukla kızarık noktaları silerek temizle!")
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
			emit_signal("progress_updated", base_p + cleaned_ratio * span_p, "» Antiseptik pamukla temizleniyor... (%%%d)" % int(cleaned_ratio * 100.0))
			if remaining <= 0.01:
				bandage_stage = 1
				SoundManager.play_heal_tick(1.2)
				emit_signal("progress_updated", 70.0 if has_foxtail else 55.0, "» Tertemiz oldu! Şimdi basılı tutup patinin üzerinde sağa-sola gezdirerek sargı bezini sar!")
		else:
			if pos.distance_to(center) <= 115.0:
				wrap_amount = clampf(wrap_amount + move_len * 0.0048, 0.0, 1.0)
				var start_p: float = 70.0 if has_foxtail else 55.0
				emit_signal("progress_updated", start_p + wrap_amount * (100.0 - start_p), "» Sargı bezi sarılıyor... (%%%d)" % int(wrap_amount * 100.0))
				if wrap_amount >= 1.0:
					_finish_game("Pati tamamen temizlendi ve yumuşak sargı beziyle özenle sarıldı!")

	elif mode == "dental" and dental_stage == 0:
		var rem: float = 0.0
		for i: int in range(plaque_points.size()):
			var pp: Vector2 = center + plaque_points[i]
			if plaque_dirt[i] > 0.0 and pos.distance_to(pp) <= 34.0:
				var prev: float = plaque_dirt[i]
				plaque_dirt[i] = maxf(0.0, plaque_dirt[i] - move_len * 0.022)
				if prev > 0.0 and plaque_dirt[i] <= 0.0:
					SoundManager.play_heal_tick(1.0 + float(i) * 0.06)
			rem += plaque_dirt[i]
		var clean_r: float = 1.0 - (rem / float(plaque_points.size()))
		emit_signal("progress_updated", clean_r * 65.0, "» Naneli diş fırçasıyla plaklar temizleniyor... (%%%d)" % int(clean_r * 100.0))
		if rem <= 0.01:
			dental_stage = 1
			SoundManager.play_sweep()
			emit_signal("progress_updated", 65.0, "» Diş taşları temizlendi! Şimdi 3 mavi florür yıldızına tıklayarak dişleri parlat (0/3)!")

	elif mode == "thermometer_fever" and fever_stage == 1:
		var head_c: Vector2 = center + Vector2(-14.0, -10.0)
		if pos.distance_to(head_c) <= 85.0:
			body_temp = maxf(38.2, body_temp - move_len * 0.0042)
			cool_sparkles += move_len * 0.05
			var cool_ratio: float = clampf((39.9 - body_temp) / (39.9 - 38.2), 0.0, 1.0)
			emit_signal("progress_updated", 35.0 + cool_ratio * 65.0, "» Serin kompres uygulanıyor... Güncel Ateş: %.1f°C" % body_temp)
			if body_temp <= 38.21:
				GameState.unlock_achievement("cool_healer")
				_finish_game("Ateş 38.2°C'ye düştü! Minik dostumuz rahatladı ve mırlamaya başladı.")

	elif mode == "flea_bath" and flea_stage == 1:
		var total_foam: float = 0.0
		for i: int in range(foam_points.size()):
			var fp: Vector2 = center + foam_points[i]
			if foam_amount[i] < 1.0 and pos.distance_to(fp) <= 44.0:
				var before_f: float = foam_amount[i]
				foam_amount[i] = minf(1.0, foam_amount[i] + move_len * 0.020)
				if before_f < 1.0 and foam_amount[i] >= 1.0:
					SoundManager.play_heal_tick(0.95 + float(i) * 0.06)
			total_foam += foam_amount[i]
		var foam_r: float = total_foam / float(foam_points.size())
		emit_signal("progress_updated", 50.0 + foam_r * 50.0, "» Lavantalı şampuanla tüyler köpürtülüyor... (%%%d)" % int(foam_r * 100.0))
		if foam_r >= 0.99:
			SoundManager.play_sweep()
			GameState.unlock_achievement("bubble_rescuer")
			_finish_game("Tüm parazitler temizlendi ve mis kokulu köpük banyosu tamamlandı!")

	elif mode == "xray_bone" and xray_stage == 0:
		var frac_world: Vector2 = center + fracture_offset
		if pos.distance_to(frac_world) <= 68.0:
			xray_scan_progress = minf(1.0, xray_scan_progress + move_len * 0.0085)
			emit_signal("progress_updated", xray_scan_progress * 45.0, "» Röntgen ışını kırık hattını tarıyor... (%%%d)" % int(xray_scan_progress * 100.0))
			if xray_scan_progress >= 1.0:
				xray_stage = 1
				SoundManager.play_heal_tick(1.2)
				emit_signal("progress_updated", 45.0, "» Kırık hattı görüntülendi! Şimdi kemik üzerindeki 3 turuncu atel pimine tıklayarak sabitle (0/3)!")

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

	elif mode == "dental" and dental_stage == 1:
		var done_sp: int = 0
		for i: int in range(sparkle_points.size()):
			var sp: Vector2 = center + sparkle_points[i]
			if not sparkle_clicked[i] and pos.distance_to(sp) <= 30.0:
				sparkle_clicked[i] = true
				SoundManager.play_heal_tick(1.1 + float(i) * 0.14)
			if sparkle_clicked[i]:
				done_sp += 1
		emit_signal("progress_updated", 65.0 + (float(done_sp) / 3.0) * 35.0, "» Florür cilası uygulandı (%d/3)!" % done_sp)
		if done_sp >= 3:
			GameState.unlock_achievement("tooth_fairy")
			_finish_game("Diş taşları temizlendi ve koruyucu florür bakımıyla dişler ışıl ışıl oldu!")

	elif mode == "vaccine" and vaccine_stage == 0:
		if absf(vaccine_cursor - vaccine_zone_center) <= 0.16:
			vaccine_locks += 1
			SoundManager.play_heal_tick(1.0 + float(vaccine_locks) * 0.2)
			if vaccine_locks >= 2:
				vaccine_stage = 1
				emit_signal("progress_updated", 50.0, "» Doz hazır! Şimdi şırıngayı hayvanın omzundaki yeşil hedefe götürüp BASILI TUT!")
			else:
				vaccine_zone_center = rng.randf_range(0.25, 0.75)
				emit_signal("progress_updated", 25.0, "» Harika (1/2)! İkinci doz kilidi için ibre tekrar yeşil bölgeye gelince TIKLA!")
		else:
			SoundManager.play_click()
			emit_signal("progress_updated", float(vaccine_locks) * 25.0, "» Az farkla kaçtı! İbre tam yeşil şeridin içindeyken tıkla.")

	elif mode == "flea_bath" and flea_stage == 0:
		var cleared_cnt: int = 0
		for i: int in range(flea_bases.size()):
			var wobble: Vector2 = Vector2(cos(anim_t * 3.2 + float(i) * 1.4) * 9.0, sin(anim_t * 4.0 + float(i) * 1.9) * 7.0)
			var fp: Vector2 = center + flea_bases[i] + wobble
			if not flea_cleared[i] and pos.distance_to(fp) <= 28.0:
				flea_cleared[i] = true
				SoundManager.play_heal_tick(0.95 + float(i) * 0.08)
			if flea_cleared[i]:
				cleared_cnt += 1
		emit_signal("progress_updated", (float(cleared_cnt) / 5.0) * 50.0, "» Bitkisel anti-parazit damla uygulandı (%d/5)!" % cleared_cnt)
		if cleared_cnt >= 5:
			flea_stage = 1
			emit_signal("progress_updated", 50.0, "» Pireler etkisiz hale getirildi! Şimdi basılı tutup süngerle tüm tüyleri köpürt!")

	elif mode == "xray_bone" and xray_stage == 1:
		var locked_cnt: int = 0
		for i: int in range(pin_points.size()):
			var pp: Vector2 = center + pin_points[i]
			if not pin_locked[i] and pos.distance_to(pp) <= 28.0:
				pin_locked[i] = true
				SoundManager.play_heal_tick(1.0 + float(i) * 0.15)
			if pin_locked[i]:
				locked_cnt += 1
		emit_signal("progress_updated", 45.0 + (float(locked_cnt) / 3.0) * 55.0, "» Ortopedik atel klipsi sabitlendi (%d/3)!" % locked_cnt)
		if locked_cnt >= 3:
			GameState.unlock_achievement("xray_master")
			_finish_game("Kırık kemik kusursuz hizalandı ve yumuşak ortopedik atelle güvenle sarıldı!")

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
			emit_signal("progress_updated", pct, "Bulgu işaretlendi (%d/3)!" % found_count)
			if found_count >= 3:
				GameState.unlock_achievement("lens_master")
				_finish_game("Tüm bulgular analiz edildi ve doğru tedavi uygulandı!")

func _finish_game(msg: String) -> void:
	completed = true
	SoundManager.play_unlock()
	emit_signal("progress_updated", 100.0, msg)
	emit_signal("minigame_completed")

func _draw() -> void:
	# Her mini oyunun kendine özgü sahne atmosferi ve renk formu!
	var bg_col: Color = Color("#f3ead8")
	var border_col: Color = Color("#b79772")
	if mode == "dental":
		bg_col = Color("#e3f6f5")
		border_col = Color("#3caea3")
	elif mode == "vaccine":
		bg_col = Color("#e8f2fc")
		border_col = Color("#4a89dc")
	elif mode == "thermometer_fever":
		bg_col = Color("#fdf0e6")
		border_col = Color("#e06d53")
	elif mode == "flea_bath":
		bg_col = Color("#efeafc")
		border_col = Color("#8e6cef")
	elif mode == "xray_bone":
		bg_col = Color("#101b2b")
		border_col = Color("#3aa6b9")
	elif mode == "ultrasound_scan":
		bg_col = Color("#142229")
		border_col = Color("#4cc9f0")
	elif mode == "microscope":
		bg_col = Color("#e7f2e8")
		border_col = Color("#4d8b55")

	draw_rect(Rect2(Vector2.ZERO, size), bg_col)
	draw_rect(Rect2(Vector2(3.0, 3.0), size - Vector2(6.0, 6.0)), border_col, false, 2.5)

	if mode == "stethoscope":
		_draw_stethoscope_game()
	elif mode == "pisi_pisi" or mode == "bandage":
		_draw_bandage_game()
	elif mode == "dental":
		_draw_dental_game()
	elif mode == "vaccine":
		_draw_vaccine_game()
	elif mode == "thermometer_fever":
		_draw_thermometer_game()
	elif mode == "flea_bath":
		_draw_flea_bath_game()
	elif mode == "xray_bone":
		_draw_xray_game()
	elif mode == "ultrasound_scan":
		_draw_ultrasound_game()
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

	draw_circle(c + Vector2(0.0, 12.0), 66.0, Color("#dfb07c"))
	draw_circle(c + Vector2(-52.0, -46.0), 22.0, Color("#dfb07c"))
	draw_circle(c + Vector2(-18.0, -64.0), 23.0, Color("#dfb07c"))
	draw_circle(c + Vector2(20.0, -64.0), 23.0, Color("#dfb07c"))
	draw_circle(c + Vector2(54.0, -46.0), 22.0, Color("#dfb07c"))
	draw_circle(c + Vector2(0.0, 16.0), 34.0, Color("#e5989b"))

	for i: int in range(wound_points.size()):
		var wp: Vector2 = c + wound_points[i]
		var dirt: float = wound_dirt[i]
		if dirt > 0.0:
			draw_circle(wp, 14.0 * dirt + 4.0, Color(0.76, 0.24, 0.20, 0.78))
			if bandage_stage == 0:
				draw_arc(wp, 18.0, 0.0, TAU, 16, Color(0.95, 0.85, 0.50, 0.75), 2.0)
		else:
			draw_circle(wp, 8.5, Color(0.35, 0.72, 0.38, 0.75))

	if bandage_stage == -1:
		var base_pt: Vector2 = c + foxtail_anchor + (foxtail_pull_offset * 0.65 if foxtail_grabbed else Vector2.ZERO)
		var tip_pt: Vector2 = base_pt + Vector2(22.0, -36.0)
		var pulse_r: float = 24.0 + sin(anim_t * 6.0) * 3.5
		draw_arc(base_pt + Vector2(10.0, -18.0), pulse_r, 0.0, TAU, 20, Color("#d68910"), 2.5)
		draw_line(base_pt, tip_pt, Color("#9c7a24"), 3.5)
		for k: int in range(5):
			var t_ratio: float = 0.22 + float(k) * 0.16
			var sp: Vector2 = base_pt.lerp(tip_pt, t_ratio)
			draw_line(sp, sp + Vector2(-9.0, -14.0), Color("#d4ac2b"), 2.5)
			draw_line(sp, sp + Vector2(14.0, -8.0), Color("#d4ac2b"), 2.5)

	if bandage_stage == 1 or completed:
		var strips: int = int(ceil(wrap_amount * 4.0))
		for s: int in range(strips):
			var y_off: float = -24.0 + float(s) * 16.0
			var rect_band: Rect2 = Rect2(c + Vector2(-68.0, y_off), Vector2(136.0, 18.0))
			draw_rect(rect_band, Color("#fffaf0"))
			draw_rect(rect_band, Color("#d4c5aa"), false, 2.0)
		if wrap_amount >= 1.0:
			draw_circle(c + Vector2(0.0, 4.0), 13.0, Color("#c0392b"))

	if not completed:
		if bandage_stage == -1:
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

func _draw_dental_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Ağız ve pembe diş etleri
	draw_rect(Rect2(c - Vector2(145.0, 74.0), Vector2(290.0, 148.0)), Color("#d96b78"))
	draw_rect(Rect2(c - Vector2(130.0, 54.0), Vector2(260.0, 108.0)), Color("#7a232e"))
	# Sevimli dil
	draw_circle(c + Vector2(0.0, 32.0), 42.0, Color("#f2848e"))

	# Üst diş dizisi (4 büyük + 2 köpek dişi)
	var top_xs: Array[float] = [-92.0, -54.0, -18.0, 18.0, 54.0, 92.0]
	for i: int in range(top_xs.size()):
		var tx: float = top_xs[i]
		var th: float = 42.0 if (i == 0 or i == 5) else 32.0
		draw_rect(Rect2(c + Vector2(tx - 15.0, -54.0), Vector2(30.0, th)), Color("#fffdf8"))
		draw_rect(Rect2(c + Vector2(tx - 15.0, -54.0), Vector2(30.0, th)), Color("#cfd8dc"), false, 1.5)

	# Alt diş dizisi
	var bot_xs: Array[float] = [-74.0, -36.0, 0.0, 36.0, 74.0]
	for bx: float in bot_xs:
		draw_rect(Rect2(c + Vector2(bx - 14.0, 22.0), Vector2(28.0, 32.0)), Color("#fffdf8"))
		draw_rect(Rect2(c + Vector2(bx - 14.0, 22.0), Vector2(28.0, 32.0)), Color("#cfd8dc"), false, 1.5)

	# Diş taşları / plaklar + köpük efekti
	for i: int in range(plaque_points.size()):
		var pp: Vector2 = c + plaque_points[i]
		var d: float = plaque_dirt[i]
		if d > 0.0:
			draw_circle(pp, 12.0 * d + 4.0, Color(0.76, 0.62, 0.16, 0.88))
			draw_arc(pp, 16.0, 0.0, TAU, 16, Color(0.95, 0.82, 0.25, 0.6), 2.0)
		else:
			draw_circle(pp, 7.0, Color(0.65, 0.96, 0.92, 0.75))

	# Aşama 1: Florür parlatma yıldızları
	if dental_stage == 1 or completed:
		for i: int in range(sparkle_points.size()):
			var sp: Vector2 = c + sparkle_points[i]
			var done_s: bool = sparkle_clicked[i]
			var scol: Color = Color("#2ecc71") if done_s else Color("#00bcd4")
			var r_p: float = 11.0 if done_s else (13.0 + sin(anim_t * 7.0 + float(i)) * 3.0)
			draw_circle(sp, r_p, scol)
			draw_line(sp - Vector2(16.0, 0.0), sp + Vector2(16.0, 0.0), Color("#ffffff"), 2.5)
			draw_line(sp - Vector2(0.0, 16.0), sp + Vector2(0.0, 16.0), Color("#ffffff"), 2.5)

	# Faredeki Diş Fırçası
	if not completed:
		draw_line(mouse_pos + Vector2(56.0, 36.0), mouse_pos, Color("#20b2aa"), 8.0)
		draw_rect(Rect2(mouse_pos - Vector2(14.0, 10.0), Vector2(24.0, 14.0)), Color("#ffffff"))
		draw_circle(mouse_pos + Vector2(-4.0, -4.0), 6.0, Color("#7fffd4"))

func _draw_vaccine_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Üstte Sakinleştirici Doz Zamanlama Çubuğu
	var bar_rect: Rect2 = Rect2(Vector2(c.x - 160.0, 22.0), Vector2(320.0, 24.0))
	draw_rect(bar_rect, Color("#cfdce8"))
	var zone_x: float = bar_rect.position.x + (vaccine_zone_center - 0.16) * bar_rect.size.x
	var zone_w: float = 0.32 * bar_rect.size.x
	draw_rect(Rect2(Vector2(zone_x, bar_rect.position.y), Vector2(zone_w, bar_rect.size.y)), Color("#4cd137"))
	draw_rect(bar_rect, Color("#34495e"), false, 2.0)

	var cur_x: float = bar_rect.position.x + vaccine_cursor * bar_rect.size.x
	draw_rect(Rect2(Vector2(cur_x - 4.0, bar_rect.position.y - 5.0), Vector2(8.0, bar_rect.size.y + 10.0)), Color("#e84118"))

	# Alt kısımda sevimli kedi/köpek gövdesi
	var pet_c: Vector2 = c + Vector2(0.0, 22.0)
	draw_circle(pet_c + Vector2(-56.0, -16.0), 32.0, Color("#95a5a6"))
	var ear1: PackedVector2Array = PackedVector2Array([pet_c + Vector2(-78.0, -36.0), pet_c + Vector2(-82.0, -64.0), pet_c + Vector2(-58.0, -44.0)])
	var ear2: PackedVector2Array = PackedVector2Array([pet_c + Vector2(-50.0, -44.0), pet_c + Vector2(-34.0, -64.0), pet_c + Vector2(-34.0, -34.0)])
	draw_colored_polygon(ear1, Color("#7f8c8d"))
	draw_colored_polygon(ear2, Color("#7f8c8d"))
	draw_circle(pet_c + Vector2(-66.0, -20.0), 3.8, Color("#2c3e50"))
	draw_circle(pet_c + Vector2(10.0, 4.0), 52.0, Color("#aeb6bf"))

	# Omuz enjeksiyon hedefi
	var inj_pt: Vector2 = c + vaccine_inject_pos
	if vaccine_stage == 1:
		var pulse: float = 20.0 + sin(anim_t * 6.0) * 3.5
		draw_arc(inj_pt, pulse, 0.0, TAU, 24, Color("#27ae60"), 3.0)
		draw_circle(inj_pt, 6.0, Color("#2ecc71"))
		if vaccine_inject_hold > 0.0:
			var r_h: float = clampf(vaccine_inject_hold / 1.15, 0.0, 1.0)
			draw_arc(inj_pt, 28.0, -PI * 0.5, -PI * 0.5 + TAU * r_h, 24, Color("#2980b9"), 5.0)

	# Faredeki Şırınga Çizimi
	if not completed:
		var body_start: Vector2 = mouse_pos + Vector2(14.0, -14.0)
		var body_end: Vector2 = mouse_pos + Vector2(46.0, -46.0)
		draw_line(mouse_pos, body_start, Color("#bdc3c7"), 2.5)
		draw_line(body_start, body_end, Color("#dff9fb"), 13.0)
		var fill_ratio: float = 1.0 - clampf(vaccine_inject_hold / 1.15, 0.0, 1.0)
		draw_line(body_start, body_start.lerp(body_end, fill_ratio), Color("#00a8ff"), 9.0)
		draw_line(body_end, body_end + Vector2(14.0, -14.0), Color("#7f8c8d"), 4.5)

func _draw_thermometer_game() -> void:
	var c: Vector2 = _get_canvas_center()
	var head_c: Vector2 = c + Vector2(-24.0, 4.0)

	# Ateşten yanakları kızarmış sevimli dostumuz
	var heat_ratio: float = clampf((body_temp - 38.2) / (39.9 - 38.2), 0.0, 1.0)
	var fur_col: Color = Color("#e8a87c")
	draw_circle(head_c, 58.0, fur_col)
	var ear_l: PackedVector2Array = PackedVector2Array([head_c + Vector2(-46.0, -34.0), head_c + Vector2(-58.0, -78.0), head_c + Vector2(-18.0, -52.0)])
	var ear_r: PackedVector2Array = PackedVector2Array([head_c + Vector2(18.0, -52.0), head_c + Vector2(58.0, -78.0), head_c + Vector2(46.0, -34.0)])
	draw_colored_polygon(ear_l, Color("#c3835a"))
	draw_colored_polygon(ear_r, Color("#c3835a"))
	draw_circle(head_c + Vector2(-20.0, -6.0), 4.5, Color("#2d1e12"))
	draw_circle(head_c + Vector2(20.0, -6.0), 4.5, Color("#2d1e12"))
	draw_circle(head_c + Vector2(0.0, 8.0), 6.0, Color("#5c3a21"))

	# Kızarmış yanaklar ve alın (ateş düştükçe normale döner)
	if heat_ratio > 0.05:
		draw_circle(head_c + Vector2(-30.0, 10.0), 13.0, Color(0.92, 0.26, 0.21, 0.55 * heat_ratio))
		draw_circle(head_c + Vector2(30.0, 10.0), 13.0, Color(0.92, 0.26, 0.21, 0.55 * heat_ratio))
		draw_circle(head_c + Vector2(0.0, -28.0), 22.0, Color(0.95, 0.32, 0.22, 0.45 * heat_ratio))

	# Alın hedefi
	var forehead_pt: Vector2 = c + Vector2(-18.0, -34.0)
	if fever_stage == 0:
		draw_arc(forehead_pt, 20.0 + sin(anim_t * 6.0) * 3.0, 0.0, TAU, 20, Color("#e74c3c"), 2.5)
		if thermo_hold > 0.0:
			var th_r: float = clampf(thermo_hold / 0.95, 0.0, 1.0)
			draw_arc(forehead_pt, 26.0, -PI * 0.5, -PI * 0.5 + TAU * th_r, 20, Color("#27ae60"), 4.5)

	# Sağda büyük Cıvalı Derece Göstergesi
	var tx: float = size.x * 0.80
	draw_rect(Rect2(Vector2(tx - 10.0, 34.0), Vector2(20.0, size.y - 78.0)), Color("#ffffff"))
	draw_rect(Rect2(Vector2(tx - 10.0, 34.0), Vector2(20.0, size.y - 78.0)), Color("#7f8c8d"), false, 2.0)
	var merc_col: Color = Color("#2ecc71").lerp(Color("#e74c3c"), heat_ratio)
	var full_h: float = size.y - 86.0
	var cur_h: float = lerpf(full_h * 0.30, full_h * 0.92, heat_ratio)
	draw_rect(Rect2(Vector2(tx - 6.0, 38.0 + (full_h - cur_h)), Vector2(12.0, cur_h)), merc_col)
	draw_circle(Vector2(tx, size.y - 38.0), 16.0, merc_col)

	# Faredeki Araç: Termometre (0) veya Buz Torbası (1)
	if not completed:
		if fever_stage == 0:
			draw_line(mouse_pos, mouse_pos + Vector2(38.0, -28.0), Color("#ecf0f1"), 9.0)
			draw_circle(mouse_pos, 5.0, Color("#bdc3c7"))
		else:
			draw_circle(mouse_pos, 22.0, Color("#74b9ff"))
			draw_arc(mouse_pos, 22.0, 0.0, TAU, 20, Color("#0984e3"), 2.5)
			draw_rect(Rect2(mouse_pos - Vector2(10.0, 28.0), Vector2(20.0, 8.0)), Color("#dfe6e9"))

func _draw_flea_bath_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Pofuduk kürk gövdesi
	draw_circle(c + Vector2(-48.0, 0.0), 52.0, Color("#c89f78"))
	draw_circle(c + Vector2(12.0, -4.0), 58.0, Color("#cfa780"))
	draw_circle(c + Vector2(62.0, 4.0), 46.0, Color("#c89f78"))

	# Pireler (Aşama 0)
	if flea_stage == 0:
		for i: int in range(flea_bases.size()):
			if not flea_cleared[i]:
				var wobble: Vector2 = Vector2(cos(anim_t * 3.2 + float(i) * 1.4) * 9.0, sin(anim_t * 4.0 + float(i) * 1.9) * 7.0)
				var fp: Vector2 = c + flea_bases[i] + wobble
				draw_circle(fp, 6.5, Color("#2c1608"))
				draw_arc(fp, 15.0 + sin(anim_t * 7.0 + float(i)) * 2.5, 0.0, TAU, 16, Color("#e84393"), 2.0)
			else:
				draw_circle(c + flea_bases[i], 9.0, Color(0.45, 0.85, 0.98, 0.75))

	# Köpük Bulutları (Aşama 1)
	if flea_stage == 1 or completed:
		for i: int in range(foam_points.size()):
			var fp: Vector2 = c + foam_points[i]
			var amt: float = foam_amount[i]
			if amt > 0.02:
				draw_circle(fp, 28.0 * amt, Color(0.98, 0.98, 1.0, 0.90))
				draw_circle(fp + Vector2(14.0, -10.0) * amt, 18.0 * amt, Color(0.94, 0.92, 1.0, 0.88))
				draw_circle(fp + Vector2(-14.0, 8.0) * amt, 16.0 * amt, Color(1.0, 1.0, 1.0, 0.88))
			else:
				draw_arc(fp, 16.0, 0.0, TAU, 16, Color(0.55, 0.42, 0.92, 0.55), 2.0)

	if not completed:
		if flea_stage == 0:
			# Damla pipeti
			draw_line(mouse_pos, mouse_pos + Vector2(24.0, -32.0), Color("#a29bfe"), 7.0)
			draw_circle(mouse_pos, 4.5, Color("#00cec9"))
		else:
			# Banyo süngeri
			draw_rect(Rect2(mouse_pos - Vector2(22.0, 14.0), Vector2(44.0, 28.0)), Color("#ffeaa7"))
			draw_rect(Rect2(mouse_pos - Vector2(22.0, 14.0), Vector2(44.0, 28.0)), Color("#fdcb6e"), false, 2.5)

func _draw_xray_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Arka planda silik pati silüeti
	draw_line(c - Vector2(140.0, 0.0), c + Vector2(140.0, 0.0), Color(0.20, 0.35, 0.48, 0.45), 54.0)

	# Röntgen penceresi (Aşama 0'da fare etrafında, Aşama 1'de tam açık)
	var lens_pos: Vector2 = mouse_pos if xray_stage == 0 else (c + fracture_offset)
	var lens_r: float = 68.0 if xray_stage == 0 else 145.0
	draw_circle(lens_pos, lens_r, Color(0.04, 0.14, 0.22, 0.95))
	draw_arc(lens_pos, lens_r, 0.0, TAU, 32, Color("#48dbfb"), 3.0)

	# Parlayan röntgen kemiği (sadece mercek yakınsa veya Aşama 1'deyse net görünür)
	var frac_pt: Vector2 = c + fracture_offset
	if xray_stage == 1 or lens_pos.distance_to(frac_pt) <= 85.0:
		var bone_col: Color = Color("#dff9fb")
		draw_line(c - Vector2(110.0, 4.0), frac_pt + Vector2(-4.0, -5.0), bone_col, 20.0)
		var gap_shift: Vector2 = Vector2(0.0, 0.0) if completed else Vector2(3.0, 7.0)
		draw_line(frac_pt + gap_shift, c + Vector2(110.0, 4.0), bone_col, 20.0)
		draw_circle(c - Vector2(110.0, 12.0), 14.0, bone_col)
		draw_circle(c - Vector2(110.0, -4.0), 14.0, bone_col)
		draw_circle(c + Vector2(110.0, 12.0), 14.0, bone_col)
		draw_circle(c + Vector2(110.0, -4.0), 14.0, bone_col)
		# Kırık zikzak çizgisi
		if not completed:
			draw_line(frac_pt + Vector2(-6.0, -14.0), frac_pt + Vector2(6.0, 14.0), Color("#ff6b6b"), 3.0)

	# Aşama 1: 3 Ortopedik Sabitleme Pimi
	if xray_stage == 1 or completed:
		if completed:
			draw_rect(Rect2(frac_pt - Vector2(64.0, 22.0), Vector2(128.0, 44.0)), Color(0.28, 0.85, 0.65, 0.35))
			draw_rect(Rect2(frac_pt - Vector2(64.0, 22.0), Vector2(128.0, 44.0)), Color("#1dd1a1"), false, 2.5)
		for i: int in range(pin_points.size()):
			var pp: Vector2 = c + pin_points[i]
			var is_l: bool = pin_locked[i]
			var pcol: Color = Color("#1dd1a1") if is_l else Color("#ff9f43")
			draw_circle(pp, 11.0, pcol)
			draw_arc(pp, 16.0 + sin(anim_t * 6.0 + float(i)) * 2.5, 0.0, TAU, 18, pcol, 2.2)

func _draw_ultrasound_game() -> void:
	var c: Vector2 = _get_canvas_center()

	# Ultrason yelpaze tarama ekranı çerçevesi
	var apex: Vector2 = Vector2(c.x, 22.0)
	var fan_poly: PackedVector2Array = PackedVector2Array([
		apex,
		Vector2(c.x - 165.0, size.y - 24.0),
		Vector2(c.x + 165.0, size.y - 24.0)
	])
	draw_colored_polygon(fan_poly, Color("#1d3540"))
	draw_line(apex, Vector2(c.x - 165.0, size.y - 24.0), Color("#4cc9f0"), 2.0)
	draw_line(apex, Vector2(c.x + 165.0, size.y - 24.0), Color("#4cc9f0"), 2.0)

	# Akustik tarama halkaları
	for r_step: int in range(1, 5):
		var rr: float = float(r_step) * 46.0
		draw_arc(apex, rr, PI * 0.24, PI * 0.76, 20, Color(0.4, 0.85, 0.95, 0.18), 1.5)

	# Eko hedefleri (prob yaklaştığında belirir, bulunduğunda kalıcı parlar)
	for i: int in range(us_targets.size()):
		var tp: Vector2 = c + us_targets[i]
		var dist: float = mouse_pos.distance_to(tp)
		if us_found[i]:
			var beat: float = 12.0 + sin(anim_t * 8.0 + float(i)) * 2.5
			draw_circle(tp, beat, Color("#2ecc71"))
			draw_arc(tp, 18.0, 0.0, TAU, 18, Color("#a3f7bf"), 2.0)
		elif dist <= 85.0:
			var alpha: float = clampf(1.0 - dist / 85.0, 0.15, 0.95)
			draw_circle(tp, 11.0, Color(0.30, 0.82, 0.98, alpha))
			draw_arc(tp, 17.0 + sin(anim_t * 7.0) * 3.0, 0.0, TAU, 18, Color(0.50, 0.95, 1.0, alpha), 2.2)

	if us_hold_idx != -1 and us_hold_time > 0.0:
		var hp: Vector2 = c + us_targets[us_hold_idx]
		var hr: float = clampf(us_hold_time / 0.85, 0.0, 1.0)
		draw_arc(hp, 25.0, -PI * 0.5, -PI * 0.5 + TAU * hr, 24, Color("#2ecc71"), 4.5)

	# Faredeki Ultrason Probu ve akustik konisi
	if not completed:
		var cone: PackedVector2Array = PackedVector2Array([
			mouse_pos,
			mouse_pos + Vector2(-34.0, 54.0),
			mouse_pos + Vector2(34.0, 54.0)
		])
		draw_colored_polygon(cone, Color(0.30, 0.85, 0.98, 0.18))
		draw_rect(Rect2(mouse_pos - Vector2(14.0, 22.0), Vector2(28.0, 24.0)), Color("#dfe6e9"))
		draw_rect(Rect2(mouse_pos - Vector2(16.0, 0.0), Vector2(32.0, 6.0)), Color("#00cec9"))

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
