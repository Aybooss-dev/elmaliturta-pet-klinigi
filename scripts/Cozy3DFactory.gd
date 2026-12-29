extends RefCounted
class_name Cozy3DFactory

const Fit=preload("res://scripts/FittedClothes.gd")

# ==============================================================================
# %100 SIFIR IŞIK PATLAMALI (ZERO-BLOWOUT) WEBGL2 / MOBİL / MASAÜSTÜ UYUMLU
# HİKAYE KİTABI DİORAMA 3D SHADER & CANLI ODA MODELLEME FABRİKASI
# ==============================================================================
# Not: Godot WebGL2 (gl_compatibility) sürücüsünde çoklu ışık + sRGB birleşimi
# beyaz patlama (#FFFFFF clipping) yaptığı için, tüm 3D ışıklandırmayı sahne
# ışıklarından bağımsız olarak doğrudan shader içinde kontrollü Half-Lambert +
# Sıcak Yarımküre (Sky/Ground Hemisphere) + Zemin AO + Yumuşak Tavan Kırpma
# (Soft Roll-off <= 0.95) ile hesaplıyoruz! Her cihazda birebir aynı görünür!

var _diorama_shader: Shader
var _outline_shader: Shader
var _mat_cache: Dictionary = {}

var tex_wood: ImageTexture
var tex_plank_floor: ImageTexture
var tex_rug: ImageTexture
var tex_us_screen: ImageTexture
var tex_soft_shadow: ImageTexture
var tex_sun_patch: ImageTexture
var _rbox_cache: Dictionary = {}
var _shadow_mat: StandardMaterial3D
var _sun_mat: StandardMaterial3D
var _tile_textures: Dictionary = {}

func _init() -> void:
	_init_shaders()
	_init_procedural_textures()

func _init_shaders() -> void:
	_outline_shader = Shader.new()
	_outline_shader.code = """
shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

uniform vec4 outline_color : source_color = vec4(0.22, 0.13, 0.09, 1.0);
uniform float outline_width : hint_range(0.0, 0.05) = 0.012;

void vertex() {
	VERTEX += NORMAL * outline_width;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
"""

	_diorama_shader = Shader.new()
	_diorama_shader.code = """
shader_type spatial;
render_mode unshaded, depth_draw_opaque, cull_back;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_tex : source_color, hint_default_white;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float metallic_val : hint_range(0.0, 1.0) = 0.0;
uniform float emit_strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 v_world_normal;
varying vec3 v_world_pos;

void vertex() {
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = albedo_color.rgb * texture(albedo_tex, UV * uv_scale).rgb;
	vec3 n = normalize(v_world_normal);

	// Sabit sıcak Akdeniz pencere güneşi yönü (Asla patlamaz!)
	vec3 sun_dir = normalize(vec3(-0.42, 0.78, 0.46));
	float ndotl = dot(n, sun_dir);

	// Yumuşak 3-bantlı hikaye kitabı cel-gölgeleme (Half-Lambert + yumuşak basamak)
	float half_lambert = ndotl * 0.5 + 0.5;
	float toon_band = smoothstep(0.30, 0.46, half_lambert) * 0.52 + smoothstep(0.62, 0.78, half_lambert) * 0.48;

	// Gölgede kalan yüzeyler beyazlaşmak yerine doygun sıcak kakao/lavanta gölge alır!
	vec3 shadow_tint = vec3(0.64, 0.55, 0.52);
	vec3 lit_tint = vec3(1.03, 0.99, 0.94);
	vec3 light_col = mix(shadow_tint, lit_tint, toon_band);

	// Gökyüzü - Zemin yarımküre derinliği + Zemin yakınlığı Ambient Occlusion (AO)
	float hemi = clamp(n.y * 0.5 + 0.5, 0.0, 1.0);
	light_col *= mix(0.88, 1.04, hemi);
	float floor_ao = mix(0.86, 1.0, clamp(v_world_pos.y / 0.55, 0.0, 1.0));

	// Pencere tarafından hafif sıcak atmosfer geçişi
	float window_glow = mix(1.04, 0.93, clamp((v_world_pos.x + 4.0) / 8.2, 0.0, 1.0));

	vec3 final_rgb = base * light_col * floor_ao * window_glow;

	// Sıcak kenar ışığı (rim) + zeminden yansıyan sıcak bounce: modeller arka plandan net ayrılır!
	vec3 cam_dir = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - v_world_pos);
	float rim = pow(1.0 - clamp(dot(n, cam_dir), 0.0, 1.0), 2.6);
	final_rgb += rim * vec3(1.0, 0.88, 0.70) * 0.14 * (1.0 - emit_strength);
	float bounce = clamp(1.0 - n.y, 0.0, 1.0) * clamp(1.0 - v_world_pos.y / 1.4, 0.0, 1.0);
	final_rgb += bounce * vec3(0.10, 0.06, 0.02) * (1.0 - emit_strength);

	// Metalik yüzeyler için kontrollü parlak yansıma (krom ayaklar, stetoskop vb.)
	if (metallic_val > 0.1) {
		vec3 view_dir = normalize((INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz - v_world_pos);
		vec3 half_v = normalize(sun_dir + view_dir);
		float spec = pow(max(dot(n, half_v), 0.0), 20.0) * metallic_val * 0.28;
		final_rgb += vec3(spec);
	}

	// Kendi ışığı olan ekran/lamba yüzeyleri
	final_rgb = mix(final_rgb, base * 1.06, clamp(emit_strength, 0.0, 1.0));

	// KESİN PARLAKLIK KORUMASI: WebGL2 ve Telefon ekranlarında #FFFFFF patlamasını %100 engeller!
	ALBEDO = clamp(final_rgb, vec3(0.03), vec3(0.95));
}
"""

func _init_procedural_textures() -> void:
	# 1. Zengin Ceviz / Meşe Ahşap Damar Dokusu (64x64)
	var img_w: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var wave: float = sin(float(y) * 0.52 + sin(float(x) * 0.16) * 2.4) * 0.5 + 0.5
			var seam: float = 0.84 if (y % 16 == 0) else 1.0
			var v: float = lerpf(0.86, 1.05, wave) * seam
			img_w.set_pixel(x, y, Color(v, v * 0.96, v * 0.91, 1.0))
	tex_wood = ImageTexture.create_from_image(img_w)

	# 2. Yatar Hasta Odası İçin Sıcak Bal Parke Zemin Dokusu (128x128)
	var img_p: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		for x: int in range(128):
			var row: int = y / 32
			var x_shift: int = (x + (row % 2) * 64) % 128
			var border: bool = (y % 32 < 2) or (x_shift < 2)
			if border:
				img_p.set_pixel(x, y, Color("#8a5d3b"))
			else:
				var grain: float = sin(float(x) * 0.25 + float(row) * 2.1) * 0.04
				var base_p: Color = Color("#cfa06e") if (row % 2 == 0) else Color("#c49360")
				img_p.set_pixel(x, y, base_p.lightened(grain))
	tex_plank_floor = ImageTexture.create_from_image(img_p)

	# 3. Canlı Akdeniz Kilim Dokusu (64x64 — Neon patlama yapmayan tok bordo & altın)
	var img_r: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var bx: int = mini(x, 63 - x)
			var by: int = mini(y, 63 - y)
			var border: int = mini(bx, by)
			var c: Color = Color("#962d28")
			if border < 4:
				c = Color("#d4a359")
			elif border >= 6 and border <= 8:
				c = Color("#ead3a8")
			elif abs(x - 32) + abs(y - 32) < 13:
				c = Color("#d9a75c") if (abs(x - 32) + abs(y - 32)) > 7 else Color("#4e6b38")
			img_r.set_pixel(x, y, c)
	tex_rug = ImageTexture.create_from_image(img_r)

	# 4. Ultrason Ekranı Tarama Konisi Dokusu
	var img_u: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var dx: float = float(x - 32)
			var dy: float = float(y - 10)
			var dist: float = sqrt(dx * dx + dy * dy)
			var ang: float = absf(atan2(dx, maxf(dy, 0.1)))
			if dist > 8.0 and dist < 48.0 and ang < 0.62:
				var scan: float = 0.38 + 0.36 * sin(dist * 0.7) * cos(dx * 0.3)
				img_u.set_pixel(x, y, Color(scan * 0.65, scan * 0.90, scan, 1.0))
			else:
				img_u.set_pixel(x, y, Color("#15242e"))
	tex_us_screen = ImageTexture.create_from_image(img_u)
	_init_soft_textures()

func get_room_tile_tex(c1: Color, c2: Color, grout: Color) -> ImageTexture:
	grout = c1.lerp(grout, 0.42)
	var key: String = c1.to_html() + "_" + c2.to_html()
	if _tile_textures.has(key):
		return _tile_textures[key] as ImageTexture
	var img_t: Image = Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y: int in range(128):
		for x: int in range(128):
			var gx: int = x % 64
			var gy: int = y % 64
			if gx < 3 or gx > 61 or gy < 3 or gy > 61:
				img_t.set_pixel(x, y, grout)
			else:
				var checker: bool = ((x / 64) + (y / 64)) % 2 == 0
				img_t.set_pixel(x, y, c1 if checker else c2)
	var tex: ImageTexture = ImageTexture.create_from_image(img_t)
	_tile_textures[key] = tex
	return tex

func get_toon_mat(col: Color, outline_w: float = 0.011, tex: Texture2D = null, uv_sc: Vector2 = Vector2.ONE, _rough: float = 0.75, metal: float = 0.0, emit_e: float = 0.0) -> ShaderMaterial:
	var key: String = "%s_%.3f_%s_%s_%.2f_%.2f" % [col.to_html(), outline_w, str(tex), str(uv_sc), metal, emit_e]
	if _mat_cache.has(key):
		return _mat_cache[key] as ShaderMaterial

	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = _diorama_shader
	mat.set_shader_parameter("albedo_color", col)
	mat.set_shader_parameter("uv_scale", uv_sc)
	mat.set_shader_parameter("metallic_val", metal)
	mat.set_shader_parameter("emit_strength", emit_e)
	if tex != null:
		mat.set_shader_parameter("albedo_tex", tex)

	if outline_w > 0.0005:
		var out_mat: ShaderMaterial = ShaderMaterial.new()
		out_mat.shader = _outline_shader
		out_mat.set_shader_parameter("outline_color", Color("#331e12"))
		out_mat.set_shader_parameter("outline_width", outline_w)
		mat.next_pass = out_mat

	_mat_cache[key] = mat
	return mat

func get_glass_mat(col: Color) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = col
	return m

func add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func add_box(parent: Node3D, sz: Vector3, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.010, tex: Texture2D = null, uv_sc: Vector2 = Vector2.ONE, emit_e: float = 0.0, bevel: float = -1.0) -> MeshInstance3D:
	var mat: ShaderMaterial = get_toon_mat(col, outline_w, tex, uv_sc, 0.75, 0.0, emit_e)
	var mn: float = minf(sz.x, minf(sz.y, sz.z))
	var mx: float = maxf(sz.x, maxf(sz.y, sz.z))
	var r: float = bevel
	if r < 0.0:
		r = 0.0 if mx > 2.6 else clampf(mn * 0.28, 0.0, 0.055)
	var mesh: Mesh
	if r > 0.004:
		mesh = get_rounded_box_mesh(sz, minf(r, mn * 0.48))
	else:
		var bm: BoxMesh = BoxMesh.new()
		bm.size = sz
		mesh = bm
	return add_mesh(parent, mesh, mat, pos, rot_deg)

func add_capsule(parent: Node3D, r: float, h: float, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.010, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var cm: CapsuleMesh = CapsuleMesh.new()
	cm.radius = r
	cm.height = maxf(h, r * 2.02)
	cm.radial_segments = 20
	cm.rings = 8
	var mat: ShaderMaterial = get_toon_mat(col, outline_w)
	return add_mesh(parent, cm, mat, pos, rot_deg, sc)

func add_cyl(parent: Node3D, top_r: float, bot_r: float, h: float, pos: Vector3, col: Color, rot_deg: Vector3 = Vector3.ZERO, outline_w: float = 0.009, metal: float = 0.0, emit_e: float = 0.0) -> MeshInstance3D:
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 22
	var mat: ShaderMaterial = get_toon_mat(col, outline_w, null, Vector2.ONE, 0.40, metal, emit_e)
	return add_mesh(parent, cm, mat, pos, rot_deg)

func add_sphere(parent: Node3D, r: float, pos: Vector3, col: Color, sc: Vector3 = Vector3.ONE, outline_w: float = 0.009, emit_e: float = 0.0) -> MeshInstance3D:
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
	var mat: ShaderMaterial = get_toon_mat(col, 0.006, null, Vector2.ONE, 0.35, metal)
	return add_mesh(parent, tm, mat, pos, rot_deg)

func add_blob_shadow(parent: Node3D, rx: float, rz: float, pos: Vector3 = Vector3(0.0, 0.014, 0.0)) -> MeshInstance3D:
	if _shadow_mat == null:
		_shadow_mat = StandardMaterial3D.new()
		_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_shadow_mat.albedo_texture = tex_soft_shadow
	var qm: PlaneMesh = PlaneMesh.new()
	qm.size = Vector2(2.0, 2.0)
	return add_mesh(parent, qm, _shadow_mat, pos, Vector3.ZERO, Vector3(rx * 1.18, 1.0, rz * 1.18))

# ==============================================================================
# HER ODAYA ÖZGÜ RENK TEMALI MİMARİ VE CANLI 3D MOBİLYALAR
# ==============================================================================
func build_themed_room(parent: Node3D, room_id: String, waiting_pet_label: String) -> void:
	# Her odanın kendine özgü duvar, lambri ve zemin karakteri!
	var wall_col: Color = Color("#eadbc4")
	var wainscot_col: Color = Color("#93a372")
	var floor_tex: Texture2D = get_room_tile_tex(Color("#e6d2b5"), Color("#d4ba96"), Color("#b39672"))

	if room_id == "exam":
		wall_col = Color("#e7efe4")
		wainscot_col = Color("#769c78")
		floor_tex = get_room_tile_tex(Color("#e2ece0"), Color("#cadbc8"), Color("#9eb59c"))
	elif room_id == "lab":
		wall_col = Color("#e3edf0")
		wainscot_col = Color("#5d8c96")
		floor_tex = get_room_tile_tex(Color("#dde9ed"), Color("#c3d7de"), Color("#95b1ba"))
	elif room_id == "ultrasound":
		wall_col = Color("#e8e4f0")
		wainscot_col = Color("#787199")
		floor_tex = get_room_tile_tex(Color("#e3dfec"), Color("#cbc4db"), Color("#9d95b3"))
	elif room_id == "ward":
		wall_col = Color("#f0e0cc")
		wainscot_col = Color("#b8865c")
		floor_tex = tex_plank_floor

	# 1. Zemin (Tavan kirişi zebra gölgeleri kaldırıldı, pürüzsüz ve canlı!)
	var floor_bm: BoxMesh = BoxMesh.new()
	floor_bm.size = Vector3(8.6, 0.12, 6.6)
	add_mesh(parent, floor_bm, get_toon_mat(Color.WHITE, 0.0, floor_tex, Vector2(4.5, 3.5)), Vector3(0.0, -0.06, 0.0))

	# 2. Yüksek Duvarlar (4.8m — Kamera açısından asla üstten boş gökyüzü taşmaz!) + Renkli Lambri
	add_box(parent, Vector3(8.8, 4.8, 0.24), Vector3(0.0, 2.4, -3.25), wall_col, Vector3.ZERO, 0.0)
	add_box(parent, Vector3(8.6, 1.12, 0.06), Vector3(0.0, 0.56, -3.11), wainscot_col, Vector3.ZERO, 0.0, tex_wood, Vector2(6.0, 1.0))
	add_box(parent, Vector3(8.6, 0.09, 0.10), Vector3(0.0, 1.13, -3.09), Color("#6e492d"), Vector3.ZERO, 0.006, tex_wood)

	add_box(parent, Vector3(0.24, 4.8, 6.8), Vector3(-4.25, 2.4, 0.0), wall_col.darkened(0.04), Vector3.ZERO, 0.0)
	add_box(parent, Vector3(0.06, 1.12, 6.6), Vector3(-4.11, 0.56, 0.0), wainscot_col.darkened(0.04), Vector3.ZERO, 0.0, tex_wood, Vector2(5.0, 1.0))
	add_box(parent, Vector3(0.10, 0.09, 6.6), Vector3(-4.09, 1.13, 0.0), Color("#6e492d"), Vector3.ZERO, 0.006, tex_wood)

	add_box(parent, Vector3(0.24, 4.8, 6.8), Vector3(4.25, 2.4, 0.0), wall_col.darkened(0.07), Vector3.ZERO, 0.0)
	add_box(parent, Vector3(0.06, 1.12, 6.6), Vector3(4.11, 0.56, 0.0), wainscot_col.darkened(0.07), Vector3.ZERO, 0.0, tex_wood, Vector2(5.0, 1.0))
	add_box(parent, Vector3(0.10, 0.09, 6.6), Vector3(4.09, 1.13, 0.0), Color("#6e492d"), Vector3.ZERO, 0.006, tex_wood)

	# Sol Duvarda Canlı Sahil Penceresi + Begonviller
	add_box(parent, Vector3(0.12, 1.55, 1.85), Vector3(-4.08, 2.08, -0.35), Color("#586e3b"), Vector3.ZERO, 0.009, tex_wood)
	add_box(parent, Vector3(0.06, 1.32, 1.62), Vector3(-4.05, 2.08, -0.35), Color("#8ecae6"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.65)
	add_box(parent, Vector3(0.14, 1.38, 0.07), Vector3(-4.03, 2.08, -0.35), Color("#586e3b"), Vector3.ZERO, 0.006)
	add_box(parent, Vector3(0.14, 0.07, 1.68), Vector3(-4.03, 2.08, -0.35), Color("#586e3b"), Vector3.ZERO, 0.006)
	add_box(parent, Vector3(0.24, 0.11, 2.06), Vector3(-4.00, 1.28, -0.35), Color("#784f30"), Vector3.ZERO, 0.008, tex_wood)
	for bz_i: int in range(5):
		var bz: float = -1.05 + float(bz_i) * 0.36
		var by: float = 2.82 - absf(float(bz_i - 2)) * 0.08
		add_sphere(parent, 0.16, Vector3(-3.98, by, bz), Color("#d93b68") if bz_i % 2 == 0 else Color("#eb5e87"), Vector3(0.8, 1.0, 1.1), 0.008)
		add_sphere(parent, 0.11, Vector3(-3.99, by + 0.11, bz + 0.12), Color("#4c7830"), Vector3(0.7, 0.8, 1.2), 0.006)

	# Sağ Arka Köşede Panelli Zeytin Yeşili Klinik Kapısı
	add_box(parent, Vector3(1.18, 2.38, 0.10), Vector3(3.22, 1.19, -3.08), Color("#6b4629"), Vector3.ZERO, 0.009, tex_wood)
	add_box(parent, Vector3(1.02, 2.24, 0.12), Vector3(3.22, 1.12, -3.06), Color("#59703b"), Vector3.ZERO, 0.009, tex_wood)
	add_box(parent, Vector3(0.72, 0.76, 0.15), Vector3(3.22, 1.62, -3.05), Color("#9ed0e0"), Vector3.ZERO, 0.005, null, Vector2.ONE, 0.45)
	add_sphere(parent, 0.06, Vector3(2.82, 1.06, -2.96), Color("#e6b43c"), Vector3.ONE, 0.006)

	# Pencere Güneş Parçacıkları
	var dust_vfx: CPUParticles3D = CPUParticles3D.new()
	dust_vfx.position = Vector3(-2.3, 2.0, -0.3)
	dust_vfx.amount = 14
	dust_vfx.lifetime = 4.5
	var pm: SphereMesh = SphereMesh.new()
	pm.radius = 0.026
	pm.height = 0.052
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.92, 0.65, 0.48)
	pm.material = pmat
	dust_vfx.mesh = pm
	dust_vfx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust_vfx.emission_box_extents = Vector3(1.2, 0.7, 1.1)
	dust_vfx.gravity = Vector3(0.03, -0.02, 0.01)
	parent.add_child(dust_vfx)

	# ODA ÖZEL MOBİLYALARI
	_populate_room_props(parent, room_id, waiting_pet_label)
	_add_room_extras(parent, room_id)

func _populate_room_props(parent: Node3D, room_id: String, waiting_pet_label: String) -> void:
	if room_id == "reception":
		_build_framed_picture(parent, Vector3(-2.5, 2.22, -3.08), Color("#d45d3b"))
		_build_wall_bookshelf(parent, Vector3(-0.6, 2.15, -2.96))
		_build_framed_picture(parent, Vector3(1.4, 2.22, -3.08), Color("#528540"))

		# Dokulu Bordo Kilim
		var rug_bm: BoxMesh = BoxMesh.new()
		rug_bm.size = Vector3(3.0, 0.025, 1.9)
		add_mesh(parent, rug_bm, get_toon_mat(Color.WHITE, 0.006, tex_rug), Vector3(0.05, 0.015, 1.15))

		# Panelli Zeytin Yeşili Resepsiyon Bankosu + Masa Lambası + Bilgisayar + Kırmızı Elma!
		add_blob_shadow(parent, 1.60, 0.62, Vector3(-1.45, 0.012, -1.25))
		add_box(parent, Vector3(2.85, 1.04, 0.90), Vector3(-1.45, 0.52, -1.25), Color("#5b7339"), Vector3.ZERO, 0.011, tex_wood, Vector2(2.0, 1.0), 0.0, 0.045)
		for px: float in [-2.32, -1.45, -0.58]:
			add_box(parent, Vector3(0.68, 0.72, 0.06), Vector3(px, 0.52, -0.79), Color("#495e2c"), Vector3.ZERO, 0.007)
		add_box(parent, Vector3(3.05, 0.11, 1.06), Vector3(-1.45, 1.08, -1.25), Color("#c99b68"), Vector3.ZERO, 0.010, tex_wood, Vector2.ONE, 0.0, 0.04)
		# Monitör + Masa Lambası + Elma + Defter
		add_box(parent, Vector3(0.78, 0.50, 0.07), Vector3(-1.25, 1.44, -1.15), Color("#2c353d"), Vector3(-6.0, 0.0, 0.0), 0.008)
		add_box(parent, Vector3(0.68, 0.40, 0.08), Vector3(-1.25, 1.44, -1.16), Color("#6ec1db"), Vector3(-6.0, 0.0, 0.0), 0.0, null, Vector2.ONE, 0.7)
		add_cyl(parent, 0.05, 0.15, 0.18, Vector3(-1.25, 1.18, -1.15), Color("#2c353d"), Vector3.ZERO, 0.006)
		# Sıcak Sarı Masa Lambası
		add_cyl(parent, 0.04, 0.12, 0.28, Vector3(-2.58, 1.26, -1.25), Color("#b8862d"), Vector3.ZERO, 0.006, 0.5)
		add_cyl(parent, 0.10, 0.20, 0.22, Vector3(-2.58, 1.48, -1.25), Color("#f5cd61"), Vector3.ZERO, 0.008, 0.0, 0.75)
		# Kırmızı Elma & Hasta Defteri
		add_sphere(parent, 0.11, Vector3(-2.05, 1.23, -1.02), Color("#cc291f"), Vector3(1.06, 0.96, 1.06), 0.008)
		add_sphere(parent, 0.042, Vector3(-2.01, 1.33, -1.02), Color("#4e852c"), Vector3(1.5, 0.5, 0.8), 0.004)
		add_box(parent, Vector3(0.40, 0.06, 0.50), Vector3(-0.42, 1.15, -1.12), Color("#9c2d25"), Vector3(0.0, 14.0, 0.0), 0.007)

		# Canlı Bordo-Mercan Bekleme Kanepesi + Yastıklar
		add_blob_shadow(parent, 1.38, 0.65, Vector3(1.85, 0.012, -1.85))
		add_box(parent, Vector3(2.24, 0.36, 0.94), Vector3(1.85, 0.24, -1.85), Color("#a8342f"), Vector3.ZERO, 0.011)
		add_capsule(parent, 0.23, 2.26, Vector3(1.85, 0.74, -2.20), Color("#942925"), Vector3(0.0, 0.0, 90.0), 0.011)
		add_capsule(parent, 0.17, 0.96, Vector3(0.74, 0.49, -1.85), Color("#85231f"), Vector3(90.0, 0.0, 0.0), 0.010)
		add_capsule(parent, 0.17, 0.96, Vector3(2.96, 0.49, -1.85), Color("#85231f"), Vector3(90.0, 0.0, 0.0), 0.010)
		add_capsule(parent, 0.16, 0.44, Vector3(2.55, 0.58, -1.86), Color("#f5e4c6"), Vector3(12.0, -18.0, 15.0), 0.008)
		add_sphere(parent, 0.055, Vector3(2.52, 0.58, -1.73), Color("#cc291f"), Vector3.ONE, 0.004)

		_build_potted_olive_tree(parent, Vector3(-3.42, 0.0, -2.40))

	elif room_id == "exam":
		# Duvarda Işıklı Röntgen Panosu (X-Ray Lightbox) & Camlı İlaç Vitrini!
		add_box(parent, Vector3(1.35, 0.88, 0.08), Vector3(-0.35, 2.22, -3.08), Color("#2d3842"), Vector3.ZERO, 0.009)
		add_box(parent, Vector3(1.18, 0.72, 0.09), Vector3(-0.35, 2.22, -3.07), Color("#7fd1e8"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.75)
		_build_medicine_wall_cabinet(parent, Vector3(-2.35, 2.18, -2.95))
		_build_framed_picture(parent, Vector3(1.55, 2.22, -3.08), Color("#468756"))

		# Çekmeceli & Kulplu Nane-Zeytin Muayene Tezgahı
		add_box(parent, Vector3(4.6, 0.94, 0.86), Vector3(-0.3, 0.47, -2.60), Color("#587846"), Vector3.ZERO, 0.011, tex_wood, Vector2(3.0, 1.0), 0.0, 0.045)
		add_box(parent, Vector3(4.75, 0.09, 0.94), Vector3(-0.3, 0.98, -2.60), Color("#e8dfd0"), Vector3.ZERO, 0.009, null, Vector2.ONE, 0.0, 0.035)
		for dx: float in [-1.95, -0.88, 0.20, 1.28]:
			add_box(parent, Vector3(0.88, 0.36, 0.05), Vector3(dx, 0.66, -2.16), Color("#476337"), Vector3.ZERO, 0.006)
			add_sphere(parent, 0.04, Vector3(dx, 0.66, -2.11), Color("#e6b84c"), Vector3.ONE, 0.004)
		add_torus(parent, 0.08, 0.11, Vector3(1.30, 1.17, -2.65), Color("#cfd8e0"), Vector3(0.0, 90.0, 0.0), 0.7)

		# Hidrolik Muayene Masası + Tekerlekli Tıbbi Alet Arabası + Tartı!
		add_blob_shadow(parent, 1.22, 0.78, Vector3(0.10, 0.012, -0.30))
		add_box(parent, Vector3(1.18, 0.08, 0.74), Vector3(0.10, 0.04, -0.30), Color("#7d8b96"), Vector3.ZERO, 0.008)
		add_cyl(parent, 0.15, 0.19, 0.84, Vector3(0.10, 0.46, -0.30), Color("#bcc7d1"), Vector3.ZERO, 0.009, 0.65)
		add_box(parent, Vector3(2.10, 0.11, 1.18), Vector3(0.10, 0.92, -0.30), Color("#cfd8e0"), Vector3.ZERO, 0.010)
		add_box(parent, Vector3(1.92, 0.07, 1.02), Vector3(0.10, 0.99, -0.30), Color("#6aa36f"), Vector3.ZERO, 0.008)
		# Yan Alet Sehpası ve Makas/Şişeler
		add_box(parent, Vector3(0.66, 0.78, 0.50), Vector3(1.75, 0.42, -0.35), Color("#d5dfe6"), Vector3.ZERO, 0.009)
		add_cyl(parent, 0.05, 0.05, 0.22, Vector3(1.65, 0.92, -0.35), Color("#e05646"), Vector3.ZERO, 0.005)
		add_cyl(parent, 0.05, 0.05, 0.20, Vector3(1.84, 0.91, -0.35), Color("#3b8ec2"), Vector3.ZERO, 0.005)
		# Tavan Cerrahi Lambası (Koyu çerçeveli ki arka duvardan net ayrılsın!)
		add_cyl(parent, 0.045, 0.045, 0.95, Vector3(0.10, 3.25, -0.30), Color("#5c6873"), Vector3.ZERO, 0.007, 0.5)
		add_sphere(parent, 0.38, Vector3(0.10, 2.70, -0.30), Color("#4e6b7c"), Vector3(1.1, 0.45, 1.1), 0.010)
		add_cyl(parent, 0.30, 0.30, 0.05, Vector3(0.10, 2.60, -0.30), Color("#ffe999"), Vector3.ZERO, 0.006, 0.0, 0.80)

		if waiting_pet_label != "":
			build_patient_pet_3d(parent, waiting_pet_label, Vector3(0.10, 1.03, -0.30), false)
		_build_potted_olive_tree(parent, Vector3(-3.42, 0.0, -2.35))

	elif room_id == "lab":
		_build_medicine_wall_cabinet(parent, Vector3(-1.8, 2.20, -2.95))
		_build_medicine_wall_cabinet(parent, Vector3(0.6, 2.20, -2.95))

		# Deniz Mavisi-Yeşil Çekmeceli L-Laboratuvar Tezgahı
		add_box(parent, Vector3(5.2, 0.94, 0.88), Vector3(-0.2, 0.47, -2.55), Color("#497982"), Vector3.ZERO, 0.011, tex_wood, Vector2(3.0, 1.0), 0.0, 0.045)
		add_box(parent, Vector3(5.32, 0.09, 0.96), Vector3(-0.2, 0.98, -2.55), Color("#eae6dc"), Vector3.ZERO, 0.009)
		add_box(parent, Vector3(0.92, 0.94, 2.7), Vector3(-3.35, 0.47, -1.15), Color("#497982"), Vector3.ZERO, 0.011, tex_wood, Vector2(1.0, 2.0), 0.0, 0.045)
		add_box(parent, Vector3(1.00, 0.09, 2.8), Vector3(-3.35, 0.98, -1.15), Color("#eae6dc"), Vector3.ZERO, 0.009)

		# Büyük Çift Okülerli 3D Mikroskop
		var mx: float = -1.25
		var mz: float = -2.40
		add_box(parent, Vector3(0.42, 0.08, 0.44), Vector3(mx, 1.06, mz), Color("#263542"), Vector3.ZERO, 0.008)
		add_capsule(parent, 0.055, 0.48, Vector3(mx, 1.30, mz - 0.12), Color("#d8e0e6"), Vector3(-16.0, 0.0, 0.0), 0.008)
		add_box(parent, Vector3(0.28, 0.04, 0.28), Vector3(mx, 1.24, mz + 0.02), Color("#1d262e"), Vector3.ZERO, 0.006)
		add_cyl(parent, 0.030, 0.036, 0.22, Vector3(mx - 0.05, 1.54, mz + 0.03), Color("#263542"), Vector3(28.0, 0.0, 0.0), 0.006)
		add_cyl(parent, 0.030, 0.036, 0.22, Vector3(mx + 0.05, 1.54, mz + 0.03), Color("#263542"), Vector3(28.0, 0.0, 0.0), 0.006)

		# Renkli Deney Tüpleri + Cam Erlenmeyer Balonları + Dijital Kan Analizörü!
		add_box(parent, Vector3(0.78, 0.15, 0.20), Vector3(0.15, 1.10, -2.40), Color("#8c5832"), Vector3.ZERO, 0.007, tex_wood)
		var tube_cols: Array[Color] = [Color("#e03e36"), Color("#2eb865"), Color("#2b8cd6"), Color("#ebaf1e")]
		for ti: int in range(4):
			var tx: float = -0.09 + float(ti) * 0.16
			add_cyl(parent, 0.036, 0.036, 0.32, Vector3(tx, 1.24, -2.40), tube_cols[ti], Vector3.ZERO, 0.005, 0.0, 0.45)
		var flask_m: CylinderMesh = CylinderMesh.new()
		flask_m.top_radius = 0.05
		flask_m.bottom_radius = 0.18
		flask_m.height = 0.34
		add_mesh(parent, flask_m, get_glass_mat(Color(0.28, 0.80, 0.70, 0.75)), Vector3(-3.32, 1.20, -0.55))
		add_box(parent, Vector3(0.76, 0.46, 0.60), Vector3(1.50, 1.25, -2.44), Color("#cfd9e0"), Vector3.ZERO, 0.009)
		add_box(parent, Vector3(0.36, 0.22, 0.05), Vector3(1.50, 1.30, -2.13), Color("#4ecdc4"), Vector3.ZERO, 0.004, null, Vector2.ONE, 0.7)
		# Laboratuvar Taburesi
		add_cyl(parent, 0.24, 0.24, 0.09, Vector3(-1.25, 0.58, -1.35), Color("#a83832"), Vector3.ZERO, 0.008)
		add_cyl(parent, 0.04, 0.06, 0.54, Vector3(-1.25, 0.29, -1.35), Color("#7f8c96"), Vector3.ZERO, 0.006, 0.6)

	elif room_id == "ultrasound":
		_build_framed_picture(parent, Vector3(-2.2, 2.22, -3.08), Color("#6c5ce7"))
		_build_framed_picture(parent, Vector3(0.8, 2.22, -3.08), Color("#00a896"))

		# Konforlu Mor-Lavanta Minderli Görüntüleme Sedyesi + Paravan
		add_blob_shadow(parent, 1.28, 0.78, Vector3(0.60, 0.012, -1.10))
		add_box(parent, Vector3(2.24, 0.62, 1.20), Vector3(0.60, 0.31, -1.10), Color("#734f34"), Vector3.ZERO, 0.011, tex_wood)
		add_capsule(parent, 0.15, 2.30, Vector3(0.60, 0.69, -1.10), Color("#ded8eb"), Vector3(0.0, 0.0, 90.0), 0.010, Vector3(1.0, 1.0, 4.0))
		add_capsule(parent, 0.13, 0.78, Vector3(-0.28, 0.82, -1.10), Color("#7c70a8"), Vector3(90.0, 0.0, 0.0), 0.008)

		# Modern Tekerlekli 3D Ultrason Cihazı + Canlı Ekran + Jel Şişesi
		add_blob_shadow(parent, 0.58, 0.58, Vector3(-1.35, 0.012, -1.25))
		add_box(parent, Vector3(0.78, 1.00, 0.70), Vector3(-1.35, 0.54, -1.25), Color("#cfd6e0"), Vector3.ZERO, 0.010)
		add_box(parent, Vector3(0.84, 0.07, 0.44), Vector3(-1.35, 1.06, -0.88), Color("#9aa7b8"), Vector3(12.0, 0.0, 0.0), 0.007)
		add_box(parent, Vector3(0.82, 0.60, 0.09), Vector3(-1.35, 1.46, -1.25), Color("#25303d"), Vector3(0.0, 14.0, 0.0), 0.009)
		var scr_bm: BoxMesh = BoxMesh.new()
		scr_bm.size = Vector3(0.68, 0.48, 0.02)
		add_mesh(parent, scr_bm, get_toon_mat(Color.WHITE, 0.0, tex_us_screen, Vector2.ONE, 0.3, 0.0, 0.8), Vector3(-1.34, 1.46, -1.19), Vector3(0.0, 14.0, 0.0))
		add_cyl(parent, 0.045, 0.05, 0.22, Vector3(-1.02, 1.18, -0.92), Color("#38a1db"), Vector3.ZERO, 0.005)

		if waiting_pet_label != "":
			build_patient_pet_3d(parent, waiting_pet_label, Vector3(0.60, 0.81, -1.10), false)
		_build_potted_olive_tree(parent, Vector3(-3.42, 0.0, -2.35))

	elif room_id == "ward":
		# YATAR HASTA ODASI — Sıcak Parke Zemin, 3 Renkli Lüks Bakım Yatağı, Kedi Tırmalama Kulesi!
		var bed_xs: Array[float] = [-2.35, 0.0, 2.35]
		var side_cols: Array[Color] = [Color("#5c7842"), Color("#4d7a8a"), Color("#9c5b40")]
		var bowl_cols: Array[Color] = [Color("#d9483b"), Color("#3b9ad9"), Color("#52a849")]
		for i: int in range(3):
			var bx: float = bed_xs[i]
			add_blob_shadow(parent, 1.10, 0.90, Vector3(bx, 0.012, -1.05))
			add_box(parent, Vector3(1.84, 0.38, 1.46), Vector3(bx, 0.19, -1.05), Color("#784f30"), Vector3.ZERO, 0.010, tex_wood)
			add_box(parent, Vector3(1.68, 0.17, 1.30), Vector3(bx, 0.45, -1.05), Color("#f5ead6"), Vector3.ZERO, 0.008)
			add_box(parent, Vector3(0.11, 0.82, 1.46), Vector3(bx - 0.88, 0.48, -1.05), side_cols[i], Vector3.ZERO, 0.009, tex_wood)
			add_box(parent, Vector3(0.11, 0.82, 1.46), Vector3(bx + 0.88, 0.48, -1.05), side_cols[i], Vector3.ZERO, 0.009, tex_wood)
			add_sphere(parent, 0.085, Vector3(bx - 0.88, 0.93, -0.35), Color("#8c5832"), Vector3.ONE, 0.007)
			add_sphere(parent, 0.085, Vector3(bx + 0.88, 0.93, -0.35), Color("#8c5832"), Vector3.ONE, 0.007)
			add_capsule(parent, 0.12, 0.80, Vector3(bx, 0.57, -1.42), Color("#c94e3e"), Vector3(0.0, 0.0, 90.0), 0.008)
			# Mama Kabı + Oyuncak Top
			add_cyl(parent, 0.12, 0.15, 0.09, Vector3(bx - 0.55, 0.045, -0.14), bowl_cols[i], Vector3.ZERO, 0.007)
			add_sphere(parent, 0.085, Vector3(bx - 0.55, 0.08, -0.14), Color("#7d4c25"), Vector3(1.0, 0.4, 1.0), 0.0)
			# Serum Askısı
			add_cyl(parent, 0.18, 0.18, 0.04, Vector3(bx + 0.82, 0.02, -0.20), Color("#6c7a86"), Vector3.ZERO, 0.006, 0.6)
			add_cyl(parent, 0.024, 0.028, 1.65, Vector3(bx + 0.82, 0.85, -0.20), Color("#aab4bd"), Vector3.ZERO, 0.006, 0.7)
			var iv_m: CapsuleMesh = CapsuleMesh.new()
			iv_m.radius = 0.08
			iv_m.height = 0.28
			add_mesh(parent, iv_m, get_glass_mat(Color(0.38, 0.78, 0.95, 0.78)), Vector3(bx + 0.73, 1.50, -0.20))

		# Sol önde sevimli Kedi Tırmalama Kulesi!
		add_blob_shadow(parent, 0.45, 0.45, Vector3(-3.35, 0.012, 1.35))
		add_cyl(parent, 0.36, 0.38, 0.08, Vector3(-3.35, 0.04, 1.35), Color("#a8463b"), Vector3.ZERO, 0.008)
		add_cyl(parent, 0.09, 0.09, 0.95, Vector3(-3.35, 0.52, 1.35), Color("#c9a66b"), Vector3.ZERO, 0.008, 0.0)
		add_cyl(parent, 0.28, 0.28, 0.08, Vector3(-3.35, 1.02, 1.35), Color("#a8463b"), Vector3.ZERO, 0.008)

func _build_wall_bookshelf(parent: Node3D, pos: Vector3) -> void:
	add_box(parent, Vector3(1.55, 0.08, 0.26), pos, Color("#734c2e"), Vector3.ZERO, 0.008, tex_wood)
	var bcols: Array[Color] = [Color("#c0392b"), Color("#2980b9"), Color("#27ae60"), Color("#d35400"), Color("#8e44ad")]
	for i: int in range(5):
		var bx: float = pos.x - 0.52 + float(i) * 0.22
		add_box(parent, Vector3(0.16, 0.34 + float(i % 2) * 0.06, 0.20), Vector3(bx, pos.y + 0.21, pos.z), bcols[i], Vector3.ZERO, 0.006)

func _build_medicine_wall_cabinet(parent: Node3D, pos: Vector3) -> void:
	add_box(parent, Vector3(1.25, 0.86, 0.26), pos, Color("#55734a"), Vector3.ZERO, 0.009, tex_wood)
	add_box(parent, Vector3(1.08, 0.70, 0.28), pos, Color("#c9e4eb"), Vector3.ZERO, 0.005, null, Vector2.ONE, 0.3)
	add_box(parent, Vector3(0.22, 0.06, 0.30), pos + Vector3(0.0, 0.0, 0.01), Color("#cc2e25"), Vector3.ZERO, 0.003)
	add_box(parent, Vector3(0.06, 0.22, 0.30), pos + Vector3(0.0, 0.0, 0.01), Color("#cc2e25"), Vector3.ZERO, 0.003)

func _build_framed_picture(parent: Node3D, pos: Vector3, accent: Color) -> void:
	add_box(parent, Vector3(0.70, 0.84, 0.06), pos, Color("#734b2d"), Vector3.ZERO, 0.008, tex_wood)
	add_box(parent, Vector3(0.54, 0.68, 0.07), pos, Color("#f5ead6"), Vector3.ZERO, 0.004)
	add_sphere(parent, 0.11, pos + Vector3(0.0, -0.06, 0.04), accent, Vector3(1.1, 0.9, 0.3), 0.004)
	for px: float in [-0.11, -0.038, 0.038, 0.11]:
		add_sphere(parent, 0.040, pos + Vector3(px, 0.09 - absf(px) * 0.3, 0.04), accent, Vector3(1.0, 1.2, 0.3), 0.003)

func _build_potted_olive_tree(parent: Node3D, pos: Vector3) -> void:
	add_blob_shadow(parent, 0.44, 0.44, pos + Vector3(0.0, 0.012, 0.0))
	add_cyl(parent, 0.29, 0.21, 0.50, pos + Vector3(0.0, 0.25, 0.0), Color("#ba5c32"), Vector3.ZERO, 0.009)
	add_torus(parent, 0.23, 0.30, pos + Vector3(0.0, 0.49, 0.0), Color("#cc693b"))
	add_cyl(parent, 0.048, 0.068, 0.64, pos + Vector3(0.0, 0.74, 0.0), Color("#69452a"), Vector3(4.0, 0.0, -5.0), 0.007)
	add_sphere(parent, 0.38, pos + Vector3(0.0, 1.18, 0.0), Color("#4e7832"), Vector3(1.1, 0.95, 1.1), 0.010)
	add_sphere(parent, 0.28, pos + Vector3(-0.23, 1.04, 0.15), Color("#608c3e"), Vector3.ONE, 0.009)
	add_sphere(parent, 0.27, pos + Vector3(0.23, 1.08, -0.11), Color("#3f6626"), Vector3.ONE, 0.009)

# ==============================================================================
# CANLI, DOYGUN RENKLİ VE %15 BÜYÜTÜLMÜŞ 3D KARAKTER & HAYVAN MODELLERİ
# ==============================================================================
func build_detailed_doctor(parent: Node3D, is_female: bool, is_scrubs: bool) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.scale = Vector3(1.14, 1.14, 1.14)
	parent.add_child(root)

	add_blob_shadow(root, 0.40, 0.36)

	var top_col: Color = Color("#597338") if is_female else Color("#962b24")
	var bot_col: Color = Color("#872726") if (is_female and not is_scrubs) else top_col.darkened(0.18)
	if not is_female and not is_scrubs:
		top_col = Color("#a86330")
		bot_col = Color("#3a4f31")

	top_col = GameState.fabric(0,top_col)
	bot_col = GameState.fabric(1,bot_col)
	var custom=GameState.custom_look()
	var fit:Dictionary={}
	if custom:fit=Fit.torso(self,root,GameState.layers,top_col,bot_col,is_female)
	var shoe_entry=Fit.selected(GameState.layers,[3]) if custom else []
	var socks=[]
	var glasses=[]
	if custom:
		for entry in GameState.layers:
			if entry[0] in ["daisy","wine","star","bug","m_star","m_wine"]:socks=entry
			if entry[0] in GameState.Closet.DATA.glasses:glasses=entry
	var worn=[]
	for e in GameState.layers:
		worn.append(e[0])
	if custom:
		if worn.has("belt") or worn.has("m_belt"):add_torus(root,0.23,0.26,Vector3(0,0.60,0),Color("#673a20"))
		for id in ["moth","dog","canvas","doc","m_tan","m_bag","m_pack"]:
			if worn.has(id):
				var side_x=0.34 if id in ["dog","canvas","m_bag","m_pack"] else -0.34
				add_box(root,Vector3(0.24,0.19,0.11),Vector3(side_x,0.53,0.18),Color("#923528") if id in ["doc","dog"] else Color("#63371e"))
				add_sphere(root,0.025,Vector3(side_x,0.55,0.24),Color("#d7a147"),Vector3.ONE,0.002)
	var leg_l_piv: Node3D = Node3D.new()
	leg_l_piv.position = Vector3(-0.12, 0.44, 0.0)
	root.add_child(leg_l_piv)
	if not custom:add_capsule(leg_l_piv, 0.086, 0.42, Vector3(0.0, -0.20, 0.0), bot_col, Vector3.ZERO, 0.009)
	var shoe_col: Color = Color("#e8dec8") if (is_female and is_scrubs) else Color("#332218")
	if GameState.custom_look():shoe_col=GameState.Closet.color(GameState.layers,3,shoe_col)
	if custom:Fit.leg(self,leg_l_piv,fit.lower,shoe_entry,fit.skirted,fit.leg_color,shoe_col,socks)
	else:add_capsule(leg_l_piv, 0.096, 0.26, Vector3(0.0, -0.39, 0.05), shoe_col, Vector3(90.0, 0.0, 0.0), 0.009)

	var leg_r_piv: Node3D = Node3D.new()
	leg_r_piv.position = Vector3(0.12, 0.44, 0.0)
	root.add_child(leg_r_piv)
	if custom:Fit.leg(self,leg_r_piv,fit.lower,shoe_entry,fit.skirted,fit.leg_color,shoe_col,socks)
	else:
		add_capsule(leg_r_piv, 0.086, 0.42, Vector3(0.0, -0.20, 0.0), bot_col, Vector3.ZERO, 0.009)
		add_capsule(leg_r_piv, 0.096, 0.26, Vector3(0.0, -0.39, 0.05), shoe_col, Vector3(90.0, 0.0, 0.0), 0.009)

	if not custom:
		if is_female and not is_scrubs:
			var skirt_pivot=Node3D.new()
			skirt_pivot.position.y=.65
			root.add_child(skirt_pivot)
			fit["skirt"]=skirt_pivot
			add_cyl(skirt_pivot, 0.20, 0.35, 0.22, Vector3(0.0, -0.09, 0.0), GameState.fabric(1,Color("#9e2e32")), Vector3.ZERO, 0.010)
			add_cyl(skirt_pivot, 0.24, 0.39, 0.20, Vector3(0.0, -0.23, 0.0), GameState.fabric(1,Color("#7d2125")), Vector3.ZERO, 0.010)
		else:
			add_torus(root, 0.19, 0.24, Vector3(0.0, 0.52, 0.0), Color("#942a25"))

		add_capsule(root, 0.23, 0.66, Vector3(0.0, 0.76, 0.0), top_col, Vector3.ZERO, 0.011)
		add_sphere(root, 0.044, Vector3(-0.11, 0.84, 0.21), Color("#cc291f"), Vector3(1.0, 1.0, 0.5), 0.005)

	add_torus(root, 0.14, 0.176, Vector3(0.0, 0.99, 0.04), Color("#3f4852"), Vector3(24.0, 0.0, 0.0), 0.5)
	add_cyl(root, 0.040, 0.040, 0.026, Vector3(0.09, 0.82, 0.22), Color("#cfd7e0"), Vector3(90.0, 0.0, 0.0), 0.005, 0.7)

	var arm_l_piv: Node3D = Node3D.new()
	arm_l_piv.position = Vector3(-0.27, 0.94, 0.0)
	root.add_child(arm_l_piv)
	if custom:Fit.arm(self,arm_l_piv,fit.sleeve,-1.0,Fit.tint(fit.sleeve,top_col))
	else:add_capsule(arm_l_piv, 0.070, 0.42, Vector3(-0.03, -0.17, 0.0), top_col, Vector3(0.0, 0.0, 12.0), 0.009)
	add_sphere(arm_l_piv, 0.070, Vector3(-0.07, -0.37, 0.02), Color("#f0c49e"), Vector3.ONE, 0.007)

	var arm_r_piv: Node3D = Node3D.new()
	arm_r_piv.position = Vector3(0.27, 0.94, 0.0)
	root.add_child(arm_r_piv)
	if custom:Fit.arm(self,arm_r_piv,fit.sleeve,1.0,Fit.tint(fit.sleeve,top_col))
	else:add_capsule(arm_r_piv, 0.070, 0.42, Vector3(0.03, -0.17, 0.0), top_col, Vector3(0.0, 0.0, -12.0), 0.009)
	add_sphere(arm_r_piv, 0.070, Vector3(0.07, -0.37, 0.02), Color("#f0c49e"), Vector3.ONE, 0.007)

	var broom: Node3D = Node3D.new()
	broom.position = Vector3(0.08, -0.32, 0.08)
	arm_r_piv.add_child(broom)
	add_cyl(broom, 0.025, 0.025, 1.05, Vector3(0.0, 0.08, 0.0), Color("#784d2c"), Vector3(12.0, 0.0, -8.0), 0.007)
	add_capsule(broom, 0.08, 0.36, Vector3(0.06, -0.44, 0.11), Color("#942d23"), Vector3(0.0, 0.0, 90.0), 0.007)
	add_box(broom, Vector3(0.36, 0.18, 0.14), Vector3(0.06, -0.55, 0.11), Color("#dba842"), Vector3.ZERO, 0.008)
	broom.visible = false

	# Baş — Asla beyaza patlamayan sıcak şeftali ten rengi (#f0c39c)
	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 1.30, 0.0)
	root.add_child(head)

	add_sphere(head, 0.28, Vector3.ZERO, Color("#f0c39c"), Vector3(1.04, 0.98, 1.0), 0.012)
	add_sphere(head, 0.065, Vector3(-0.27, -0.02, 0.0), Color("#e5b38a"), Vector3(0.5, 0.9, 0.8), 0.007)
	add_sphere(head, 0.065, Vector3(0.27, -0.02, 0.0), Color("#e5b38a"), Vector3(0.5, 0.9, 0.8), 0.007)
	add_sphere(head, 0.033, Vector3(0.0, -0.02, 0.275), Color("#de9471"), Vector3.ONE, 0.004)
	add_sphere(head, 0.050, Vector3(-0.15, -0.05, 0.23), Color("#e6786e"), Vector3(1.1, 0.7, 0.4), 0.0)
	add_sphere(head, 0.050, Vector3(0.15, -0.05, 0.23), Color("#e6786e"), Vector3(1.1, 0.7, 0.4), 0.0)
	add_sphere(head, 0.042, Vector3(-0.10, 0.02, 0.255), Color("#21130c"), Vector3(1.0, 1.15, 0.6), 0.0)
	add_sphere(head, 0.042, Vector3(0.10, 0.02, 0.255), Color("#21130c"), Vector3(1.0, 1.15, 0.6), 0.0)
	add_sphere(head, 0.015, Vector3(-0.088, 0.036, 0.278), Color.WHITE, Vector3.ONE, 0.0, 0.9)
	add_sphere(head, 0.015, Vector3(0.112, 0.036, 0.278), Color.WHITE, Vector3.ONE, 0.0, 0.9)
	# Sevimli gülümseme + kaşlar
	add_capsule(head, 0.010, 0.05, Vector3(0.0, -0.092, 0.262), Color("#b5483f"), Vector3(0.0, 0.0, 90.0), 0.0)
	for sm_x: float in [-1.0, 1.0]:
		add_sphere(head, 0.011, Vector3(sm_x * 0.032, -0.080, 0.262), Color("#b5483f"), Vector3.ONE, 0.0)
		add_capsule(head, 0.011, 0.075, Vector3(sm_x * 0.10, 0.092, 0.252), Color("#3b2415"), Vector3(0.0, 0.0, 90.0 + sm_x * 8.0), 0.0)

	var hair_springs:Array[Node3D]=[]
	if is_female:
		var hair_c: Color = Color("#63371e")
		add_sphere(head, 0.295, Vector3(0.0, 0.06, -0.04), hair_c, Vector3(1.06, 0.98, 1.02), 0.011)
		for hx: float in [-0.15, -0.05, 0.05, 0.15]:
			add_capsule(head, 0.055, 0.18, Vector3(hx, 0.15, 0.21), hair_c, Vector3(-20.0, 0.0, hx * 35.0), 0.007)
		for side: float in [-1.0, 1.0]:
			var lock=Node3D.new()
			lock.position=Vector3(side*.20,.03,-.06)
			head.add_child(lock)
			hair_springs.append(lock)
			add_capsule(lock, 0.11, 0.52, Vector3(side * 0.03, -0.17, 0), hair_c, Vector3(8.0, 0.0, -side * 12.0), 0.010)
			add_sphere(lock, 0.13, Vector3(side * 0.06, -0.39, -0.02), hair_c, Vector3.ONE, 0.009)
		add_capsule(head, 0.22, 0.56, Vector3(0.0, -0.18, -0.16), hair_c, Vector3(10.0, 0.0, 0.0), 0.010)

		if custom and not glasses.is_empty():Fit.glasses(self,head,glasses)
		elif not custom:
			add_torus(head, 0.058, 0.075, Vector3(-0.10, 0.02, 0.265), Color("#d99421"), Vector3(90.0, 0.0, 0.0), 0.4)
			add_torus(head, 0.058, 0.075, Vector3(0.10, 0.02, 0.265), Color("#d99421"), Vector3(90.0, 0.0, 0.0), 0.4)
			add_cyl(head, 0.010, 0.010, 0.06, Vector3(0.0, 0.025, 0.27), Color("#d99421"), Vector3(0.0, 0.0, 90.0), 0.003)

		if not is_scrubs and (not custom or worn.has("hat") or worn.has("cap")):
			add_sphere(head, 0.27, Vector3(-0.02, 0.23, -0.02), Color("#94222a"), Vector3(1.12, 0.45, 1.12), 0.011)
			add_capsule(head, 0.022, 0.09, Vector3(-0.03, 0.34, -0.02), Color("#94222a"), Vector3(0.0, 0.0, 20.0), 0.006)
		elif is_scrubs:
			add_capsule(head, 0.065, 0.22, Vector3(-0.24, 0.14, -0.12), Color("#9c242c"), Vector3(0.0, 30.0, 55.0), 0.008)
			add_capsule(head, 0.065, 0.22, Vector3(-0.30, 0.06, -0.12), Color("#9c242c"), Vector3(0.0, 30.0, -35.0), 0.008)
	else:
		if custom and not glasses.is_empty():Fit.glasses(self,head,glasses)
		var dark_hair: Color = Color("#291c15")
		add_sphere(head, 0.29, Vector3(0.0, 0.08, -0.04), dark_hair, Vector3(1.04, 0.94, 1.02), 0.011)
		var curls: Array[Vector3] = [
			Vector3(-0.16, 0.22, 0.12), Vector3(0.0, 0.25, 0.15), Vector3(0.16, 0.21, 0.12),
			Vector3(-0.24, 0.14, 0.02), Vector3(0.24, 0.14, 0.02), Vector3(-0.08, 0.28, -0.02), Vector3(0.10, 0.27, -0.04)
		]
		for cp: Vector3 in curls:
			var curl=Node3D.new()
			curl.position=cp-Vector3(0,.045,0)
			head.add_child(curl)
			hair_springs.append(curl)
			add_sphere(curl, 0.095, Vector3(0,.045,0), dark_hair, Vector3.ONE, 0.008)
		add_torus(head, 0.024, 0.036, Vector3(-0.28, -0.07, 0.02), Color("#d8dfe6"), Vector3(0.0, 90.0, 0.0), 0.8)

	return {
		"root": root,
		"leg_l": leg_l_piv,
		"leg_r": leg_r_piv,
		"arm_l": arm_l_piv,
		"arm_r": arm_r_piv,
		"broom": broom,
		"skirt": fit.get("skirt"),
		"hair": hair_springs
	}

func build_detailed_cat(parent: Node3D) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.scale = Vector3(1.18, 1.18, 1.18)
	parent.add_child(root)

	# Keep the silhouette oval even on devices that lose texture transparency.
	var shadow=SurfaceTool.new()
	shadow.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 32:
		for j in [-1,i,i+1]:
			var a=TAU*j/32.0
			var point=Vector2.ZERO if j<0 else Vector2(cos(a),sin(a))
			shadow.set_uv(Vector2(.5,.5)+point*.5)
			shadow.add_vertex(Vector3(point.x*.378,.014,point.y*.472))
	var shade=get_glass_mat(Color.WHITE)
	shade.cull_mode=BaseMaterial3D.CULL_DISABLED
	shade.albedo_texture=tex_soft_shadow
	add_mesh(root,shadow.commit(),shade,Vector3.ZERO)

	# Sarıya patlamayan sıcak tarçın-karamel tekir kürkü!
	var fur: Color = Color("#c97b38")
	var stripe: Color = Color("#703c18")
	var cream: Color = Color("#edd5b4")

	add_capsule(root, 0.175, 0.56, Vector3(0.0, 0.23, 0.0), fur, Vector3(90.0, 0.0, 0.0), 0.010)
	add_sphere(root, 0.14, Vector3(0.0, 0.21, 0.14), cream, Vector3(0.85, 0.85, 0.7), 0.0)
	for sz: float in [-0.12, -0.02, 0.08]:
		add_torus(root, 0.135, 0.178, Vector3(0.0, 0.24, sz), stripe, Vector3(90.0, 0.0, 0.0))

	var paws: Array[Node3D] = []
	var paw_offsets: Array[Vector3] = [
		Vector3(-0.10, 0.12, 0.16), Vector3(0.10, 0.12, 0.16),
		Vector3(-0.10, 0.12, -0.15), Vector3(0.10, 0.12, -0.15)
	]
	for po: Vector3 in paw_offsets:
		var p_piv: Node3D = Node3D.new()
		p_piv.position = po
		root.add_child(p_piv)
		add_capsule(p_piv, 0.048, 0.16, Vector3(0.0, -0.04, 0.0), fur, Vector3.ZERO, 0.007)
		add_sphere(p_piv, 0.052, Vector3(0.0, -0.10, 0.02), cream, Vector3(1.0, 0.75, 1.2), 0.006)
		paws.append(p_piv)

	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 0.42, 0.25)
	root.add_child(head)

	add_sphere(head, 0.195, Vector3.ZERO, fur, Vector3(1.06, 0.96, 1.0), 0.010)
	add_sphere(head, 0.095, Vector3(0.0, -0.05, 0.14), cream, Vector3(1.15, 0.75, 0.7), 0.0)
	add_sphere(head, 0.028, Vector3(0.0, -0.02, 0.195), Color("#d66565"), Vector3.ONE, 0.004)

	for side: float in [-1.0, 1.0]:
		add_cyl(head, 0.008, 0.084, 0.17, Vector3(side * 0.12, 0.19, -0.01), fur, Vector3(6.0, 0.0, -side * 16.0), 0.008)
		add_cyl(head, 0.004, 0.048, 0.12, Vector3(side * 0.12, 0.18, 0.02), Color("#e38d8d"), Vector3(6.0, 0.0, -side * 16.0), 0.0)
		add_sphere(head, 0.034, Vector3(side * 0.075, 0.02, 0.172), Color("#1f120a"), Vector3.ONE, 0.0)
		add_sphere(head, 0.012, Vector3(side * 0.075 + 0.01, 0.032, 0.192), Color.WHITE, Vector3.ONE, 0.0, 0.9)
		add_cyl(head, 0.004, 0.004, 0.16, Vector3(side * 0.16, -0.03, 0.14), Color("#362013"), Vector3(0.0, 0.0, 82.0 * side), 0.0)
		add_cyl(head, 0.004, 0.004, 0.15, Vector3(side * 0.16, -0.06, 0.14), Color("#362013"), Vector3(0.0, 0.0, 98.0 * side), 0.0)

	var style=GameState.cat_style
	if style==1:
		add_torus(root, 0.115, 0.148, Vector3(0.0, 0.31, 0.21), Color("#46692f"), Vector3(22.0, 0.0, 0.0))
		add_sphere(root, 0.054, Vector3(0.0, 0.24, 0.34), Color("#c9281e"), Vector3(1.05, 0.95, 1.0), 0.006)
		add_sphere(root, 0.024, Vector3(0.02, 0.29, 0.34), Color("#528230"), Vector3(1.4, 0.6, 0.8), 0.003)
	elif style>1:
		var fabric=Color(["ffffff","ae3026","66713b","273654","9c3931","e4a330","70743a"][style])
		if style>=5:
			add_capsule(root,.193,.61,Vector3(0,.25,-.025),fabric,Vector3(90,0,0),.008)
			add_torus(root,.166,.213,Vector3(0,.32,.125),fabric,Vector3(43,0,0))
		add_torus(root,.124,.165,Vector3(0,.305,.218),fabric,Vector3(26,0,0))
		add_sphere(root,.042,Vector3(0,.242,.356),Color("#efba54"),Vector3.ONE,.006)
		if style==4:
			for x in [-.055,.055]:add_sphere(root,.044,Vector3(x,.25,.353),fabric,Vector3(1.25,1,.45),.003)
	var tail_piv: Node3D = Node3D.new()
	tail_piv.position = Vector3(0.0, 0.27, -0.24)
	root.add_child(tail_piv)
	add_capsule(tail_piv, 0.038, 0.26, Vector3(0.0, 0.09, -0.08), fur, Vector3(-42.0, 0.0, 0.0), 0.007)
	add_capsule(tail_piv, 0.036, 0.22, Vector3(0.0, 0.24, -0.15), stripe, Vector3(-12.0, 0.0, 0.0), 0.007)

	return {
		"root": root,
		"tail": tail_piv,
		"paws": paws
	}


# ==============================================================================
# YUVARLATILMIŞ KENARLI KUTU (Bevel) — Mobilyalar artık sert kutu değil, yumuşak oyuncak gibi
# ==============================================================================
func _bevel_stops(hh: float, ii: float, r: float) -> Array[float]:
	var a: Array[float] = [-hh, -(ii + r * 0.71), -(ii + r * 0.29), -ii, ii, ii + r * 0.29, ii + r * 0.71, hh]
	return a

func _rbox_vertex(p: Vector3, inner: Vector3, r: float) -> Array:
	var q: Vector3 = Vector3(
		clampf(p.x, -inner.x, inner.x),
		clampf(p.y, -inner.y, inner.y),
		clampf(p.z, -inner.z, inner.z)
	)
	var n: Vector3 = (p - q).normalized()
	return [q + n * r, n]

func _rbox_tri(st: SurfaceTool, pts: Array, nrms: Array, uvs: Array, a: int, b: int, c: int, face_n: Vector3) -> void:
	var pa: Vector3 = pts[a]
	var pb: Vector3 = pts[b]
	var pc: Vector3 = pts[c]
	var cr: Vector3 = (pb - pa).cross(pc - pa)
	var order: Array[int] = [a, b, c]
	if cr.dot(face_n) > 0.0:
		order = [a, c, b]
	for idx: int in order:
		st.set_normal(nrms[idx])
		st.set_uv(uvs[idx])
		st.add_vertex(pts[idx])

func get_rounded_box_mesh(sz: Vector3, r: float) -> ArrayMesh:
	var key: String = "%.3f_%.3f_%.3f_%.3f" % [sz.x, sz.y, sz.z, r]
	if _rbox_cache.has(key):
		return _rbox_cache[key] as ArrayMesh
	var h: Vector3 = sz * 0.5
	var inner: Vector3 = h - Vector3(r, r, r)
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis: int in range(3):
		var ua: int = (axis + 1) % 3
		var va: int = (axis + 2) % 3
		var us: Array[float] = _bevel_stops(h[ua], inner[ua], r)
		var vs: Array[float] = _bevel_stops(h[va], inner[va], r)
		for sgn: float in [-1.0, 1.0]:
			var face_n: Vector3 = Vector3.ZERO
			face_n[axis] = sgn
			var pts: Array = []
			var nrms: Array = []
			var uvs: Array = []
			for iu: int in range(8):
				for iv: int in range(8):
					var p: Vector3 = Vector3.ZERO
					p[axis] = sgn * h[axis]
					p[ua] = us[iu]
					p[va] = vs[iv]
					var res: Array = _rbox_vertex(p, inner, r)
					pts.append(res[0])
					nrms.append(res[1])
					uvs.append(Vector2((p[ua] + h[ua]) / maxf(sz[ua], 0.001), (p[va] + h[va]) / maxf(sz[va], 0.001)))
			for iu: int in range(7):
				for iv: int in range(7):
					var i00: int = iu * 8 + iv
					var i10: int = (iu + 1) * 8 + iv
					var i11: int = (iu + 1) * 8 + iv + 1
					var i01: int = iu * 8 + iv + 1
					_rbox_tri(st, pts, nrms, uvs, i00, i10, i11, face_n)
					_rbox_tri(st, pts, nrms, uvs, i00, i11, i01, face_n)
	var mesh: ArrayMesh = st.commit()
	_rbox_cache[key] = mesh
	return mesh

# ==============================================================================
# ODA EK DEKORLARI — Saat, yuvarlak kilim, raf, çöp kovası, pencere ışık huzmesi
# ==============================================================================
func _add_window_light(parent: Node3D) -> void:
	if _sun_mat == null:
		_sun_mat = StandardMaterial3D.new()
		_sun_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_sun_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_sun_mat.albedo_texture = tex_sun_patch
		_sun_mat.albedo_color = Color(1.0, 0.93, 0.70, 1.0)
	var pm: PlaneMesh = PlaneMesh.new()
	pm.size = Vector2(2.7, 1.95)
	add_mesh(parent, pm, _sun_mat, Vector3(-2.65, 0.024, -0.35), Vector3(0.0, 4.0, 0.0))

func _build_wall_clock(parent: Node3D, pos: Vector3) -> void:
	add_cyl(parent, 0.27, 0.27, 0.06, pos, Color("#f7eddb"), Vector3(90.0, 0.0, 0.0), 0.007)
	add_torus(parent, 0.25, 0.31, pos + Vector3(0.0, 0.0, 0.03), Color("#734b2d"), Vector3(90.0, 0.0, 0.0))
	add_box(parent, Vector3(0.026, 0.17, 0.02), pos + Vector3(0.0, 0.07, 0.05), Color("#2c2018"), Vector3.ZERO, 0.0)
	add_box(parent, Vector3(0.12, 0.026, 0.02), pos + Vector3(0.05, 0.0, 0.05), Color("#2c2018"), Vector3.ZERO, 0.0)
	add_sphere(parent, 0.026, pos + Vector3(0.0, 0.0, 0.058), Color("#cc2e25"), Vector3.ONE, 0.0)

func _build_round_rug(parent: Node3D, pos: Vector3, r: float, c1: Color, c2: Color) -> void:
	add_cyl(parent, r, r, 0.030, pos + Vector3(0.0, 0.015, 0.0), c2, Vector3.ZERO, 0.0)
	add_cyl(parent, r * 0.82, r * 0.82, 0.034, pos + Vector3(0.0, 0.017, 0.0), c1, Vector3.ZERO, 0.0)
	add_cyl(parent, r * 0.46, r * 0.46, 0.038, pos + Vector3(0.0, 0.019, 0.0), c2, Vector3.ZERO, 0.0)
	add_cyl(parent, r * 0.36, r * 0.36, 0.042, pos + Vector3(0.0, 0.021, 0.0), c1, Vector3.ZERO, 0.0)

func _build_wall_shelf(parent: Node3D, pos: Vector3) -> void:
	add_box(parent, Vector3(1.2, 0.07, 0.28), pos, Color("#7a4f30"), Vector3.ZERO, 0.007, tex_wood)
	add_box(parent, Vector3(0.05, 0.16, 0.20), pos + Vector3(-0.48, -0.10, -0.02), Color("#5c3a22"), Vector3.ZERO, 0.004)
	add_box(parent, Vector3(0.05, 0.16, 0.20), pos + Vector3(0.48, -0.10, -0.02), Color("#5c3a22"), Vector3.ZERO, 0.004)
	var jar_cols: Array[Color] = [Color("#e8b44c"), Color("#6aa7d6"), Color("#d96c5b"), Color("#7fb069")]
	for i: int in range(4):
		var jx: float = -0.45 + float(i) * 0.30
		add_cyl(parent, 0.075, 0.075, 0.20, pos + Vector3(jx, 0.135, 0.0), jar_cols[i], Vector3.ZERO, 0.006, 0.0, 0.25)
		add_cyl(parent, 0.082, 0.082, 0.04, pos + Vector3(jx, 0.255, 0.0), Color("#c9a04a"), Vector3.ZERO, 0.005, 0.5)

func _build_trash_bin(parent: Node3D, pos: Vector3) -> void:
	add_blob_shadow(parent, 0.30, 0.30, pos + Vector3(0.0, 0.012, 0.0))
	add_cyl(parent, 0.20, 0.16, 0.50, pos + Vector3(0.0, 0.25, 0.0), Color("#8fa3ad"), Vector3.ZERO, 0.008, 0.45)
	add_torus(parent, 0.17, 0.22, pos + Vector3(0.0, 0.50, 0.0), Color("#6c7f89"), Vector3.ZERO, 0.4)

func _build_window_back(parent: Node3D, pos: Vector3) -> void:
	add_box(parent, Vector3(1.78, 1.42, 0.10), pos, Color("#8b5a37"), Vector3.ZERO, 0.009, tex_wood)
	add_box(parent, Vector3(1.56, 1.20, 0.11), pos + Vector3(0.0, 0.0, 0.01), Color("#9fd6ea"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.75)
	add_box(parent, Vector3(0.06, 1.24, 0.13), pos + Vector3(0.0, 0.0, 0.02), Color("#8b5a37"), Vector3.ZERO, 0.004)
	add_box(parent, Vector3(1.60, 0.06, 0.13), pos + Vector3(0.0, 0.0, 0.02), Color("#8b5a37"), Vector3.ZERO, 0.004)
	add_box(parent, Vector3(1.98, 0.09, 0.26), pos + Vector3(0.0, -0.76, 0.06), Color("#a06d44"), Vector3.ZERO, 0.007, tex_wood)
	for side: float in [-1.0, 1.0]:
		add_box(parent, Vector3(0.34, 1.60, 0.10), pos + Vector3(side * 1.02, 0.02, 0.10), Color("#d98270"), Vector3.ZERO, 0.007)
		add_capsule(parent, 0.05, 1.56, pos + Vector3(side * 0.86, 0.02, 0.17), Color("#c4695a"), Vector3.ZERO, 0.005)
	add_box(parent, Vector3(2.30, 0.18, 0.16), pos + Vector3(0.0, 0.84, 0.10), Color("#c4695a"), Vector3.ZERO, 0.007)
	# Pervazdaki küçük saksı çiçeği
	add_cyl(parent, 0.07, 0.05, 0.10, pos + Vector3(-0.50, -0.65, 0.10), Color("#ba5c32"), Vector3.ZERO, 0.005)
	add_sphere(parent, 0.09, pos + Vector3(-0.50, -0.54, 0.10), Color("#e0546f"), Vector3.ONE, 0.005)

func _add_room_extras(parent: Node3D, room_id: String) -> void:
	_add_window_light(parent)
	if room_id == "reception":
		_build_wall_clock(parent, Vector3(0.55, 3.02, -3.08))
		_build_round_rug(parent, Vector3(-2.45, 0.0, 1.55), 0.75, Color("#d98270"), Color("#f0dcc0"))
	elif room_id == "exam":
		_build_wall_clock(parent, Vector3(0.95, 3.02, -3.08))
		_build_round_rug(parent, Vector3(-2.75, 0.0, 1.7), 0.95, Color("#8fb58f"), Color("#ece3cc"))
		_build_trash_bin(parent, Vector3(3.45, 0.0, -0.9))
		_build_wall_shelf(parent, Vector3(2.0, 3.05, -2.96))
	elif room_id == "lab":
		_build_wall_clock(parent, Vector3(2.0, 3.02, -3.08))
		_build_wall_shelf(parent, Vector3(1.9, 2.05, -2.96))
		_build_round_rug(parent, Vector3(0.7, 0.0, 0.9), 1.05, Color("#7fb1c0"), Color("#ece3cc"))
		_build_trash_bin(parent, Vector3(-3.5, 0.0, 1.4))
	elif room_id == "ultrasound":
		_build_wall_clock(parent, Vector3(2.1, 3.02, -3.08))
		_build_round_rug(parent, Vector3(0.6, 0.0, 0.6), 1.2, Color("#a79bd0"), Color("#ece3cc"))
		_build_trash_bin(parent, Vector3(3.4, 0.0, -0.8))
		_build_wall_shelf(parent, Vector3(-1.9, 3.1, -2.96))
	elif room_id == "ward":
		_build_window_back(parent, Vector3(1.2, 2.45, -3.08))
		_build_wall_clock(parent, Vector3(-1.2, 3.0, -3.08))
		_build_framed_picture(parent, Vector3(-2.35, 2.15, -3.08), Color("#d45d3b"))
		_build_framed_picture(parent, Vector3(-0.05, 2.15, -3.08), Color("#528540"))
		# Yatakların önünde uzun bakım kilimi
		add_box(parent, Vector3(6.6, 0.03, 1.0), Vector3(0.0, 0.016, 0.45), Color("#c98f6b"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.0, 0.0)
		add_box(parent, Vector3(6.2, 0.036, 0.72), Vector3(0.0, 0.018, 0.45), Color("#ecd2ad"), Vector3.ZERO, 0.0, null, Vector2.ONE, 0.0, 0.0)

# ==============================================================================
# 24 HASTAYA ÖZEL IRK / TÜR MODELLERİ
# ==============================================================================
func _pet_spec(label: String) -> Dictionary:
	var nm: String = label.split(" (")[0].strip_edges()
	var sp: Dictionary = {
		"species": "cat", "fur": Color("#ebe2d3"), "accent": Color("#b98b5a"), "belly": Color("#fff6e6"),
		"mask": Color(0.0, 0.0, 0.0, 0.0), "patch": Color(0.0, 0.0, 0.0, 0.0),
		"ear": "point", "snout": 0.0, "flat": false, "fluff": 1.0, "size": 1.0, "tail": "long",
		"eye": Color("#e0a52b"), "stripes": false, "points": false, "short": false
	}
	var dog_eye: Color = Color("#3a2316")
	match nm:
		"Pamuk":
			sp.merge({"fur": Color("#f6f1e8"), "fluff": 1.15, "eye": Color("#4aa3d8")}, true)
		"Badem":
			sp.merge({"species": "dog", "fur": Color("#dba35c"), "belly": Color("#f3d9a8"), "ear": "floppy", "snout": 0.5, "tail": "wag", "eye": dog_eye}, true)
		"Karamel":
			sp.merge({"species": "dog", "fur": Color("#b7662f"), "belly": Color("#d99a62"), "ear": "floppy_long", "snout": 0.5, "fluff": 1.12, "tail": "wag", "eye": dog_eye}, true)
		"Tarçın":
			sp.merge({"fur": Color("#d38c47"), "accent": Color("#7b4519"), "stripes": true}, true)
		"Pofuduk":
			sp.merge({"species": "rabbit", "fur": Color("#d0a27b"), "belly": Color("#f6e9d8"), "ear": "rabbit", "tail": "pom", "eye": dog_eye, "fluff": 1.1}, true)
		"Zeytin":
			sp.merge({"fur": Color("#2d2d33"), "belly": Color("#f4f1ea"), "accent": Color("#1a1a1e"), "eye": Color("#9bd04a")}, true)
		"Fındık":
			sp.merge({"species": "dog", "fur": Color("#e4c28f"), "mask": Color("#3b2a22", 1.0), "ear": "fold", "snout": 0.12, "flat": true, "tail": "curl", "eye": dog_eye, "size": 0.95}, true)
		"Bulut":
			sp.merge({"fur": Color("#f1e5d0"), "flat": true, "fluff": 1.35, "tail": "fluffy", "eye": Color("#e08a2b")}, true)
		"Paşa":
			sp.merge({"species": "dog", "fur": Color("#cdb08a"), "belly": Color("#e6d3b3"), "mask": Color("#2b231f", 1.0), "ear": "floppy", "snout": 0.6, "tail": "wag", "eye": dog_eye, "size": 1.18}, true)
		"Şeftali":
			sp.merge({"fur": Color("#e2924c"), "accent": Color("#a8581f"), "stripes": true}, true)
		"Korsan":
			sp.merge({"species": "dog", "fur": Color("#ece4d6"), "patch": Color("#3a2a20", 1.0), "ear": "fold", "snout": 0.45, "tail": "wag", "eye": dog_eye}, true)
		"Köpük":
			sp.merge({"species": "dog", "fur": Color("#fbf8f1"), "ear": "floppy", "snout": 0.3, "fluff": 1.4, "tail": "curl", "eye": dog_eye, "size": 0.9}, true)
		"Mochi":
			sp.merge({"fur": Color("#cfc7bd"), "ear": "fold", "fluff": 1.1, "eye": Color("#e0a52b")}, true)
		"Çakıl":
			sp.merge({"species": "dog", "fur": Color("#f6f1e8"), "patch": Color("#9a5a2b", 1.0), "ear": "fold", "snout": 0.45, "tail": "wag", "eye": dog_eye}, true)
		"Bisküvi":
			sp.merge({"species": "dog", "fur": Color("#d9954a"), "belly": Color("#fbf1de"), "ear": "point_big", "snout": 0.42, "tail": "wag", "short": true, "eye": dog_eye}, true)
		"Mırnav":
			sp.merge({"fur": Color("#8e96a3"), "fluff": 1.18, "eye": Color("#e29a2a"), "belly": Color("#aeb5c0")}, true)
		"Limon":
			sp.merge({"species": "bird", "fur": Color("#f6f3ea"), "accent": Color("#ffd84a")}, true)
		"Boncuk":
			sp.merge({"species": "dog", "fur": Color("#e3b182"), "ear": "floppy", "snout": 0.38, "fluff": 1.5, "tail": "curl", "eye": dog_eye, "size": 0.92}, true)
		"Lokum":
			sp.merge({"fur": Color("#efe0c8"), "mask": Color("#4a3426", 1.0), "points": true, "eye": Color("#4aa3d8")}, true)
		"Mars":
			sp.merge({"species": "dog", "fur": Color("#f0e7d4"), "patch": Color("#8a4c1f", 1.0), "ear": "floppy_long", "snout": 0.5, "tail": "wag", "eye": dog_eye}, true)
		"Gofret":
			sp.merge({"species": "dog", "fur": Color("#e58a3a"), "belly": Color("#f3c99a"), "ear": "point_small", "snout": 0.22, "fluff": 1.6, "tail": "curl", "eye": dog_eye, "size": 0.88}, true)
		"Maya":
			sp.merge({"species": "dog", "fur": Color("#e5c47e"), "belly": Color("#f2dfaf"), "ear": "floppy", "snout": 0.55, "tail": "wag", "eye": dog_eye, "size": 1.1}, true)
		"Poyraz":
			sp.merge({"species": "dog", "fur": Color("#7d8590"), "belly": Color("#f3f3f3"), "mask": Color("#f4f4f2", 1.0), "ear": "point", "snout": 0.5, "tail": "curl", "eye": Color("#6ab7e6"), "size": 1.12, "fluff": 1.12}, true)
		"Sütlaç":
			sp.merge({"fur": Color("#fbf8f2"), "fluff": 1.38, "tail": "fluffy", "eye": Color("#4aa3d8")}, true)
		"Duman":
			sp.merge({"fur": Color("#7f8ea0"), "belly": Color("#9aa7b6"), "eye": Color("#6fcf5a")}, true)
		_:
			if label.contains("Tavşan"):
				sp.merge({"species": "rabbit", "fur": Color("#d0a27b"), "ear": "rabbit", "tail": "pom", "eye": dog_eye}, true)
			elif label.contains("Golden") or label.contains("Kangal") or label.contains("Cocker") or label.contains("Pug") or label.contains("Terrier") or label.contains("Köpek"):
				sp.merge({"species": "dog", "fur": Color("#cf9048"), "ear": "floppy", "snout": 0.5, "tail": "wag", "eye": dog_eye}, true)
	return sp

func build_patient_pet_3d(parent: Node3D, pet_label: String, pos: Vector3, with_blanket: bool = false, blanket_col: Color = Color("#c95a46")) -> Node3D:
	var node: Node3D = Node3D.new()
	node.position = pos
	var sp: Dictionary = _pet_spec(pet_label)
	node.scale = Vector3.ONE * 1.12 * float(sp["size"])
	parent.add_child(node)

	if with_blanket:
		add_box(node, Vector3(0.82, 0.10, 0.20), Vector3(0.0, 0.25, -0.20), Color("#f5ead6"), Vector3.ZERO, 0.006)
		add_capsule(node, 0.34, 0.96, Vector3(0.0, 0.12, 0.18), blanket_col, Vector3(0.0, 0.0, 90.0), 0.010, Vector3(1.0, 0.62, 1.05))
	_build_pet_body(node, sp, with_blanket, pet_label)
	return node

func _build_pet_body(node: Node3D, sp: Dictionary, blanket: bool, pet_label: String) -> void:
	var species: String = String(sp["species"])
	if species == "bird":
		_build_parrot(node, sp)
		return

	var fur: Color = sp["fur"]
	var accent: Color = sp["accent"]
	var belly: Color = sp["belly"]
	var mask: Color = sp["mask"]
	var patch: Color = sp["patch"]
	var has_mask: bool = mask.a > 0.5
	var has_patch: bool = patch.a > 0.5
	var fl: float = float(sp["fluff"])
	var ear_t: String = String(sp["ear"])
	var snout: float = float(sp["snout"])
	var flat: bool = bool(sp["flat"])
	var short_legs: bool = bool(sp["short"])
	var pts: bool = bool(sp["points"])
	var is_dog: bool = (species == "dog")
	var is_rabbit: bool = (species == "rabbit")
	var eye_col: Color = sp["eye"]
	var ext_col: Color = mask if has_mask else fur

	var hy: float = 0.60
	var hz: float = 0.07
	if short_legs:
		hy = 0.48
	if blanket:
		hy = 0.50
		hz = 0.16

	# ---- GÖVDE (oturur poz) ----
	if not blanket:
		var body_y: float = 0.22 if short_legs else 0.27
		var body_h: float = 0.40 if short_legs else 0.50
		for sx: float in [-1.0, 1.0]:
			add_sphere(node, 0.17 * fl, Vector3(sx * 0.12, 0.14, -0.04), fur, Vector3(1.0, 0.9, 1.25), 0.010)
		add_capsule(node, 0.17 * fl, body_h, Vector3(0.0, body_y, 0.0), fur, Vector3(-6.0, 0.0, 0.0), 0.010)
		add_sphere(node, 0.115, Vector3(0.0, body_y + 0.01, 0.12), belly, Vector3(0.95, 1.25, 0.55), 0.0)
		var leg_h: float = 0.18 if short_legs else 0.30
		var paw_col: Color = ext_col if pts else fur.lightened(0.10)
		for sx: float in [-1.0, 1.0]:
			add_capsule(node, 0.05, leg_h, Vector3(sx * 0.085, leg_h * 0.5, 0.16), fur, Vector3.ZERO, 0.008)
			add_sphere(node, 0.058, Vector3(sx * 0.085, 0.03, 0.19), paw_col, Vector3(1.0, 0.6, 1.3), 0.007)
		if bool(sp["stripes"]):
			add_torus(node, 0.165 * fl, 0.20 * fl, Vector3(0.0, body_y - 0.04, 0.0), accent)
			add_torus(node, 0.165 * fl, 0.20 * fl, Vector3(0.0, body_y + 0.05, 0.0), accent)
	else:
		for sx: float in [-1.0, 1.0]:
			add_sphere(node, 0.052, Vector3(sx * 0.10, 0.40, 0.40), ext_col if pts else fur.lightened(0.10), Vector3(1.0, 0.7, 1.3), 0.007)

	# ---- KUYRUK ----
	if not blanket:
		var tail_t: String = String(sp["tail"])
		var tail_col: Color = ext_col if pts else fur
		if tail_t == "long" or tail_t == "fluffy":
			var tr: float = 0.04 * (1.5 if tail_t == "fluffy" else 1.0)
			add_capsule(node, tr, 0.30, Vector3(0.0, 0.226, -0.323), fur, Vector3(-55.0, 0.0, 0.0), 0.007)
			add_capsule(node, tr, 0.28, Vector3(0.0, 0.449, -0.47), tail_col if tail_t == "long" else fur, Vector3(-10.0, 0.0, 0.0), 0.007)
			if bool(sp["stripes"]):
				add_torus(node, tr * 0.8, tr * 1.25, Vector3(0.0, 0.40, -0.46), accent, Vector3(-10.0, 0.0, 0.0))
		elif tail_t == "wag":
			add_capsule(node, 0.04, 0.28, Vector3(0.0, 0.267, -0.294), fur, Vector3(-35.0, 0.0, 0.0), 0.007)
		elif tail_t == "curl":
			add_torus(node, 0.035 * fl, 0.085 * fl, Vector3(0.0, 0.32, -0.24), fur, Vector3(90.0, 0.0, 0.0))
		elif tail_t == "pom":
			add_sphere(node, 0.07, Vector3(0.0, 0.14, -0.22), Color("#fffaf2"), Vector3.ONE, 0.007)

	# ---- BAŞ ----
	var hc: Vector3 = Vector3(0.0, hy, hz)
	var head_sx: float = 1.12 if (flat or fl > 1.3) else 1.05
	add_sphere(node, 0.19, hc, fur, Vector3(head_sx, 0.96, 1.0), 0.011)
	if fl >= 1.15:
		for sx: float in [-1.0, 1.0]:
			add_sphere(node, 0.095 * fl, hc + Vector3(sx * 0.13, -0.06, 0.07), fur, Vector3(1.0, 0.9, 0.9), 0.008)
	if fl >= 1.45 and is_dog:
		add_sphere(node, 0.12 * (fl * 0.8), hc + Vector3(0.0, 0.17, -0.01), fur, Vector3(1.1, 0.8, 1.1), 0.009)

	var tip_z: float = 0.20
	if is_dog:
		var mz_col: Color = mask if has_mask else belly.lerp(fur, 0.35)
		var m_center: float = 0.14 + snout * 0.08
		var m_scale: float = 0.9 + snout * 1.4
		add_sphere(node, 0.085, hc + Vector3(0.0, -0.055, m_center), mz_col, Vector3(0.95, 0.78, m_scale), 0.008)
		tip_z = m_center + 0.085 * m_scale
		add_sphere(node, 0.04, hc + Vector3(0.0, -0.022, tip_z - 0.012), Color("#231815"), Vector3(1.2, 0.85, 0.9), 0.005)
		add_sphere(node, 0.012, hc + Vector3(-0.01, -0.008, tip_z + 0.012), Color.WHITE, Vector3.ONE, 0.0, 0.8)
		add_sphere(node, 0.036, hc + Vector3(0.0, -0.125, tip_z - 0.07), Color("#e8788a"), Vector3(1.0, 0.45, 1.3), 0.004)
	else:
		var m_z: float = 0.12 if flat else 0.16
		var m_col: Color = mask if has_mask else belly
		add_sphere(node, 0.07, hc + Vector3(0.0, -0.06, m_z), m_col, Vector3(1.1, 0.8, 0.8), 0.0)
		add_sphere(node, 0.024, hc + Vector3(0.0, -0.035, m_z + 0.05), Color("#e07a86") if not is_rabbit else Color("#d97b86"), Vector3(1.2, 0.8, 0.9), 0.004)
		var mouth_c: Color = Color("#4a2e22")
		for sx: float in [-1.0, 1.0]:
			add_cyl(node, 0.0035, 0.0035, 0.05, hc + Vector3(sx * 0.026, -0.093, m_z + 0.042), mouth_c, Vector3(0.0, 0.0, sx * 65.0), 0.0)
		tip_z = m_z + 0.06

	# ---- GÖZLER (büyük parlak bebek bakışı) ----
	if has_patch:
		add_sphere(node, 0.078, hc + Vector3(-0.085, 0.04, 0.115), patch, Vector3(1.0, 1.1, 0.55), 0.0)
	var pupil_col: Color = Color("#120a06")
	for sx: float in [-1.0, 1.0]:
		var ex: float = sx * 0.078
		add_sphere(node, 0.040, hc + Vector3(ex, 0.035, 0.150), eye_col, Vector3(1.0, 1.1, 0.55), 0.0)
		add_sphere(node, 0.024, hc + Vector3(ex, 0.033, 0.165), pupil_col, Vector3(1.0, 1.15, 0.5), 0.0)
		add_sphere(node, 0.012, hc + Vector3(ex + 0.012, 0.050, 0.176), Color.WHITE, Vector3.ONE, 0.0, 0.9)
		if is_dog and (has_mask or has_patch):
			add_sphere(node, 0.017, hc + Vector3(ex, 0.095, 0.14), accent.lightened(0.1), Vector3(1.3, 0.8, 0.6), 0.0)
	if is_rabbit:
		for sx: float in [-1.0, 1.0]:
			add_sphere(node, 0.06, hc + Vector3(sx * 0.10, -0.075, 0.115), Color("#f6e9d8"), Vector3(1.1, 0.9, 0.7), 0.0)

	# ---- BIYIKLAR (kedi) ----
	if species == "cat":
		var wh_col: Color = Color("#f4eee4") if fur.v < 0.40 else Color("#5a4636")
		for sx: float in [-1.0, 1.0]:
			add_cyl(node, 0.004, 0.004, 0.17, hc + Vector3(sx * 0.17, -0.045, 0.12), wh_col, Vector3(0.0, 0.0, 82.0 * sx), 0.0)
			add_cyl(node, 0.004, 0.004, 0.16, hc + Vector3(sx * 0.17, -0.075, 0.12), wh_col, Vector3(0.0, 0.0, 98.0 * sx), 0.0)
		if bool(sp["stripes"]):
			for ox: float in [-0.05, 0.0, 0.05]:
				add_capsule(node, 0.011, 0.09, hc + Vector3(ox, 0.15, 0.10), accent, Vector3(65.0, 0.0, ox * 120.0), 0.0)

	# ---- KULAKLAR ----
	var ear_col: Color = fur.darkened(0.14)
	if species == "cat":
		ear_col = fur
	if has_mask:
		ear_col = mask
	if has_patch:
		ear_col = patch
	var inner_pink: Color = Color("#e8909a")
	if ear_t == "point" or ear_t == "point_big" or ear_t == "point_small":
		var eh: float = 0.17
		var er: float = 0.075
		if ear_t == "point_big":
			eh = 0.23
			er = 0.095
		elif ear_t == "point_small":
			eh = 0.12
			er = 0.06
		for sx: float in [-1.0, 1.0]:
			add_cyl(node, 0.006, er, eh, hc + Vector3(sx * 0.12, 0.165 + eh * 0.15, -0.02), ear_col, Vector3(6.0, 0.0, -sx * 15.0), 0.008)
			add_cyl(node, 0.003, er * 0.62, eh * 0.72, hc + Vector3(sx * 0.12, 0.155 + eh * 0.12, 0.012), inner_pink, Vector3(6.0, 0.0, -sx * 15.0), 0.0)
	elif ear_t == "fold":
		for sx: float in [-1.0, 1.0]:
			add_capsule(node, 0.052, 0.15, hc + Vector3(sx * 0.14, 0.12, 0.05), ear_col, Vector3(62.0, 0.0, sx * 28.0), 0.008)
	elif ear_t == "floppy":
		for sx: float in [-1.0, 1.0]:
			add_capsule(node, 0.066, 0.28, hc + Vector3(sx * 0.19, -0.06, 0.0), ear_col, Vector3(0.0, 0.0, sx * 12.0), 0.008)
	elif ear_t == "floppy_long":
		for sx: float in [-1.0, 1.0]:
			add_capsule(node, 0.068, 0.38, hc + Vector3(sx * 0.19, -0.11, 0.0), ear_col, Vector3(0.0, 0.0, sx * 8.0), 0.008)
	elif ear_t == "rabbit":
		for sx: float in [-1.0, 1.0]:
			add_capsule(node, 0.05, 0.40, hc + Vector3(sx * 0.075, 0.30, -0.01), fur, Vector3(0.0, 0.0, -sx * 7.0), 0.008)
			add_capsule(node, 0.026, 0.30, hc + Vector3(sx * 0.075, 0.30, 0.03), inner_pink, Vector3(0.0, 0.0, -sx * 7.0), 0.0)

	# ---- TASMA + KÜNYE ----
	if not is_rabbit:
		var collars: Array[Color] = [Color("#d9483b"), Color("#3b8ed9"), Color("#52a849"), Color("#9b59d0"), Color("#e6a02e")]
		var cidx: int = absi(pet_label.hash()) % collars.size()
		add_torus(node, 0.115, 0.15, hc + Vector3(0.0, -0.165, -0.015), collars[cidx], Vector3(10.0, 0.0, 0.0))
		add_sphere(node, 0.030, hc + Vector3(0.0, -0.195, 0.115), Color("#f0c24a"), Vector3(1.0, 1.0, 0.5), 0.004)

func _build_parrot(node: Node3D, sp: Dictionary) -> void:
	var fur: Color = sp["fur"]
	var crest: Color = sp["accent"]
	add_sphere(node, 0.21, Vector3(0.0, 0.30, 0.0), fur, Vector3(0.95, 1.25, 0.90), 0.010)
	add_sphere(node, 0.15, Vector3(0.0, 0.30, 0.10), fur.lightened(0.06), Vector3(0.8, 1.1, 0.5), 0.0)
	for sx: float in [-1.0, 1.0]:
		add_capsule(node, 0.07, 0.34, Vector3(sx * 0.20, 0.30, -0.02), fur.darkened(0.07), Vector3(0.0, 0.0, sx * 10.0), 0.008)
		add_box(node, Vector3(0.05, 0.03, 0.09), Vector3(sx * 0.07, 0.015, 0.06), Color("#e69a3c"), Vector3.ZERO, 0.004)
	add_capsule(node, 0.05, 0.30, Vector3(0.0, 0.14, -0.20), crest, Vector3(32.0, 0.0, 0.0), 0.008)
	var head: Vector3 = Vector3(0.0, 0.60, 0.04)
	add_sphere(node, 0.17, head, fur, Vector3(1.0, 0.98, 1.0), 0.011)
	for i: int in range(5):
		var o: float = float(i - 2)
		add_capsule(node, 0.028, 0.20, head + Vector3(o * 0.04, 0.19, -0.03 - absf(o) * 0.025), crest, Vector3(-28.0 - absf(o) * 6.0, 0.0, o * -13.0), 0.007)
	add_cyl(node, 0.0, 0.065, 0.13, head + Vector3(0.0, -0.045, 0.18), Color("#3a3a40"), Vector3(112.0, 0.0, 0.0), 0.007)
	for sx: float in [-1.0, 1.0]:
		add_sphere(node, 0.040, head + Vector3(sx * 0.075, 0.03, 0.13), Color("#1a0f0a"), Vector3(1.0, 1.1, 0.55), 0.0)
		add_sphere(node, 0.013, head + Vector3(sx * 0.075 + 0.012, 0.048, 0.152), Color.WHITE, Vector3.ONE, 0.0, 0.9)
		add_sphere(node, 0.038, head + Vector3(sx * 0.125, -0.045, 0.09), Color("#f2985a"), Vector3(1.0, 0.8, 0.5), 0.0)

# ==============================================================================
# SOFT DOKULAR (Contact shadow + pencere ışığı)
# ==============================================================================
func _init_soft_textures() -> void:
	var img_s: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var dx: float = (float(x) - 31.5) / 32.0
			var dy: float = (float(y) - 31.5) / 32.0
			var d: float = clampf(sqrt(dx * dx + dy * dy), 0.0, 1.0)
			var a: float = pow(1.0 - d, 1.55) * 0.60
			img_s.set_pixel(x, y, Color(0.20, 0.12, 0.08, a))
	tex_soft_shadow = ImageTexture.create_from_image(img_s)

	var img_l: Image = Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var fx: float = absf(float(x) - 31.5) / 32.0
			var fy: float = absf(float(y) - 31.5) / 32.0
			var edge: float = clampf((1.0 - fx) * 3.5, 0.0, 1.0) * clampf((1.0 - fy) * 3.5, 0.0, 1.0)
			var mull: float = 1.0
			if absf(float(x) - 31.5) < 2.2 or absf(float(y) - 31.5) < 2.2:
				mull = 0.25
			img_l.set_pixel(x, y, Color(1.0, 1.0, 1.0, 0.30 * edge * mull))
	tex_sun_patch = ImageTexture.create_from_image(img_l)
