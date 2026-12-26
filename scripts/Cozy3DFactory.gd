extends RefCounted
class_name Cozy3DFactory

# Godot 4 Compatibility-Safe Cozy Toon + Rim Light + Inverted-Hull Ink Outline Shader Sistemi
var _toon_shader: Shader
var _outline_shader: Shader
var _mat_cache: Dictionary = {}

var tex_wood: ImageTexture
var tex_tiles: ImageTexture
var tex_rug: ImageTexture
var tex_us_screen: ImageTexture

func _init() -> void:
	_init_shaders()
	_init_procedural_textures()

func _init_shaders() -> void:
	_outline_shader = Shader.new()
	_outline_shader.code = """
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.24, 0.15, 0.10, 1.0);
uniform float outline_width : hint_range(0.0, 0.05) = 0.011;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
"""

	_toon_shader = Shader.new()
	_toon_shader.code = """
shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.78;
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.22;
uniform vec4 rim_color : source_color = vec4(1.0, 0.94, 0.80, 1.0);
uniform float emit_strength : hint_range(0.0, 3.0) = 0.0;

void fragment() {
	vec4 tex_c = texture(albedo_tex, UV * uv_scale);
	vec3 base = albedo_color.rgb * tex_c.rgb;
	ALBEDO = base;
	ROUGHNESS = roughness_val;
	METALLIC = metallic_val;

	// Sıcak hikaye kitabı kenar ışığı (Fresnel rim)
	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	EMISSION = base * emit_strength + rim_color.rgb * fresnel * rim_strength;
}
"""

func _init_procedural_textures() -> void:
	# 1. Sıcak Ahşap Damarlı Doku (64x64)
	var img_w: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var wave: float = sin(float(y) * 0.55 + sin(float(x) * 0.14) * 2.2) * 0.5 + 0.5
			var plank_line: float = 0.86 if (y % 16 == 0) else 1.0
			var v: float = lerpf(0.88, 1.06, wave) * plank_line
			img_w.set_pixel(x, y, Color(v, v * 0.97, v * 0.93, 1.0))
	tex_wood = ImageTexture.create_from_image(img_w)

	# 2. Derz Dolgulu Akdeniz Seramik Karo Dokusu (128x128)
	var img_t: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		for x: int in range(128):
			var gx: int = x % 64
			var gy: int = y % 64
			var is_grout: bool = (gx < 3 or gx > 61 or gy < 3 or gy > 61)
			if is_grout:
				img_t.set_pixel(x, y, Color("#bfa582"))
			else:
				var checker: bool = ((x / 64) + (y / 64)) % 2 == 0
				var subtle: float = sin(float(x * 3 + y * 5) * 0.12) * 0.025
				var base_c: Color = Color("#efe1c9") if checker else Color("#dfc8a4")
				img_t.set_pixel(x, y, base_c.lightened(subtle))
	tex_tiles = ImageTexture.create_from_image(img_t)

	# 3. Geleneksel Kilim Dokusu (64x64)
	var img_r: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var bx: int = mini(x, 63 - x)
			var by: int = mini(y, 63 - y)
			var border: int = mini(bx, by)
			var c: Color = Color("#8f322d")
			if border < 4:
				c = Color("#d8b684")
			elif border >= 6 and border <= 8:
				c = Color("#e8d3ae")
			elif abs(x - 32) + abs(y - 32) < 12:
				c = Color("#cfa26e") if (abs(x - 32) + abs(y - 32)) > 7 else Color("#657644")
			img_r.set_pixel(x, y, c)
	tex_rug = ImageTexture.create_from_image(img_r)

	# 4. Ultrason Ekranı Tarama Konisi Dokusu (64x64)
	var img_u: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var dx: float = float(x - 32)
			var dy: float = float(y - 10)
			var dist: float = sqrt(dx * dx + dy * dy)
			var ang: float = absf(atan2(dx, maxf(dy, 0.1)))
			if dist > 8.0 and dist < 48.0 and ang < 0.62:
				var scan: float = 0.35 + 0.35 * sin(dist * 0.7) * cos(dx * 0.3)
				img_u.set_pixel(x, y, Color(scan * 0.75, scan * 0.92, scan, 1.0))
			else:
				img_u.set_pixel(x, y, Color("#162229"))
	tex_us_screen = ImageTexture.create_from_image(img_u)

func get_toon_mat(col: Color, outline_w: float = 0.010, tex: Texture2D = null, uv_sc: Vector2 = Vector2.ONE, rough: float = 0.78, metal: float = 0.0, emit_e: float = 0.0) -> ShaderMaterial:
	var key: String = "%s_%.3f_%s_%s_%.2f_%.2f_%.2f" % [col.to_html(), outline_w, str(tex), str(uv_sc), rough, metal, emit_e]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _toon_shader
	mat.set_shader_parameter("albedo_color", col)
	mat.set_shader_parameter("uv_scale", uv_sc)
	mat.set_shader_parameter("roughness_val", rough)
	mat.set_shader_parameter("metallic_val", metal)
	mat.set_shader_parameter("emit_strength", emit_e)
	mat.set_shader_parameter("rim_strength", 0.24 if emit_e <= 0.01 else 0.0)
	if tex != null:
		mat.set_shader_parameter("albedo_tex", tex)

	if outline_w > 0.0005:
		var out_mat: ShaderMaterial = ShaderMaterial.new()
		out_mat.shader = _outline_shader
		out_mat.set_shader_parameter("outline_color", Color("#3a2417"))
		out_mat.set_shader_parameter("outline_width", outline_w)
		mat.next_pass = out_mat

	_mat_cache[key] = mat
	return mat

func get_glass_mat(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.roughness = 0.12
	m.metallic = 0.15
	return m

# Geometri Yardımcıları
func add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE, cast_sh: bool = true) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func add_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.009, tex: Texture2D = null, uv_sc: Vector2 = Vector2.ONE, emit_e: float = 0.0) -> MeshInstance3D:
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	var mat: ShaderMaterial = get_toon_mat(col, outline_w, tex, uv_sc, 0.78, 0.0, emit_e)
	return add_mesh(parent, bm, mat, pos, rot_deg)

func add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.009, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var cm: CapsuleMesh = CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(h, r * 2.02)
	cm.radial_segments = 20
	cm.rings = 8
	var mat: ShaderMaterial = get_toon_mat(col, outline_w)
	return add_mesh(parent, cm, mat, pos, rot_deg, sc)

func add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.008, metal: float = 0.0, emit_e: float = 0.0) -> MeshInstance3D:
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 22
	var mat: ShaderMaterial = get_toon_mat(col, outline_w, null, Vector2.ONE, 0.40 if metal > 0.4 else 0.76, metal, emit_e)
	return add_mesh(parent, cm, mat, pos, rot_deg)

func add_sphere(parent: Node3D, r: float, pos: Vector3, col: Color, sc: Vector3 = Vector3.ONE, outline_w: float = 0.008, emit_e: float = 0.0) -> MeshInstance3D:
	var sm: SphereMesh = SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 22
	sm.rings = 12
	var mat: ShaderMaterial = get_toon_mat(col, outline_w, null, Vector2.ONE, 0.72, 0.0, emit_e)
	return add_mesh(parent, sm, mat, pos, Vector3.ZERO, sc)

func add_torus(parent: Node3D, inner_r: float, outer_r: float, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, metal: float = 0.0) -> MeshInstance3D:
	var tm: TorusMesh = TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = 24
	tm.ring_segments = 14
	var mat: ShaderMaterial = get_toon_mat(col, 0.005, null, Vector2.ONE, 0.35 if metal > 0.3 else 0.70, metal)
	return add_mesh(parent, tm, mat, pos, rot_deg)

func add_blob_shadow(parent: Node3D, rx: float, rz: float, pos: Vector3 = Vector3(0.0, 0.012, 0.0)) -> MeshInstance3D:
	var qm: CylinderMesh = CylinderMesh.new()
	qm.top_radius = 1.0
	qm.bottom_radius = 1.0
	qm.height = 0.006
	qm.radial_segments = 20
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.albedo_color = Color(0.18, 0.12, 0.08, 0.28)
	return add_mesh(parent, qm, smat, pos, Vector3.ZERO, Vector3(rx, 1.0, rz), false)

# ============================================================================
# 1. MİMARİ KABUK (Kemerli Pencere, Çerçeveli Tablolar, Aplik Lambalar, Kapı)
# ============================================================================
func build_clinic_room_shell(parent: Node3D) -> void:
	var shell: Node3D = Node3D.new()
	parent.add_child(shell)

	# Prosedürel Derzli Seramik Karo Zemin
	var floor_bm: BoxMesh = BoxMesh.new()
	floor_bm.size = Vector3(8.6, 0.12, 6.6)
	var floor_mat: ShaderMaterial = get_toon_mat(Color.WHITE, 0.0, tex_tiles, Vector2(5.0, 4.0), 0.85)
	add_mesh(shell, floor_bm, floor_mat, Vector3(0.0, -0.06, 0.0), Vector3.ZERO, Vector3.ONE, false)

	# Krem Taş Duvarlar + Alt Zeytin Yeşili Lambri Şeridi (Wainscoting!)
	add_box(shell, Vector3(8.8, 3.8, 0.24), Vector3(0.0, 1.9, -3.3), Color("#f4e8d4"), Vector3.ZERO, 0.0)
	add_box(shell, Vector3(8.6, 1.05, 0.06), Vector3(0.0, 0.52, -3.17), Color("#d7cbb4"), Vector3.ZERO, 0.0, tex_wood, Vector2(6.0, 1.0))
	add_box(shell, Vector3(8.6, 0.09, 0.09), Vector3(0.0, 1.06, -3.15), Color("#7d5638"), Vector3.ZERO, 0.005, tex_wood)

	add_box(shell, Vector3(0.24, 3.8, 6.8), Vector3(-4.3, 1.9, 0.0), Color("#eee0c9"), Vector3.ZERO, 0.0)
	add_box(shell, Vector3(0.06, 1.05, 6.6), Vector3(-4.17, 0.52, 0.0), Color("#d2c5ad"), Vector3.ZERO, 0.0, tex_wood, Vector2(5.0, 1.0))
	add_box(shell, Vector3(0.09, 0.09, 6.6), Vector3(-4.15, 1.06, 0.0), Color("#7d5638"), Vector3.ZERO, 0.005, tex_wood)

	add_box(shell, Vector3(0.24, 3.8, 6.8), Vector3(4.3, 1.9, 0.0), Color("#e9d9bf"), Vector3.ZERO, 0.0)
	add_box(shell, Vector3(0.06, 1.05, 6.6), Vector3(4.17, 0.52, 0.0), Color("#cbbda5"), Vector3.ZERO, 0.0, tex_wood, Vector2(5.0, 1.0))

	# Ahşap Süpürgelikler ve Rustik Tavan Kirişleri
	add_box(shell, Vector3(8.6, 0.16, 0.08), Vector3(0.0, 0.08, -3.15), Color("#6e482b"), Vector3.ZERO, 0.004, tex_wood)
	for bx: float in [-3.0, -0.9, 1.2, 3.2]:
		add_box(shell, Vector3(0.22, 0.24, 6.6), Vector3(bx, 3.68, 0.0), Color("#684428"), Vector3.ZERO, 0.006, tex_wood, Vector2(1.0, 4.0))

	# Sol Duvarda Panjurlu Akdeniz Penceresi + Deniz Manzarası + Begonviller
	add_box(shell, Vector3(0.10, 1.55, 1.85), Vector3(-4.14, 2.10, -0.4), Color("#5c6e3e"), Vector3.ZERO, 0.008, tex_wood)
	add_box(shell, Vector3(0.06, 1.34, 1.64), Vector3(-4.11, 2.10, -0.4), Color("#b9e2f5"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.45)
	add_box(shell, Vector3(0.12, 1.40, 0.06), Vector3(-4.09, 2.10, -0.4), Color("#5c6e3e"), Vector3.ZERO, 0.005)
	add_box(shell, Vector3(0.12, 0.06, 1.70), Vector3(-4.09, 2.10, -0.4), Color("#5c6e3e"), Vector3.ZERO, 0.005)
	add_box(shell, Vector3(0.22, 0.10, 2.05), Vector3(-4.06, 1.30, -0.4), Color("#7a5335"), Vector3.ZERO, 0.007, tex_wood)
	# Pembe begonvil çiçekleri ve yapraklar
	for bz_i: int in range(5):
		var bz: float = -1.1 + float(bz_i) * 0.36
		var by: float = 2.82 - absf(float(bz_i - 2)) * 0.08
		add_sphere(shell, 0.15, Vector3(-4.04, by, bz), Color("#d64b73") if bz_i % 2 == 0 else Color("#e56d90"), Vector3(0.8, 1.0, 1.1), 0.007)
		add_sphere(shell, 0.11, Vector3(-4.05, by + 0.10, bz + 0.12), Color("#587838"), Vector3(0.7, 0.8, 1.2), 0.006)

	# Sağ Arka Köşede Panelli Zeytin Yeşili Klinik Kapısı + Pirinç Kulp
	add_box(shell, Vector3(1.18, 2.35, 0.10), Vector3(3.25, 1.18, -3.14), Color("#6e492c"), Vector3.ZERO, 0.008, tex_wood)
	add_box(shell, Vector3(1.02, 2.22, 0.12), Vector3(3.25, 1.12, -3.12), Color("#617343"), Vector3.ZERO, 0.008, tex_wood)
	add_box(shell, Vector3(0.74, 0.76, 0.15), Vector3(3.25, 1.62, -3.11), Color("#b9dce8"), Vector3.ZERO, 0.005, null, Vector2.ONE, 0.2)
	add_sphere(shell, 0.055, Vector3(2.85, 1.06, -3.02), Color("#e0b24c"), Vector3.ONE, 0.005)

	# Arka Duvarda Çerçeveli Veteriner Posterleri ve Sıcak Duvar Apliği Lambalar!
	_build_framed_picture(shell, Vector3(-2.6, 2.25, -3.14), Color("#d98b5f"))
	_build_framed_picture(shell, Vector3(1.65, 2.25, -3.14), Color("#6e9460"))
	_build_wall_sconce(shell, Vector3(-1.3, 2.45, -3.10))
	_build_wall_sconce(shell, Vector3(0.45, 2.45, -3.10))

	# Pencereden Süzülen Sıcak Güneş Tozu Parçacıkları (CPUParticles3D - hafif, atmosferik!)
	var dust_vfx: CPUParticles3D = CPUParticles3D.new()
	dust_vfx.position = Vector3(-2.4, 2.1, -0.3)
	dust_vfx.amount = 16
	dust_vfx.lifetime = 4.5
	var pm: SphereMesh = SphereMesh.new()
	pm.radius = 0.028
	pm.height = 0.056
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.94, 0.72, 0.55)
	pm.material = pmat
	dust_vfx.mesh = pm
	dust_vfx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_vfx.emission_box_extents = Vector3(1.3, 0.8, 1.2)
	dust_vfx.gravity = Vector3(0.04, -0.03, 0.01)
	shell.add_child(dust_vfx)

func _build_framed_picture(parent: Node3D, pos: Vector3, accent: Color) -> void:
	add_box(parent, Vector3(0.68, 0.82, 0.05), pos, Color("#785032"), Vector3.ZERO, 0.007, tex_wood)
	add_box(parent, Vector3(0.54, 0.68, 0.06), pos, Color("#fbf3e4"), Vector3.ZERO, 0.003)
	# İçinde minik pati çizimi kabartması
	add_sphere(parent, 0.10, pos + Vector3(0.0, -0.06, 0.035), accent, Vector3(1.1, 0.9, 0.3), 0.003)
	for px: float in [-0.10, -0.035, 0.035, 0.10]:
		add_sphere(parent, 0.038, pos + Vector3(px, 0.09 - absf(px) * 0.3, 0.035), accent, Vector3(1.0, 1.2, 0.3), 0.002)

func _build_wall_sconce(parent: Node3D, pos: Vector3) -> void:
	add_cyl(parent, 0.08, 0.08, 0.05, pos, Color("#6e492c"), Vector3(90.0, 0.0, 0.0), 0.005)
	add_cyl(parent, 0.10, 0.18, 0.22, pos + Vector3(0.0, 0.08, 0.12), Color("#fff1c2"), Vector3.ZERO, 0.006, 0.0, 0.75)

# ============================================================================
# 2. DETAYLI 3D KARAKTER MODELİ (HEKİM: Gözlük, Bere/Fiyonk, Stetoskop, Kollar)
# ============================================================================
func build_detailed_doctor(parent: Node3D, is_female: bool, is_scrubs: bool) -> Dictionary:
	var root: Node3D = Node3D.new()
	parent.add_child(root)

	add_blob_shadow(root, 0.38, 0.34)

	var top_col: Color = Color("#657644") if is_female else Color("#8d332a")
	var bot_col: Color = Color("#7d2e2b") if (is_female and not is_scrubs) else top_col.darkened(0.18)
	if not is_female and not is_scrubs:
		top_col = Color("#a36738")
		bot_col = Color("#3e4f35")

	# Sol ve Sağ Bacak Pivotları + Yuvarlatılmış Ayakkabılar
	var leg_l_piv: Node3D = Node3D.new()
	leg_l_piv.position = Vector3(-0.12, 0.44, 0.0)
	root.add_child(leg_l_piv)
	add_capsule(leg_l_piv, 0.085, 0.42, Vector3(0.0, -0.20, 0.0), bot_col, Vector3.ZERO, 0.008)
	var shoe_col: Color = Color("#f2eadc") if (is_female and is_scrubs) else Color("#36261c")
	add_capsule(leg_l_piv, 0.095, 0.26, Vector3(0.0, -0.39, 0.05), shoe_col, Vector3(90.0, 0.0, 0.0), 0.008)

	var leg_r_piv: Node3D = Node3D.new()
	leg_r_piv.position = Vector3(0.12, 0.44, 0.0)
	root.add_child(leg_r_piv)
	add_capsule(leg_r_piv, 0.085, 0.42, Vector3(0.0, -0.20, 0.0), bot_col, Vector3.ZERO, 0.008)
	add_capsule(leg_r_piv, 0.095, 0.26, Vector3(0.0, -0.39, 0.05), shoe_col, Vector3(90.0, 0.0, 0.0), 0.008)

	# Katmanlı Etek (Kadın Günlük) veya Bel Kuşağı (Önlük)
	if is_female and not is_scrubs:
		add_cyl(root, 0.20, 0.35, 0.22, Vector3(0.0, 0.56, 0.0), Color("#943538"), Vector3.ZERO, 0.009)
		add_cyl(root, 0.24, 0.39, 0.20, Vector3(0.0, 0.42, 0.0), Color("#782629"), Vector3.ZERO, 0.009)
	else:
		add_torus(root, 0.19, 0.24, Vector3(0.0, 0.52, 0.0), Color("#8c312b"))

	# Yumuşak Gövde + Yaka + Göğüste Elma Arması!
	add_capsule(root, 0.23, 0.66, Vector3(0.0, 0.76, 0.0), top_col, Vector3.ZERO, 0.010)
	add_sphere(root, 0.042, Vector3(-0.11, 0.84, 0.21), Color("#c23428"), Vector3(1.0, 1.0, 0.5), 0.004)

	# Gerçek 3D Stetoskop (TorusMesh Boyun Halkası + Göğüs Tamburu)
	add_torus(root, 0.14, 0.175, Vector3(0.0, 0.99, 0.04), Color("#4a525a"), Vector3(24.0, 0.0, 0.0), 0.4)
	add_cyl(root, 0.038, 0.038, 0.025, Vector3(0.09, 0.82, 0.22), Color("#dfe5eb"), Vector3(90.0, 0.0, 0.0), 0.004, 0.7)

	# Sol ve Sağ Hareketli Kollar + Ten Rengi Eller
	var arm_l_piv: Node3D = Node3D.new()
	arm_l_piv.position = Vector3(-0.27, 0.94, 0.0)
	root.add_child(arm_l_piv)
	add_capsule(arm_l_piv, 0.068, 0.42, Vector3(-0.03, -0.17, 0.0), top_col, Vector3(0.0, 0.0, 12.0), 0.008)
	add_sphere(arm_l_piv, 0.068, Vector3(-0.07, -0.37, 0.02), Color("#f8d7b8"), Vector3.ONE, 0.006)

	var arm_r_piv: Node3D = Node3D.new()
	arm_r_piv.position = Vector3(0.27, 0.94, 0.0)
	root.add_child(arm_r_piv)
	add_capsule(arm_r_piv, 0.068, 0.42, Vector3(0.03, -0.17, 0.0), top_col, Vector3(0.0, 0.0, -12.0), 0.008)
	add_sphere(arm_r_piv, 0.068, Vector3(0.07, -0.37, 0.02), Color("#f8d7b8"), Vector3.ONE, 0.006)

	# Sağ Elde Detaylı 3D Ahşap Süpürge
	var broom: Node3D = Node3D.new()
	broom.position = Vector3(0.08, -0.32, 0.08)
	arm_r_piv.add_child(broom)
	add_cyl(broom, 0.024, 0.024, 1.05, Vector3(0.0, 0.08, 0.0), Color("#7c5332"), Vector3(12.0, 0.0, -8.0), 0.006)
	add_capsule(broom, 0.08, 0.36, Vector3(0.06, -0.44, 0.11), Color("#8c3328"), Vector3(0.0, 0.0, 90.0), 0.006)
	add_box(broom, Vector3(0.36, 0.18, 0.14), Vector3(0.06, -0.55, 0.11), Color("#dfc84b") if false else Color("#d9b158"), Vector3.ZERO, 0.007)
	broom.visible = false

	# Baş, Kulaklar, Sevimli Yüz, Göz Parıltıları (Catchlights) ve Yanak Allığı!
	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 1.30, 0.0)
	root.add_child(head)

	add_sphere(head, 0.28, Vector3.ZERO, Color("#fae8d4") if false else Color("#f8d6b6"), Vector3(1.04, 0.98, 1.0), 0.011)
	add_sphere(head, 0.065, Vector3(-0.27, -0.02, 0.0), Color("#f4caa6"), Vector3(0.5, 0.9, 0.8), 0.006)
	add_sphere(head, 0.065, Vector3(0.27, -0.02, 0.0), Color("#f4caa6"), Vector3(0.5, 0.9, 0.8), 0.006)
	# Minik burun & pembe yanaklar
	add_sphere(head, 0.032, Vector3(0.0, -0.02, 0.275), Color("#eba988"), Vector3.ONE, 0.003)
	add_sphere(head, 0.048, Vector3(-0.15, -0.05, 0.23), Color("#eb8c83"), Vector3(1.1, 0.7, 0.4), 0.0)
	add_sphere(head, 0.048, Vector3(0.15, -0.05, 0.23), Color("#eb8c83"), Vector3(1.1, 0.7, 0.4), 0.0)
	# Parlak gözler + beyaz catchlight!
	add_sphere(head, 0.040, Vector3(-0.10, 0.02, 0.255), Color("#261710"), Vector3(1.0, 1.15, 0.6), 0.0)
	add_sphere(head, 0.040, Vector3(0.10, 0.02, 0.255), Color("#261710"), Vector3(1.0, 1.15, 0.6), 0.0)
	add_sphere(head, 0.015, Vector3(-0.088, 0.036, 0.278), Color.WHITE, Vector3.ONE, 0.0, 0.8)
	add_sphere(head, 0.015, Vector3(0.112, 0.036, 0.278), Color.WHITE, Vector3.ONE, 0.0, 0.8)

	if is_female:
		var hair_c: Color = Color("#6e4027")
		# Kakül ve Yanlardan Dökülen Uzun Dalgalı Bukleler!
		add_sphere(head, 0.295, Vector3(0.0, 0.06, -0.04), hair_c, Vector3(1.06, 0.98, 1.02), 0.010)
		for hx: float in [-0.15, -0.05, 0.05, 0.15]:
			add_capsule(head, 0.055, 0.18, Vector3(hx, 0.15, 0.21), hair_c, Vector3(-20.0, 0.0, hx * 35.0), 0.006)
		for side: float in [-1.0, 1.0]:
			add_capsule(head, 0.11, 0.52, Vector3(side * 0.23, -0.14, -0.06), hair_c, Vector3(8.0, 0.0, -side * 12.0), 0.009)
			add_sphere(head, 0.13, Vector3(side * 0.26, -0.36, -0.08), hair_c, Vector3.ONE, 0.008)
		add_capsule(head, 0.22, 0.56, Vector3(0.0, -0.18, -0.16), hair_c, Vector3(10.0, 0.0, 0.0), 0.009)

		# 3D Altın Çerçeveli Gözlük (TorusMesh x 2 + Köprü)!
		add_torus(head, 0.058, 0.074, Vector3(-0.10, 0.02, 0.265), Color("#dfa234"), Vector3(90.0, 0.0, 0.0), 0.35)
		add_torus(head, 0.058, 0.074, Vector3(0.10, 0.02, 0.265), Color("#dfa234"), Vector3(90.0, 0.0, 0.0), 0.35)
		add_cyl(head, 0.010, 0.010, 0.06, Vector3(0.0, 0.025, 0.27), Color("#dfa234"), Vector3(0.0, 0.0, 90.0), 0.002)

		if not is_scrubs:
			# Saplı Bordo Fransız Beresi!
			add_sphere(head, 0.27, Vector3(-0.02, 0.23, -0.02), Color("#8c2930"), Vector3(1.12, 0.45, 1.12), 0.010)
			add_capsule(head, 0.022, 0.09, Vector3(-0.03, 0.34, -0.02), Color("#8c2930"), Vector3(0.0, 0.0, 20.0), 0.005)
		else:
			# Bordo Saç Fiyongu!
			add_capsule(head, 0.065, 0.22, Vector3(-0.24, 0.14, -0.12), Color("#942b32"), Vector3(0.0, 30.0, 55.0), 0.007)
			add_capsule(head, 0.065, 0.22, Vector3(-0.30, 0.06, -0.12), Color("#942b32"), Vector3(0.0, 30.0, -35.0), 0.007)
	else:
		# Erkek Hekim: Katmanlı Kıvırcık Saç Bukleleri + Kaşlar + Gümüş Halka Küpe!
		var dark_hair: Color = Color("#2b1e17")
		add_sphere(head, 0.29, Vector3(0.0, 0.08, -0.04), dark_hair, Vector3(1.04, 0.94, 1.02), 0.010)
		var curls: Array[Vector3] = [
			Vector3(-0.16, 0.22, 0.12), Vector3(0.0, 0.25, 0.15), Vector3(0.16, 0.21, 0.12),
			Vector3(-0.24, 0.14, 0.02), Vector3(0.24, 0.14, 0.02), Vector3(-0.08, 0.28, -0.02), Vector3(0.10, 0.27, -0.04)
		]
		for cp: Vector3 in curls:
			add_sphere(head, 0.095, cp, dark_hair, Vector3.ONE, 0.007)
		# Gümüş halka küpe
		add_torus(head, 0.024, 0.036, Vector3(-0.28, -0.07, 0.02), Color("#e3e8ed"), Vector3(0.0, 90.0, 0.0), 0.8)

	return {
		"root": root,
		"leg_l": leg_l_piv,
		"leg_r": leg_r_piv,
		"arm_l": arm_l_piv,
		"arm_r": arm_r_piv,
		"broom": broom
	}

# ============================================================================
# 3. DETAYLI 3D MASKOT KEDİ (4 Pati, Tekir Şeritler, Bıyıklar, Elmalı Tasma)
# ============================================================================
func build_detailed_cat(parent: Node3D) -> Dictionary:
	var root: Node3D = Node3D.new()
	parent.add_child(root)

	add_blob_shadow(root, 0.30, 0.38)

	var fur: Color = Color("#d18d4e")
	var stripe: Color = Color("#7d4822")
	var cream: Color = Color("#f7e5cc")

	# Kapsül Gövde + Krem Göğüs + 3 Tekir Sırt Şeridi
	add_capsule(root, 0.175, 0.56, Vector3(0.0, 0.23, 0.0), fur, Vector3(90.0, 0.0, 0.0), 0.009)
	add_sphere(root, 0.14, Vector3(0.0, 0.21, 0.14), cream, Vector3(0.85, 0.85, 0.7), 0.0)
	for sz: float in [-0.12, -0.02, 0.08]:
		add_torus(root, 0.135, 0.178, Vector3(0.0, 0.24, sz), stripe, Vector3(90.0, 0.0, 0.0))

	# 4 Ayrı Beyaz Uçlu Pati!
	var paws: Array[Node3D] = []
	var paw_offsets: Array[Vector3] = [
		Vector3(-0.10, 0.12, 0.16), Vector3(0.10, 0.12, 0.16),
		Vector3(-0.10, 0.12, -0.15), Vector3(0.10, 0.12, -0.15)
	]
	for po: Vector3 in paw_offsets:
		var p_piv: Node3D = Node3D.new()
		p_piv.position = po
		root.add_child(p_piv)
		add_capsule(p_piv, 0.048, 0.16, Vector3(0.0, -0.04, 0.0), fur, Vector3.ZERO, 0.006)
		add_sphere(p_piv, 0.052, Vector3(0.0, -0.10, 0.02), cream, Vector3(1.0, 0.75, 1.2), 0.005)
		paws.append(p_piv)

	# Kedi Başı + Pembe İçli Sivri Kulaklar + Göz Parıltıları + Bıyıklar
	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 0.42, 0.25)
	root.add_child(head)

	add_sphere(head, 0.195, Vector3.ZERO, fur, Vector3(1.06, 0.96, 1.0), 0.009)
	add_sphere(head, 0.095, Vector3(0.0, -0.05, 0.14), cream, Vector3(1.15, 0.75, 0.7), 0.0)
	add_sphere(head, 0.026, Vector3(0.0, -0.02, 0.195), Color("#df7878"), Vector3.ONE, 0.003)

	# Kulaklar (Dış tekir + İç pembe)
	for side: float in [-1.0, 1.0]:
		add_cyl(head, 0.008, 0.082, 0.17, Vector3(side * 0.12, 0.19, -0.01), fur, Vector3(6.0, 0.0, -side * 16.0), 0.007)
		add_cyl(head, 0.004, 0.048, 0.12, Vector3(side * 0.12, 0.18, 0.02), Color("#eba0a0"), Vector3(6.0, 0.0, -side * 16.0), 0.0)
		# Göz + Işıltı
		add_sphere(head, 0.032, Vector3(side * 0.075, 0.02, 0.172), Color("#21140c"), Vector3.ONE, 0.0)
		add_sphere(head, 0.012, Vector3(side * 0.075 + 0.01, 0.032, 0.192), Color.WHITE, Vector3.ONE, 0.0, 0.9)
		# 2'şer Bıyık
		add_cyl(head, 0.004, 0.004, 0.16, Vector3(side * 0.16, -0.03, 0.14), Color("#3b2618"), Vector3(0.0, 0.0, 82.0 * side), 0.0)
		add_cyl(head, 0.004, 0.004, 0.15, Vector3(side * 0.16, -0.06, 0.14), Color("#3b2618"), Vector3(0.0, 0.0, 98.0 * side), 0.0)

	# Yeşil Tasma + Yapraklı Minik 3D Kırmızı Elma Madalyonu!
	add_torus(root, 0.115, 0.148, Vector3(0.0, 0.31, 0.21), Color("#4a6b34"), Vector3(22.0, 0.0, 0.0))
	add_sphere(root, 0.052, Vector3(0.0, 0.24, 0.34), Color("#c23025"), Vector3(1.05, 0.95, 1.0), 0.005)
	add_sphere(root, 0.022, Vector3(0.02, 0.29, 0.34), Color("#5c8538"), Vector3(1.4, 0.6, 0.8), 0.002)

	# S-Kavisli Boğumlu Sallanan Kuyruk
	var tail_piv: Node3D = Node3D.new()
	tail_piv.position = Vector3(0.0, 0.27, -0.24)
	root.add_child(tail_piv)
	add_capsule(tail_piv, 0.036, 0.26, Vector3(0.0, 0.09, -0.08), fur, Vector3(-42.0, 0.0, 0.0), 0.006)
	add_capsule(tail_piv, 0.034, 0.22, Vector3(0.0, 0.24, -0.15), stripe, Vector3(-12.0, 0.0, 0.0), 0.006)

	return {
		"root": root,
		"tail": tail_piv,
		"paws": paws
	}

# ============================================================================
# 4. TÜRE GÖRE 3D HASTA HAYVAN MODELİ (Kedi 🐱, Köpek 🐶, Cüce Tavşan 🐰)
# ============================================================================
func build_patient_pet_3d(parent: Node3D, pet_label: String, pos: Vector3, with_blanket: bool = false, blanket_col: Color = Color("#c96450")) -> Node3D:
	var node: Node3D = Node3D.new()
	node.position = pos
	parent.add_child(node)

	var is_dog: bool = pet_label.contains("🐶") or pet_label.contains("Golden") or pet_label.contains("Kangal") or pet_label.contains("Cocker") or pet_label.contains("Pug")
	var is_bunny: bool = pet_label.contains("🐰") or pet_label.contains("Tavşan")

	var fur_c: Color = Color("#f2ece1")
	if is_dog:
		fur_c = Color("#d9a05b")
	elif is_bunny:
		fur_c = Color("#cfa07a")
	elif pet_label.contains("Zeytin"):
		fur_c = Color("#3a3a3c")
	elif pet_label.contains("Şeftali"):
		fur_c = Color("#e0964f")

	if with_blanket:
		# Kumaş dokulu yumuşak kabarık battaniye
		add_capsule(node, 0.34, 0.96, Vector3(0.0, 0.14, 0.14), blanket_col, Vector3(0.0, 0.0, 90.0), 0.009, Vector3(1.0, 0.65, 1.05))
		add_box(node, Vector3(0.82, 0.08, 0.16), Vector3(0.0, 0.23, -0.18), Color("#fbf3e4"), Vector3.ZERO, 0.005)
	else:
		add_capsule(node, 0.21, 0.62, Vector3(0.0, 0.20, 0.06), fur_c, Vector3(90.0, 0.0, 0.0), 0.009)
		add_sphere(node, 0.065, Vector3(-0.14, 0.08, -0.18), fur_c)
		add_sphere(node, 0.065, Vector3(0.14, 0.08, -0.18), fur_c)

	# Baş: Yastık tarafında (-0.28) durur ama sevimli yüzü her zaman kameraya (+Z) bakar!
	var head_z: float = 0.30 if not with_blanket else -0.26
	var hc: Vector3 = Vector3(0.0, 0.28, head_z)
	add_sphere(node, 0.21, hc, fur_c, Vector3(1.05, 0.96, 1.0), 0.009)
	add_sphere(node, 0.032, hc + Vector3(0.0, -0.02, 0.19), Color("#3b2318") if is_dog else Color("#e07b7b"))
	add_sphere(node, 0.028, hc + Vector3(-0.08, 0.03, 0.17), Color("#21140d"), Vector3.ONE, 0.0)
	add_sphere(node, 0.028, hc + Vector3(0.08, 0.03, 0.17), Color("#21140d"), Vector3.ONE, 0.0)

	if is_dog:
		# Sarkık uzun köpek kulakları ve burun çıkıntısı
		add_sphere(node, 0.09, hc + Vector3(0.0, -0.04, 0.15), fur_c.lightened(0.12), Vector3(0.9, 0.75, 1.1), 0.005)
		add_capsule(node, 0.065, 0.26, hc + Vector3(-0.20, -0.04, 0.0), fur_c.darkened(0.16), Vector3(0.0, 0.0, 18.0), 0.007)
		add_capsule(node, 0.065, 0.26, hc + Vector3(0.20, -0.04, 0.0), fur_c.darkened(0.16), Vector3(0.0, 0.0, -18.0), 0.007)
	elif is_bunny:
		# Uzun dik tavşan kulakları!
		add_capsule(node, 0.048, 0.34, hc + Vector3(-0.08, 0.26, 0.0), fur_c, Vector3(0.0, 0.0, 8.0), 0.007)
		add_capsule(node, 0.048, 0.34, hc + Vector3(0.08, 0.26, 0.0), fur_c, Vector3(0.0, 0.0, -8.0), 0.007)
	else:
		# Sivri kedi kulakları
		add_cyl(node, 0.008, 0.075, 0.16, hc + Vector3(-0.12, 0.19, 0.0), fur_c, Vector3(0.0, 0.0, 16.0), 0.007)
		add_cyl(node, 0.008, 0.075, 0.16, hc + Vector3(0.12, 0.19, 0.0), fur_c, Vector3(0.0, 0.0, -16.0), 0.007)

	return node

# ============================================================================
# 5. ODA BAZLI ZENGİN 3D MOBİLYA SETLERİ
# ============================================================================
func build_room_furniture(parent: Node3D, room_id: String, waiting_pet_label: String) -> void:
	if room_id == "reception":
		# Geleneksel Desenli Dokulu Halı
		var rug_bm: BoxMesh = BoxMesh.new()
		rug_bm.size = Vector3(2.9, 0.025, 1.85)
		add_mesh(parent, rug_bm, get_toon_mat(Color.WHITE, 0.005, tex_rug), Vector3(0.1, 0.015, 1.15))

		# Panelli Zeytin Yeşili Resepsiyon Bankosu + Ahşap Tezgah + Bilgisayar + Yapraklı Kırmızı Elma + Kayıt Defteri
		add_blob_shadow(parent, 1.55, 0.58, Vector3(-1.45, 0.01, -1.25))
		add_box(parent, Vector3(2.8, 1.04, 0.88), Vector3(-1.45, 0.52, -1.25), Color("#637543"), Vector3.ZERO, 0.010, tex_wood, Vector2(2.0, 1.0))
		for px: float in [-2.3, -1.45, -0.6]:
			add_box(parent, Vector3(0.68, 0.72, 0.05), Vector3(px, 0.52, -0.80), Color("#556638"), Vector3.ZERO, 0.006)
		add_box(parent, Vector3(3.0, 0.10, 1.04), Vector3(-1.45, 1.08, -1.25), Color("#d4ad7f"), Vector3.ZERO, 0.009, tex_wood)
		# Monitör + Klavye
		add_box(parent, Vector3(0.76, 0.50, 0.06), Vector3(-1.25, 1.44, -1.15), Color("#2c3136"), Vector3(-6.0, 0.0, 0.0), 0.007)
		add_box(parent, Vector3(0.66, 0.40, 0.07), Vector3(-1.25, 1.44, -1.16), Color("#8ec5d6"), Vector3(-6.0, 0.0, 0.0), 0.0, null, Vector2.ONE, 0.3)
		add_cyl(parent, 0.05, 0.14, 0.18, Vector3(-1.25, 1.18, -1.15), Color("#2c3136"), Vector3.ZERO, 0.005)
		# Bankodaki İkonik Kırmızı Elma ve Defter!
		add_sphere(parent, 0.105, Vector3(-2.22, 1.22, -1.05), Color("#c23025"), Vector3(1.06, 0.96, 1.06), 0.007)
		add_cyl(parent, 0.012, 0.012, 0.07, Vector3(-2.22, 1.33, -1.05), Color("#5c3a21"), Vector3(0.0, 0.0, -14.0), 0.003)
		add_sphere(parent, 0.04, Vector3(-2.18, 1.32, -1.05), Color("#5e8738"), Vector3(1.5, 0.5, 0.8), 0.003)
		add_box(parent, Vector3(0.38, 0.05, 0.48), Vector3(-0.45, 1.15, -1.15), Color("#8c332b"), Vector3(0.0, 14.0, 0.0), 0.006)

		# Yuvarlatılmış Kolçaklı ve Elma Yastıklı Bordo Kanepe!
		add_blob_shadow(parent, 1.35, 0.62, Vector3(1.95, 0.01, -1.85))
		add_box(parent, Vector3(2.2, 0.34, 0.92), Vector3(1.95, 0.24, -1.85), Color("#993834"), Vector3.ZERO, 0.010)
		add_capsule(parent, 0.22, 2.24, Vector3(1.95, 0.72, -2.20), Color("#8c2f2b"), Vector3(0.0, 0.0, 90.0), 0.010)
		add_capsule(parent, 0.16, 0.94, Vector3(0.84, 0.48, -1.85), Color("#852b27"), Vector3(90.0, 0.0, 0.0), 0.009)
		add_capsule(parent, 0.16, 0.94, Vector3(3.06, 0.48, -1.85), Color("#852b27"), Vector3(90.0, 0.0, 0.0), 0.009)
		# Elma desenli krem kırlent yastık
		add_capsule(parent, 0.15, 0.42, Vector3(2.65, 0.56, -1.88), Color("#f5ead6"), Vector3(12.0, -18.0, 15.0), 0.007)

		# Köşe Zeytin Ağacı Saksısı
		_build_potted_olive_tree(parent, Vector3(-3.45, 0.0, -2.45))

	elif room_id == "exam":
		# Çekmeceli & Kulplu Zeytin Yeşili Muayene Dolabı ve Lavabo
		add_box(parent, Vector3(4.5, 0.94, 0.84), Vector3(-0.3, 0.47, -2.62), Color("#637543"), Vector3.ZERO, 0.010, tex_wood, Vector2(3.0, 1.0))
		add_box(parent, Vector3(4.65, 0.08, 0.92), Vector3(-0.3, 0.98, -2.62), Color("#efe6d5"), Vector3.ZERO, 0.008)
		for dx: float in [-1.9, -0.85, 0.2, 1.25]:
			add_box(parent, Vector3(0.86, 0.34, 0.04), Vector3(dx, 0.68, -2.19), Color("#556638"), Vector3.ZERO, 0.005)
			add_sphere(parent, 0.035, Vector3(dx, 0.68, -2.15), Color("#d9b15b"), Vector3.ONE, 0.003)
		# Krom Lavabo Musluğu
		add_torus(parent, 0.08, 0.11, Vector3(1.25, 1.16, -2.68), Color("#dce2e8"), Vector3(0.0, 90.0, 0.0), 0.75)

		# Profesyonel Hidrolik 3D Muayene Masası + Döner Tabure + Tavan Cerrahi Lambası!
		add_blob_shadow(parent, 1.15, 0.72, Vector3(0.15, 0.01, -0.35))
		add_box(parent, Vector3(1.15, 0.08, 0.72), Vector3(0.15, 0.04, -0.35), Color("#8e99a4"), Vector3.ZERO, 0.007)
		add_cyl(parent, 0.14, 0.18, 0.84, Vector3(0.15, 0.46, -0.35), Color("#cfd7df"), Vector3.ZERO, 0.008, 0.65)
		add_box(parent, Vector3(2.05, 0.10, 1.16), Vector3(0.15, 0.92, -0.35), Color("#dfe5eb"), Vector3.ZERO, 0.009)
		add_box(parent, Vector3(1.88, 0.06, 1.00), Vector3(0.15, 0.99, -0.35), Color("#8db078"), Vector3.ZERO, 0.007)
		# Hekim Döner Taburesi
		add_cyl(parent, 0.22, 0.22, 0.08, Vector3(1.55, 0.56, -0.15), Color("#5c402c"), Vector3.ZERO, 0.007)
		add_cyl(parent, 0.035, 0.05, 0.52, Vector3(1.55, 0.28, -0.15), Color("#95a0aa"), Vector3.ZERO, 0.005, 0.6)
		# Tavan Eklemli Cerrahi Muayene Lambası
		add_cyl(parent, 0.04, 0.04, 1.05, Vector3(0.15, 3.15, -0.35), Color("#8e99a4"), Vector3.ZERO, 0.006, 0.5)
		add_sphere(parent, 0.36, Vector3(0.15, 2.56, -0.35), Color("#e6ecf0"), Vector3(1.1, 0.45, 1.1), 0.008)
		add_cyl(parent, 0.28, 0.28, 0.04, Vector3(0.15, 2.46, -0.35), Color("#fff5c8"), Vector3.ZERO, 0.0, 0.0, 0.85)

		if waiting_pet_label != "":
			build_patient_pet_3d(parent, waiting_pet_label, Vector3(0.15, 1.02, -0.35), false)
		_build_potted_olive_tree(parent, Vector3(-3.45, 0.0, -2.35))

	elif room_id == "lab":
		# Çekmeceli L-Laboratuvar Tezgahı
		add_box(parent, Vector3(5.2, 0.94, 0.88), Vector3(-0.2, 0.47, -2.55), Color("#637543"), Vector3.ZERO, 0.010, tex_wood, Vector2(3.0, 1.0))
		add_box(parent, Vector3(5.32, 0.08, 0.96), Vector3(-0.2, 0.98, -2.55), Color("#f5f1e8"), Vector3.ZERO, 0.008)
		add_box(parent, Vector3(0.92, 0.94, 2.7), Vector3(-3.35, 0.47, -1.15), Color("#637543"), Vector3.ZERO, 0.010, tex_wood, Vector2(1.0, 2.0))
		add_box(parent, Vector3(1.00, 0.08, 2.8), Vector3(-3.35, 0.98, -1.15), Color("#f5f1e8"), Vector3.ZERO, 0.008)

		# Detaylı 3D Çift Okülerli Mikroskop!
		var mx: float = -1.15
		var mz: float = -2.42
		add_box(parent, Vector3(0.36, 0.07, 0.40), Vector3(mx, 1.05, mz), Color("#2d3c4a"), Vector3.ZERO, 0.007)
		add_capsule(parent, 0.045, 0.42, Vector3(mx, 1.26, mz - 0.12), Color("#e5eaee"), Vector3(-16.0, 0.0, 0.0), 0.007)
		add_box(parent, Vector3(0.24, 0.03, 0.24), Vector3(mx, 1.22, mz + 0.02), Color("#222b33"), Vector3.ZERO, 0.005)
		add_cyl(parent, 0.026, 0.032, 0.20, Vector3(mx - 0.04, 1.48, mz + 0.02), Color("#2d3c4a"), Vector3(28.0, 0.0, 0.0), 0.005)
		add_cyl(parent, 0.026, 0.032, 0.20, Vector3(mx + 0.04, 1.48, mz + 0.02), Color("#2d3c4a"), Vector3(28.0, 0.0, 0.0), 0.005)

		# Ahşap Standda Parlayan Cam Deney Tüpleri & Erlenmeyer Balonu + Santrifüj!
		add_box(parent, Vector3(0.72, 0.14, 0.18), Vector3(0.25, 1.09, -2.42), Color("#8c5e3b"), Vector3.ZERO, 0.006, tex_wood)
		var tube_cols: Array[Color] = [Color("#e74c3c"), Color("#2ecc71"), Color("#3498db"), Color("#f1c40f")]
		for ti: int in range(4):
			var tx: float = 0.03 + float(ti) * 0.15
			add_cyl(parent, 0.032, 0.032, 0.28, Vector3(tx, 1.22, -2.42), tube_cols[ti], Vector3.ZERO, 0.004, 0.0, 0.35)
		# Cam Erlenmeyer Balonu
		var flask_m: CylinderMesh = CylinderMesh.new()
		flask_m.top_radius = 0.04
		flask_m.bottom_radius = 0.16
		flask_m.height = 0.30
		add_mesh(parent, flask_m, get_glass_mat(Color(0.45, 0.85, 0.78, 0.65)), Vector3(-3.32, 1.18, -0.65))
		# Kubbeli Santrifüj Cihazı
		add_box(parent, Vector3(0.68, 0.38, 0.58), Vector3(1.55, 1.21, -2.45), Color("#eaeded"), Vector3.ZERO, 0.008)
		add_sphere(parent, 0.24, Vector3(1.55, 1.40, -2.45), Color("#85c1e9"), Vector3(1.1, 0.45, 1.0), 0.006)

	elif room_id == "ultrasound":
		# Konforlu Baş Yastıklı Muayene Sedyesi
		add_blob_shadow(parent, 1.25, 0.75, Vector3(0.55, 0.01, -1.15))
		add_box(parent, Vector3(2.2, 0.62, 1.18), Vector3(0.55, 0.31, -1.15), Color("#78553a"), Vector3.ZERO, 0.010, tex_wood)
		add_capsule(parent, 0.14, 2.28, Vector3(0.55, 0.68, -1.15), Color("#efe6d5"), Vector3(0.0, 0.0, 90.0), 0.009, Vector3(1.0, 1.0, 4.0))
		add_capsule(parent, 0.12, 0.76, Vector3(-0.32, 0.80, -1.15), Color("#94b582"), Vector3(90.0, 0.0, 0.0), 0.007)

		# Detaylı Tekerlekli 3D Ultrason Cihazı + Gerçek Tarama Ekranı Dokusu!
		add_blob_shadow(parent, 0.55, 0.55, Vector3(-1.35, 0.01, -1.30))
		add_box(parent, Vector3(0.74, 0.98, 0.68), Vector3(-1.35, 0.54, -1.30), Color("#e3e8ec"), Vector3.ZERO, 0.009)
		add_box(parent, Vector3(0.82, 0.06, 0.42), Vector3(-1.35, 1.05, -0.95), Color("#cfd6dc"), Vector3(12.0, 0.0, 0.0), 0.006)
		add_box(parent, Vector3(0.76, 0.56, 0.08), Vector3(-1.35, 1.44, -1.30), Color("#2c3844"), Vector3(0.0, 14.0, 0.0), 0.008)
		var scr_bm: BoxMesh = BoxMesh.new()
		scr_bm.size = Vector3(0.64, 0.44, 0.02)
		add_mesh(parent, scr_bm, get_toon_mat(Color.WHITE, 0.0, tex_us_screen, Vector2.ONE, 0.3, 0.0, 0.65), Vector3(-1.34, 1.44, -1.25), Vector3(0.0, 14.0, 0.0))

		if waiting_pet_label != "":
			build_patient_pet_3d(parent, waiting_pet_label, Vector3(0.55, 0.80, -1.15), false)
		_build_potted_olive_tree(parent, Vector3(-3.45, 0.0, -2.35))

	elif room_id == "ward":
		# YATAR HASTA ODASI — 3 Lüks Ahşap & Zeytin Yeşili Bakım Yatağı, Korkuluklar, Mama Kapları ve Şeffaf Serumlar!
		var bed_xs: Array[float] = [-2.35, 0.0, 2.35]
		var bowl_cols: Array[Color] = [Color("#d9534f"), Color("#5bc0de"), Color("#5cb85c")]
		for i: int in range(3):
			var bx: float = bed_xs[i]
			add_blob_shadow(parent, 1.08, 0.88, Vector3(bx, 0.01, -1.05))
			# Ahşap Yatak Gövdesi + Köşe Direkleri
			add_box(parent, Vector3(1.84, 0.36, 1.44), Vector3(bx, 0.18, -1.05), Color("#7a5538"), Vector3.ZERO, 0.009, tex_wood)
			add_box(parent, Vector3(1.68, 0.16, 1.28), Vector3(bx, 0.44, -1.05), Color("#faf2e3"), Vector3.ZERO, 0.007)
			# Zeytin Yeşili Yan Bölmeler + Yuvarlak Ahşap Topuzlu Köşe Direkleri
			add_box(parent, Vector3(0.10, 0.78, 1.44), Vector3(bx - 0.88, 0.46, -1.05), Color("#637543"), Vector3.ZERO, 0.008, tex_wood)
			add_box(parent, Vector3(0.10, 0.78, 1.44), Vector3(bx + 0.88, 0.46, -1.05), Color("#637543"), Vector3.ZERO, 0.008, tex_wood)
			add_sphere(parent, 0.08, Vector3(bx - 0.88, 0.90, -0.36), Color("#8c5e3b"), Vector3.ONE, 0.006)
			add_sphere(parent, 0.08, Vector3(bx + 0.88, 0.90, -0.36), Color("#8c5e3b"), Vector3.ONE, 0.006)
			# Kabarık Yastık
			add_capsule(parent, 0.11, 0.78, Vector3(bx, 0.56, -1.42), Color("#cf5c4c"), Vector3(0.0, 0.0, 90.0), 0.007)
			# Önünde Sevimli Mama Kabı!
			add_cyl(parent, 0.11, 0.14, 0.08, Vector3(bx - 0.55, 0.04, -0.15), bowl_cols[i], Vector3.ZERO, 0.006)
			add_sphere(parent, 0.08, Vector3(bx - 0.55, 0.07, -0.15), Color("#8c5830"), Vector3(1.0, 0.4, 1.0), 0.0)
			# Tekerlekli Krom Serum Askısı ve Şeffaf Serum Torbası
			add_cyl(parent, 0.18, 0.18, 0.04, Vector3(bx + 0.82, 0.02, -0.22), Color("#7f8c8d"), Vector3.ZERO, 0.005, 0.6)
			add_cyl(parent, 0.022, 0.026, 1.65, Vector3(bx + 0.82, 0.85, -0.22), Color("#bdc3c7"), Vector3.ZERO, 0.005, 0.7)
			var iv_m: CapsuleMesh = CapsuleMesh.new()
			iv_m.radius = 0.075
			iv_m.height = 0.26
			add_mesh(parent, iv_m, get_glass_mat(Color(0.58, 0.85, 0.96, 0.72)), Vector3(bx + 0.74, 1.50, -0.22))

func _build_potted_olive_tree(parent: Node3D, pos: Vector3) -> void:
	add_blob_shadow(parent, 0.42, 0.42, pos + Vector3(0.0, 0.01, 0.0))
	add_cyl(parent, 0.28, 0.20, 0.48, pos + Vector3(0.0, 0.24, 0.0), Color("#b86339"), Vector3.ZERO, 0.008)
	add_torus(parent, 0.22, 0.29, pos + Vector3(0.0, 0.47, 0.0), Color("#c76f42"))
	add_cyl(parent, 0.045, 0.065, 0.62, pos + Vector3(0.0, 0.72, 0.0), Color("#6e4b30"), Vector3(4.0, 0.0, -5.0), 0.006)
	add_sphere(parent, 0.36, pos + Vector3(0.0, 1.15, 0.0), Color("#5c7d3e"), Vector3(1.1, 0.95, 1.1), 0.009)
	add_sphere(parent, 0.26, pos + Vector3(-0.22, 1.02, 0.14), Color("#6b8e49"), Vector3.ONE, 0.008)
	add_sphere(parent, 0.25, pos + Vector3(0.22, 1.06, -0.10), Color("#4e6e33"), Vector3.ONE, 0.008)
