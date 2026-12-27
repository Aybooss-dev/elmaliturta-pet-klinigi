extends RefCounted
class_name UIIcons

# WebGL, iOS, Android, Mac ve PC'de %100 sıfır kırık karakter ('▯') garantili
# prosedürel yüksek netlikli 24x24 oyun ikonları üreticisi!
static var _cache: Dictionary = {}

static func get_icon(name: String, sz: int = 22) -> ImageTexture:
	var key: String = name + "_" + str(sz)
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c: float = float(sz) * 0.5
	var r: float = float(sz) * 0.40

	for y: int in range(sz):
		for x: int in range(sz):
			var px: float = float(x) + 0.5
			var py: float = float(y) + 0.5
			var dx: float = (px - c) / r
			var dy: float = (py - c) / r
			var dist: float = sqrt(dx * dx + dy * dy)

			if name == "coin":
				if dist <= 1.0:
					var col: Color = Color("#f5be2e") if dist < 0.78 else Color("#c78812")
					if absf(dx) < 0.16 and absf(dy) < 0.48:
						col = Color("#fff3b0")
					img.set_pixel(x, y, col)
			elif name == "apple":
				var ady: float = dy - 0.10
				var heart_d: float = sqrt(dx * dx * 0.92 + ady * ady) - (0.86 - 0.14 * cos(atan2(ady, dx) * 2.0))
				if py < c * 0.52 and absf(dx) < 0.35 and py > c * 0.16:
					if dx > 0.0:
						img.set_pixel(x, y, Color("#5e8c3a"))
					elif absf(dx) < 0.10:
						img.set_pixel(x, y, Color("#6b4423"))
				elif heart_d <= 0.0:
					var acol: Color = Color("#d13528") if heart_d < -0.14 else Color("#8f1f16")
					if dx < -0.22 and ady < -0.15 and heart_d < -0.22:
						acol = Color("#f28b82")
					img.set_pixel(x, y, acol)
			elif name == "star":
				var ang: float = atan2(dy, dx)
				var star_r: float = 0.68 + 0.30 * cos(ang * 5.0 + 1.57)
				if dist <= star_r:
					img.set_pixel(x, y, Color("#ffd23f") if dist < star_r * 0.78 else Color("#c48a14"))
			elif name == "lock":
				if absf(dx) <= 0.64 and dy >= -0.05 and dy <= 0.86:
					var lcol: Color = Color("#e6ad32") if (absf(dx) < 0.52 and dy < 0.74) else Color("#8f6212")
					if absf(dx) < 0.13 and dy > 0.20 and dy < 0.55:
						lcol = Color("#4a3214")
					img.set_pixel(x, y, lcol)
				elif dy < 0.0 and dist <= 0.62 and dist >= 0.36:
					img.set_pixel(x, y, Color("#d4dbe0"))
			elif name == "paw":
				var main_pad: float = sqrt(dx * dx * 0.85 + (dy - 0.28) * (dy - 0.28))
				if main_pad <= 0.46:
					img.set_pixel(x, y, Color("#c4513d"))
				else:
					var toes: Array[Vector2] = [Vector2(-0.52, -0.18), Vector2(-0.19, -0.46), Vector2(0.19, -0.46), Vector2(0.52, -0.18)]
					for tp: Vector2 in toes:
						if Vector2(dx, dy).distance_to(tp) <= 0.21:
							img.set_pixel(x, y, Color("#c4513d"))
							break
			elif name == "broom":
				var rot_x: float = (dx + dy) * 0.707
				var rot_y: float = (dy - dx) * 0.707
				if absf(rot_x) < 0.11 and rot_y > -0.85 and rot_y < 0.22:
					img.set_pixel(x, y, Color("#8a5a36"))
				elif absf(rot_x) < (0.34 + (rot_y - 0.22) * 0.35) and rot_y >= 0.22 and rot_y <= 0.88:
					img.set_pixel(x, y, Color("#e3ba54") if rot_y < 0.78 else Color("#b88d2e"))
			elif name == "bed":
				if dy >= 0.10 and dy <= 0.45 and absf(dx) <= 0.88:
					img.set_pixel(x, y, Color("#578c42"))
				elif absf(dx + 0.76) <= 0.12 and dy >= -0.45 and dy <= 0.78:
					img.set_pixel(x, y, Color("#7d5436"))
				elif absf(dx - 0.76) <= 0.12 and dy >= -0.15 and dy <= 0.78:
					img.set_pixel(x, y, Color("#7d5436"))
				elif dx >= -0.62 and dx <= -0.22 and dy >= -0.12 and dy <= 0.10:
					img.set_pixel(x, y, Color("#fff5e4"))
			elif name == "medal":
				if dy < -0.15 and absf(dx) < 0.42:
					img.set_pixel(x, y, Color("#c0392b") if dx < 0.0 else Color("#2980b9"))
				elif Vector2(dx, dy - 0.22).length() <= 0.56:
					var md: float = Vector2(dx, dy - 0.22).length()
					img.set_pixel(x, y, Color("#ffd54f") if md < 0.42 else Color("#c79116"))
			elif name == "cat":
				var cdist: float = Vector2(dx, dy - 0.10).length()
				if cdist <= 0.66:
					img.set_pixel(x, y, Color("#e09348"))
					if (absf(dx - 0.24) < 0.10 or absf(dx + 0.24) < 0.10) and absf(dy - 0.05) < 0.10:
						img.set_pixel(x, y, Color("#24150c"))
				elif dy < -0.20 and dy > -0.82:
					if (dx > -0.62 and dx < -0.14 and (dx + 0.38) * 1.4 < (dy + 0.82)) or (dx < 0.62 and dx > 0.14 and (0.38 - dx) * 1.4 < (dy + 0.82)):
						img.set_pixel(x, y, Color("#d18237"))
			elif name == "cross":
				if dist <= 0.92:
					var in_plus: bool = (absf(dx) <= 0.22 and absf(dy) <= 0.58) or (absf(dy) <= 0.22 and absf(dx) <= 0.58)
					img.set_pixel(x, y, Color("#fff9ee") if in_plus else Color("#c0392b"))
			elif name == "sync":
				if dist <= 0.86 and dist >= 0.48:
					if absf(dy) > 0.14:
						img.set_pixel(x, y, Color("#7cc6fe"))
			elif name == "door":
				if absf(dx) <= 0.56 and absf(dy) <= 0.86:
					var dcol: Color = Color("#70874b") if (absf(dx) < 0.44 and absf(dy) < 0.76) else Color("#4a3321")
					if Vector2(dx - 0.28, dy - 0.05).length() <= 0.11:
						dcol = Color("#ffd54f")
					img.set_pixel(x, y, dcol)
			elif name == "sound":
				if (dx >= -0.65 and dx <= -0.25 and absf(dy) <= 0.28) or (dx >= -0.25 and dx <= 0.18 and absf(dy) <= 0.28 + (dx + 0.25) * 0.95):
					img.set_pixel(x, y, Color("#fff8e7"))
				elif dx > 0.24 and dist <= 0.82 and dist >= 0.62 and absf(dy) < 0.52:
					img.set_pixel(x, y, Color("#b8e986"))
			elif name == "check":
				# Pürüzsüz beyaz onay tiki
				var d1: float = absf((dy - 0.10) - (dx + 0.22) * 0.95)
				var d2: float = absf((dy - 0.28) + (dx - 0.02) * 1.15)
				if (dx >= -0.52 and dx <= -0.02 and d1 < 0.18) or (dx >= -0.06 and dx <= 0.58 and d2 < 0.18):
					img.set_pixel(x, y, Color("#fff9ee"))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
