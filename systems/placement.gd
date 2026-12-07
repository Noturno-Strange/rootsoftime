extends RefCounted

const Survival = preload("res://systems/survival.gd")
const Weather = preload("res://systems/weather.gd")
const WIND_SHADER = preload("res://systems/wind_sway.gdshader")
const PAINTERLY_SHADER = preload("res://systems/painterly_grounding.gdshader")
const SILHOUETTE_SHADOW_SHADER = preload("res://systems/silhouette_shadow.gdshader")
# Limites das margens amostrados das pinturas, em linhas de 400 unidades.
var riverbanks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://content/riverbanks.json"))
const HOME_INDOOR := ["table", "bed", "forest_book"]
const HOME_ROOM_ORIGIN := Vector2(4600, 820)
const HOME_ENTRY := Vector2(4600, 768)
const HOME_PORCH := Vector2(302, 404)
const HOME_FLOOR_RECT := Rect2(4195, 612, 810, 188)
# Vértices do piso sobre a água, projetados das pinturas do trapiche, ponte e trapiche da foz.
const PIER_BOUNDS := Rect2(2046, 1180, 242, 126)
const PIER_DECK := [Vector2(2047, 1265), Vector2(2218, 1181),
	Vector2(2286, 1205), Vector2(2110, 1304), Vector2(2048, 1275)]
const BRIDGE_BOUNDS := Rect2(1660, 456, 232, 140)
const BRIDGE_DECK := [Vector2(1666, 540), Vector2(1830, 460),
	Vector2(1884, 496), Vector2(1716, 590)]
const FOZ_PIER_BOUNDS := Rect2(11120, 646, 275, 122)
const FOZ_PIER_DECK := [Vector2(11130, 718), Vector2(11328, 662),
	Vector2(11378, 694), Vector2(11185, 756)]
const SPAWN := Vector2(610, 680)
const WORLD_SIZE := Vector2(2880, 2200)
const BOUNDS := Rect2(48, 130, 2800, 2020)

const ZONE_RECTS := {
	"mata": Rect2(0, 0, 2880, 2200),
	"varzea": Rect2(6000, 0, 2400, 1800),
	"costa": Rect2(9600, 0, 2000, 1500)
}
const ZONE_NAMES := {
	"home": "Interior da Casa",
	"mata": "Clareira & Igarapé",
	"varzea": "Várzea dos Cultivos & Engenho",
	"costa": "Foz dos Coqueirais & Dendê"
}
const ZONE_EXITS := {
	"mata_to_varzea": {"zone": "mata", "rect": Rect2(1370, 2115, 180, 85), "pos": Vector2(1460, 2158), "target_zone": "varzea", "arrival": Vector2(7200, 125)},
	"varzea_to_mata": {"zone": "varzea", "rect": Rect2(7110, 0, 180, 85), "pos": Vector2(7200, 42), "target_zone": "mata", "arrival": Vector2(1460, 2035)},
	"varzea_to_costa": {"zone": "varzea", "rect": Rect2(7595, 1715, 175, 85), "pos": Vector2(7682, 1758), "target_zone": "costa", "arrival": Vector2(9795, 175)},
	"costa_to_varzea": {"zone": "costa", "rect": Rect2(9600, 0, 225, 110), "pos": Vector2(9712, 55), "target_zone": "varzea", "arrival": Vector2(7670, 1645)}
}

# Pontos de coleta por habitat. As posições são relativas à origem de cada zona.
const FORAGE_PATCHES := {
	"mata": [
		["mandioca_clareira", "mandioca_roca", Vector2(815, 638), 60, 12],
		["crop_abobora", "abobora_roca", Vector2(670, 805), 53, 10],
		["crop_milho_verde_2", "milho_verde_roca", Vector2(1058, 815), 104, 12],
		["crop_pimenta", "pimenta_cheiro_roca", Vector2(1545, 718), 62, 10],
		["crop_temperos_1", "alho_cebola_coentro_roca", Vector2(2160, 762), 56, 10],
		["crop_horta", "couve_tomate_roca", Vector2(2380, 705), 68, 12],
	],
	"varzea": [
		["crop_milho_verde_1", "milho_verde_roca", Vector2(520, 520), 96, 12],
		["crop_milho_branco", "milho_branco_roca", Vector2(820, 345), 92, 12],
		["crop_cana_1", "sugarcane_real", Vector2(1060, 330), 122, 12],
		["crop_arroz_1", "rice", Vector2(1890, 610), 64, 10],
		["crop_arroz_2", "rice", Vector2(1915, 760), 68, 10],
		["crop_feijao", "bean", Vector2(735, 575), 62, 10],
		["crop_mandioca", "mandioca_roca", Vector2(650, 1120), 62, 12],
		["varzea_horta", "couve_tomate_roca", Vector2(1465, 585), 66, 12],
	],
	"costa": [
		["crop_cana_2", "sugarcane_real", Vector2(330, 590), 118, 12],
		["crop_amendoim", "amendoim_roca", Vector2(585, 335), 54, 10],
		["crop_temperos_2", "acafrao_roca", Vector2(560, 964), 58, 10],
		["crop_feijao_variedades", "feijao_verde_roca", Vector2(815, 940), 66, 10],
		["crop_especiarias", "especiarias_colhidas", Vector2(1160, 456), 38, 10],
	],
}

const TRAIL_POLYLINES := [
	[Vector2(305, 412), Vector2(485, 515), Vector2(780, 535), Vector2(1120, 512), Vector2(1440, 514), Vector2(1690, 548), Vector2(1870, 488), Vector2(2060, 540)],
	[Vector2(2205, 535), Vector2(2445, 505), Vector2(2620, 496)],
	[Vector2(790, 535), Vector2(1045, 680), Vector2(1325, 865), Vector2(1655, 1085), Vector2(1960, 1265), Vector2(2095, 1275)],
	[Vector2(525, 538), Vector2(470, 745), Vector2(390, 965), Vector2(610, 1190), Vector2(880, 1345), Vector2(1190, 1460), Vector2(1490, 1505), Vector2(1830, 1410), Vector2(2035, 1335)],
	[Vector2(1490, 1505), Vector2(1485, 1740), Vector2(1470, 1980), Vector2(1460, 2200)],
	[Vector2(610, 1190), Vector2(565, 1350), Vector2(465, 1545), Vector2(390, 1720)],
	[Vector2(880, 1345), Vector2(865, 1500), Vector2(805, 1665), Vector2(795, 1800)],
	[Vector2(1490, 1505), Vector2(1565, 1640), Vector2(1715, 1785), Vector2(1810, 1905)],
	[Vector2(2050, 1370), Vector2(2085, 1515), Vector2(2175, 1675), Vector2(2230, 1810)]
]

const RIVER_SPINE := [
	Vector2(3060, 760), Vector2(2810, 910), Vector2(2610, 1055),
	Vector2(2460, 1170), Vector2(2395, 1275), Vector2(2455, 1390),
	Vector2(2595, 1545), Vector2(2785, 1765), Vector2(3040, 2030)
]

const STATION_BUILD_SPOTS := {
	"spot_mata_1": Vector2(615, 345),
	"spot_mata_2": Vector2(178, 595),
	"spot_mata_3": Vector2(805, 435),
	"spot_mata_4": Vector2(305, 650),
	"spot_varzea_1": Vector2(6820, 675),
	"spot_varzea_2": Vector2(6995, 760),
	"spot_varzea_3": Vector2(7210, 790),
	"spot_varzea_4": Vector2(7435, 710),
	"spot_varzea_5": Vector2(7410, 945),
	"spot_varzea_6": Vector2(7620, 1045),
	"spot_varzea_7": Vector2(7015, 1065),
	"spot_varzea_8": Vector2(7245, 1185),
	"spot_varzea_9": Vector2(6860, 1215),
	"spot_varzea_10": Vector2(7450, 1340),
	"spot_costa_1": Vector2(10335, 655),
	"spot_costa_2": Vector2(10585, 835)
}

const SITES := {
	"home": [Vector2(365, 375), "cabin_stage_0", 282, 178],
	"craft_bench": [Vector2(578, 355), "craft_stump", 52, 17],
	"shelter_work": [Vector2(292, 466), "shelter_bundle", 36, 18],
	"table": [Vector2(4600, 712), "home_table", 86, 46],
	"bed": [Vector2(4855, 648), "home_bed", 96, 42],
	"forest_book": [Vector2(4726, 654), "home_diary", 58, 22]
}

var dyn_camp_nodes: Dictionary = {}
var dyn_station_nodes: Dictionary = {}
var station_spot_markers: Dictionary = {}
var dyn_obstacles: Dictionary = {}
var dyn_job_badges: Dictionary = {}

var herbs_visuals: Dictionary = {}
var herb_shadows: Dictionary = {}
var crop_clumps: Dictionary = {}
var wood_visuals: Dictionary = {}
var wood_shadows: Dictionary = {}
var campfire_glows: Dictionary = {}
var campfire_flames: Dictionary = {}
var campfire_smoke: Dictionary = {}
var campfire_markers: Dictionary = {}
var campfire_sticks: Dictionary = {}
var campfire_live_flames: Dictionary = {}
var site_obstacles: Dictionary = {}
var residents: Dictionary = {}
var pier_floor := PackedVector2Array(PIER_DECK)
var bridge_floor := PackedVector2Array(BRIDGE_DECK)
var foz_pier_floor := PackedVector2Array(FOZ_PIER_DECK)
var varzea_flood_pools: Array[Sprite2D] = []
var canopy_nodes: Array[Dictionary] = []
var curral_bases: Dictionary = {}
var hut_reveals: Dictionary[Sprite2D, float] = {}
var roofs: Dictionary = {}
var scenery_reservations: Array[Rect2] = []
var road_corridors: Array[Rect2] = []
var _sampled_trails: Array[PackedVector2Array] = []
var doorways: Dictionary = {}
var interiors: Dictionary = {}
var anchors: Dictionary = {}
var visuals: Dictionary = {}
var table_feast_sprite: Sprite2D
var table_feast_label: Label
var book_glint: Polygon2D
var indoor_light_shaft: Polygon2D
var cabin_lantern_glow: Sprite2D
var soil_layer := Node2D.new()
var display: Node2D
var art: RefCounted
var gather_illustrations: Dictionary = {}
var _last_shelter_stage := -1
var _last_fish_pen_built := -1
var _env_cooldown_timer := 0.25

var glow_texture: ImageTexture

func _make_glow_texture() -> ImageTexture:
	if glow_texture:
		return glow_texture
	var sz := 96
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x, y).distance_to(c) / (sz * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2)
			img.set_pixel(x, y, Color(1.0, 0.72, 0.28, a * 0.44))
	glow_texture = ImageTexture.create_from_image(img)
	return glow_texture

var moss_tex: ImageTexture
var paddy_tex: ImageTexture

func _make_paddy_texture() -> ImageTexture:
	if paddy_tex:
		return paddy_tex
	var w := 128
	var h := 74
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c := Vector2(w * 0.5, h * 0.5)
	for y in range(h):
		for x in range(w):
			var p := (Vector2(x, y) - c) / Vector2(w * 0.48, h * 0.46)
			var ang := atan2(p.y, p.x)
			var wobble := 0.08 * sin(ang * 3.0 + 0.6) + 0.05 * cos(ang * 5.0)
			var d := p.length() + wobble
			if d >= 1.0:
				continue
			var edge := smoothstep(1.0, 0.62, d)
			var center_w := smoothstep(0.76, 0.28, d)
			var mud := Color(0.22, 0.16, 0.09, edge * 0.85)
			var grit := 0.05 * sin(p.x * 18.0 + p.y * 9.0) + 0.04 * cos(p.x * 9.0 - p.y * 16.0)
			var water_c := Color(0.11 + grit * 0.4, 0.25 + grit * 0.5, 0.24 + grit * 0.4, edge * 0.82)
			img.set_pixel(x, y, mud.lerp(water_c, center_w))
	paddy_tex = ImageTexture.create_from_image(img)
	return paddy_tex

var water_shadow_tex: ImageTexture

func _make_water_shadow_texture() -> ImageTexture:
	if water_shadow_tex:
		return water_shadow_tex
	var w := 128
	var h := 64
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var c := Vector2(w * 0.5, h * 0.5)
	for y in range(h):
		for x in range(w):
			var p := (Vector2(x, y) - c) / Vector2(w * 0.48, h * 0.46)
			var d := p.length()
			if d < 1.0:
				var a := pow(1.0 - d, 1.9) * 0.36
				img.set_pixel(x, y, Color(0.02, 0.06, 0.06, a))
	water_shadow_tex = ImageTexture.create_from_image(img)
	return water_shadow_tex

func _add_pier_water_shadow(pts: PackedVector2Array) -> void:
	if pts.size() < 3:
		return
	var center := Vector2.ZERO
	for p: Vector2 in pts:
		center += p
	center /= float(pts.size())
	var axis := pts[1] - pts[0]
	var length := axis.length() * 1.18
	var width := (pts[3] - pts[0]).length() * 1.55
	var sh := Sprite2D.new()
	sh.texture = _make_water_shadow_texture()
	sh.position = center + Vector2(6.0, 8.0)
	sh.rotation = axis.angle()
	sh.scale = Vector2(length / 128.0, width / 64.0)
	soil_layer.add_child(sh)

func _make_moss_texture() -> ImageTexture:
	if moss_tex: return moss_tex
	var size := 96
	var img := Image.create_empty(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size * 0.5, size * 0.5)
	for y in range(size):
		for x in range(size):
			var p := (Vector2(x, y) - center) / (size * 0.5)
			var d := Vector2(p.x, p.y * 1.45).length()
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 1.9) * 0.42
			img.set_pixel(x, y, Color(0.20, 0.28, 0.13, a))
	moss_tex = ImageTexture.create_from_image(img)
	return moss_tex

func obstacle(parent: Node2D, half_width: float, depth: float) -> CollisionShape2D:
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(half_width * 2, depth)
	shape.shape = rect
	shape.position.y = -depth / 2.0
	body.add_child(shape)
	parent.add_child(body)
	return shape

func place(key: String, pos: Vector2, height: float, solid: float = 0, site_key: String = "") -> Node2D:
	var node := Node2D.new()
	node.position = pos
	display.add_child(node)
	var tex: Texture2D = art.textures[key]
	var sprite_width := height * tex.get_width() / tex.get_height()
	var is_tree := key in ["samauma", "buriti", "acai_tree", "castanha_tree", "pequi_tree", "cupuacu_maduro", "banana", "mango", "acerola_tree", "coconut_palm", "dende_palm"]
	var is_bush := key in ["tropical_bush_1", "tropical_bush_2", "heliconia_clump", "fallen_mossy_log", "mossy_boulder_1", "mossy_boulder_2", "sea_salt_rock", "especiarias_colhidas", "pasture_fence"]
	var is_building := key in ["village_hut", "cabin_stage_0", "cabin_stage_1", "cabin_stage_2", "cabin_stage_3", "cabin_stage_4", "cabin_stage_5"]
	var is_fire := key in ["campfire_lit", "campfire_unlit"]
	if is_tree:
		var moss := Sprite2D.new()
		moss.texture = _make_moss_texture()
		moss.position = pos + Vector2(0, 3)
		moss.scale = Vector2(maxf(0.65, sprite_width / 96.0), maxf(0.45, height / 240.0))
		moss.modulate = Color(0.75, 0.82, 0.65, 0.85)
		soil_layer.add_child(moss)
	elif is_building:
		var apron := Sprite2D.new()
		apron.texture = _make_moss_texture()
		apron.position = pos + Vector2(0, 4)
		apron.scale = Vector2(sprite_width / 82.0, maxf(0.65, height / 210.0))
		apron.modulate = Color(0.46, 0.38, 0.24, 0.65)
		soil_layer.add_child(apron)
	var use_silhouette := key not in ["fishing_rod", "hunting_bow", "home_bed", "pier_deck", "lily_pad_cluster_1", "lily_pad_cluster_2", "grass_tuft", "build_stake", "wooden_canoe"] and not is_fire and not (site_key in HOME_INDOOR)
	if use_silhouette:
		var cast: Sprite2D = art.sprite(key, height)
		cast.name = "CastShadow"
		cast.z_index = -1
		var smat := ShaderMaterial.new()
		smat.shader = SILHOUETTE_SHADOW_SHADER
		smat.set_shader_parameter("sprite_h", float(tex.get_height()))
		smat.set_shader_parameter("skew_x", 0.52 if is_building else (0.58 if is_tree else 0.48))
		smat.set_shader_parameter("squash_y", 0.30 if is_building else (0.35 if is_tree else 0.32))
		smat.set_shader_parameter("shadow_opacity", 0.38 if is_building else (0.34 if is_tree else 0.30))
		cast.material = smat
		node.add_child(cast)
	if key == "build_stake":
		for st_off: Vector2 in [Vector2(-13, -3), Vector2(15, -3), Vector2(-15, -23), Vector2(15, -23)]:
			var sst: Sprite2D = art.ground_shadow(11.0, 4.5)
			sst.position = st_off + Vector2(4.0, 1.0)
			sst.modulate = Color(0.06, 0.05, 0.03, 0.85)
			node.add_child(sst)
	elif key not in ["fishing_rod", "hunting_bow", "home_bed", "pier_deck", "lily_pad_cluster_1", "lily_pad_cluster_2", "grass_tuft", "fish_drying_rack", "pasture_fence"] and not is_fire:
		# Sombra de oclusão de contato justa à base/raízes (sem oval gigante flutuante)
		var sh_w := sprite_width * (0.34 if is_tree else (0.68 if is_building else (0.58 if is_bush else 0.72)))
		var sh_d := maxf(6.0, height * (0.09 if is_tree else (0.14 if is_building else 0.14)))
		if key == "indigenous_totem":
			sh_w = 40.0
			sh_d = 12.0
		var sh: Sprite2D = art.ground_shadow(sh_w, sh_d)
		sh.name = "Shadow"
		sh.position = Vector2(3.0, 1.0)
		if key == "fallen_mossy_log":
			sh.position = Vector2(4.0, -4.0)
			sh.scale *= Vector2(0.84, 0.56)
			sh.modulate = Color(0.06, 0.08, 0.04, 0.56)
		elif is_tree or is_bush:
			sh.modulate = Color(0.06, 0.09, 0.04, 0.58)
		elif is_building:
			sh.position = Vector2(4.0, 2.0)
			sh.modulate = Color(0.07, 0.06, 0.04, 0.62)
		elif key == "wooden_canoe":
			sh.position = Vector2(8.0, -1.0)
			sh.scale *= Vector2(0.95, 0.88)
			sh.modulate = Color(0.02, 0.06, 0.07, 0.58)
		elif site_key in HOME_INDOOR:
			sh.position = Vector2(6.0, 1.0)
			sh.scale *= Vector2(1.08, 1.18)
			sh.modulate = Color(0.04, 0.03, 0.02, 0.88)
		else:
			sh.modulate = Color(0.06, 0.08, 0.04, 0.52)
		node.add_child(sh)
	var illustration: Sprite2D = art.sprite(key, height)
	illustration.name = "Illustration"
	if is_tree or is_bush:
		illustration.modulate = Color(0.95, 0.98, 0.92)
	if key in ["samauma", "buriti", "acai_tree", "castanha_tree", "pequi_tree", "cupuacu_maduro", "banana", "mango", "acerola_tree", "tropical_bush_1", "tropical_bush_2", "heliconia_clump", "coconut_palm", "dende_palm", "especiarias_colhidas"]:
		var wmat := ShaderMaterial.new()
		wmat.shader = WIND_SHADER
		var inv_scale := float(tex.get_height()) / maxf(height, 1.0)
		wmat.set_shader_parameter("amplitude", (3.8 if is_tree else 2.2) * inv_scale)
		wmat.set_shader_parameter("speed", 1.55 if is_tree else 1.85)
		wmat.set_shader_parameter("phase_offset", fmod(pos.x * 0.017 + pos.y * 0.011, TAU))
		wmat.set_shader_parameter("sprite_h", float(tex.get_height()))
		wmat.set_shader_parameter("grounding_strength", 0.30 if is_tree else 0.24)
		illustration.material = wmat
	elif key == "village_hut":
		var roof_material := ShaderMaterial.new()
		roof_material.shader = preload("res://systems/roof_occlusion.gdshader")
		roof_material.set_shader_parameter("sprite_h", float(tex.get_height()))
		illustration.material = roof_material
		hut_reveals[illustration] = 0.0
	elif not is_fire and not (site_key in HOME_INDOOR) and key not in ["grass_tuft", "wooden_canoe", "healer", "cook", "weaver", "gardener"]:
		var pmat := ShaderMaterial.new()
		pmat.shader = PAINTERLY_SHADER
		pmat.set_shader_parameter("sprite_h", float(tex.get_height()))
		pmat.set_shader_parameter("grounding_strength", 0.30 if is_building else 0.24)
		pmat.set_shader_parameter("base_height", 0.14 if is_building else 0.15)
		if is_building:
			pmat.set_shader_parameter("ground_tint", Color(0.66, 0.58, 0.42))
		illustration.material = pmat
	node.add_child(illustration)
	if is_tree and height >= 120.0:
		canopy_nodes.append({"spr": illustration, "pos": pos, "w": sprite_width, "h": height})
	if is_tree and art.textures.has("grass_tuft"):
		# Tufos frontais abraçando a base do tronco para ancoragem pictórica ao solo
		var t_h := maxf(17.0, height * 0.11)
		for t_cfg: Array in [[Vector2(-10.0, 4.0), t_h * 0.92, false], [Vector2(8.0, 5.0), t_h * 0.84, true]]:
			var tuft: Sprite2D = art.sprite("grass_tuft", float(t_cfg[1]))
			tuft.position = t_cfg[0]
			tuft.flip_h = bool(t_cfg[2])
			tuft.modulate = Color(0.86, 0.93, 0.80, 0.92)
			node.add_child(tuft)
	elif is_building and art.textures.has("grass_tuft"):
		for b_cfg: Array in [[Vector2(-sprite_width * 0.36, 4.0), 20.0, false], [Vector2(sprite_width * 0.36, 4.0), 18.0, true]]:
			var btuft: Sprite2D = art.sprite("grass_tuft", float(b_cfg[1]))
			btuft.position = b_cfg[0]
			btuft.flip_h = bool(b_cfg[2])
			btuft.modulate = Color(0.86, 0.90, 0.76, 0.88)
			node.add_child(btuft)
	if solid > 0:
		var col_half_w := solid
		var depth := minf(62.0, height * 0.24)
		if key == "fallen_mossy_log":
			col_half_w = maxf(solid, sprite_width * 0.36)
			depth = 24.0
		var col := obstacle(node, col_half_w, depth)
		if site_key != "":
			site_obstacles[site_key] = col
	return node

func building_cabin(d: Array) -> Node2D:
	var center: Vector2 = d[0]
	var width := float(d[3]) * 2.0
	var inside := Node2D.new()
	display.add_child(inside)
	var o := HOME_ROOM_ORIGIN
	var skybox := Polygon2D.new()
	skybox.color = Color("#121710")
	skybox.z_index = -2
	skybox.polygon = PackedVector2Array([o + Vector2(-800, -720), o + Vector2(800, -720), o + Vector2(800, 480), o + Vector2(-800, 480)])
	soil_layer.add_child(skybox)
	inside.position = o
	inside.z_index = -1
	var room: Sprite2D = art.sprite("house_room", 400)
	room.name = "RoomArt"
	inside.add_child(room)
	for piece: Array in [
		[o + Vector2(0, -202), 310.0, 24.0],
		[o + Vector2(27, -184), 82.0, 18.0],
		[o + Vector2(-205, -10), 175.0, 12.0],
		[o + Vector2(205, -10), 175.0, 12.0],
		[o + Vector2(0, 4), 42.0, 10.0]]:
		var wall := Node2D.new()
		wall.position = piece[0]
		display.add_child(wall)
		obstacle(wall, piece[1], piece[2])
	for side_poly: PackedVector2Array in [
		PackedVector2Array([o + Vector2(-500, -240), o + Vector2(-296, -240), o + Vector2(-296, -208), o + Vector2(-408, 10), o + Vector2(-500, 10)]),
		PackedVector2Array([o + Vector2(293, -240), o + Vector2(500, -240), o + Vector2(500, 10), o + Vector2(407, 10), o + Vector2(293, -208)])]:
		var sbody := StaticBody2D.new()
		var scol := CollisionPolygon2D.new()
		scol.polygon = side_poly
		sbody.add_child(scol)
		display.add_child(sbody)
	var mat_outer := Polygon2D.new()
	mat_outer.color = Color("#4d351f", 0.88)
	mat_outer.polygon = PackedVector2Array([Vector2(-42, -26), Vector2(42, -26), Vector2(48, -8), Vector2(-48, -8)])
	inside.add_child(mat_outer)
	var mat_inner := Polygon2D.new()
	mat_inner.color = Color("#87653b", 0.82)
	mat_inner.polygon = PackedVector2Array([Vector2(-34, -23), Vector2(34, -23), Vector2(39, -11), Vector2(-39, -11)])
	inside.add_child(mat_inner)
	for weave_x: float in [-24.0, -8.0, 8.0, 24.0]:
		var mat_rib := Line2D.new()
		mat_rib.width = 1.4
		mat_rib.default_color = Color("#6e502d", 0.65)
		mat_rib.points = PackedVector2Array([Vector2(weave_x, -23), Vector2(weave_x * 1.12, -11)])
		inside.add_child(mat_rib)
	for w_mullion: PackedVector2Array in [
		PackedVector2Array([Vector2(-170.5, -328), Vector2(-166.5, -328), Vector2(-166.5, -268), Vector2(-170.5, -268)]),
		PackedVector2Array([Vector2(-201, -310), Vector2(-136, -310), Vector2(-136, -306), Vector2(-201, -306)]),
		PackedVector2Array([Vector2(-201, -288), Vector2(-136, -288), Vector2(-136, -284), Vector2(-201, -284)])
	]:
		var mbar := Polygon2D.new()
		mbar.color = Color("#3c2718")
		mbar.polygon = w_mullion
		inside.add_child(mbar)
	var bed_floor_sh: Sprite2D = art.ground_shadow(112.0, 26.0)
	bed_floor_sh.position = Vector2(262.0, -124.0)
	bed_floor_sh.modulate = Color(0.04, 0.03, 0.02, 0.86)
	inside.add_child(bed_floor_sh)
	indoor_light_shaft = Polygon2D.new()
	indoor_light_shaft.polygon = PackedVector2Array([
		Vector2(-200, -268), Vector2(-137, -268),
		Vector2(-128, -74), Vector2(-216, -74)
	])
	indoor_light_shaft.vertex_colors = PackedColorArray([
		Color(1.0, 0.90, 0.64, 0.12), Color(1.0, 0.90, 0.64, 0.12),
		Color(1.0, 0.85, 0.52, 0.0), Color(1.0, 0.85, 0.52, 0.0)
	])
	var shaft_mat := CanvasItemMaterial.new()
	shaft_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	indoor_light_shaft.material = shaft_mat
	inside.add_child(indoor_light_shaft)
	inside.visible = true

	var extent := width / 2.0 - 10.0
	var door := -63.0
	doorways["home"] = door
	var opening := 34.0
	var left := door - opening + extent
	var right := extent - door - opening
	var walls := [
		[Vector2(0, -68), extent, 68.0],
		[Vector2(-extent + 6, 0), 6.0, 68.0],
		[Vector2(extent - 6, 0), 6.0, 68.0],
		[Vector2(-extent + left / 2.0, 0), left / 2.0, 14.0],
		[Vector2(extent - right / 2.0, 0), right / 2.0, 14.0]
	]
	for piece: Array in walls:
		var wall := Node2D.new()
		wall.position = center + piece[0]
		display.add_child(wall)
		obstacle(wall, piece[1], piece[2])
	var front := place(d[1], center, d[2])
	roofs["home"] = front
	interiors["home"] = inside
	cabin_lantern_glow = Sprite2D.new()
	cabin_lantern_glow.texture = _make_glow_texture()
	var clan_mat := CanvasItemMaterial.new()
	clan_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	clan_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	cabin_lantern_glow.material = clan_mat
	cabin_lantern_glow.scale = Vector2(2.6, 1.8)
	cabin_lantern_glow.modulate = Color(1.0, 0.80, 0.42, 0.88)
	cabin_lantern_glow.position = center + Vector2(-95, -52)
	cabin_lantern_glow.visible = false
	soil_layer.add_child(cabin_lantern_glow)
	return front

func inside_building(key: String, viewer: Vector2) -> bool:
	if key == "home":
		return HOME_FLOOR_RECT.has_point(viewer)
	return false

func zone_for_point(p: Vector2) -> String:
	if HOME_FLOOR_RECT.has_point(p):
		return "home"
	if ZONE_RECTS["varzea"].has_point(p):
		return "varzea"
	if ZONE_RECTS["costa"].has_point(p):
		return "costa"
	return "mata"

func zone_bounds(p: Vector2) -> Rect2:
	var z := zone_for_point(p)
	if z == "home":
		return HOME_FLOOR_RECT
	var zr: Rect2 = ZONE_RECTS.get(z, ZONE_RECTS["mata"])
	return Rect2(zr.position + Vector2(28.0, 36.0), zr.size - Vector2(56.0, 72.0))

func find_nearest_free_spot(pos: Vector2, placed_stations: Dictionary, max_dist: float = 140.0) -> String:
	var best_k := ""
	var best_d := max_dist
	for sk: String in STATION_BUILD_SPOTS:
		if placed_stations.has(sk):
			continue
		var d := pos.distance_to(STATION_BUILD_SPOTS[sk])
		if d < best_d:
			best_d = d
			best_k = sk
	return best_k

func can_place_world_object(p: Vector2, min_dist: float = 56.0, allow_indoor: bool = false) -> bool:
	if HOME_FLOOR_RECT.has_point(p):
		if not allow_indoor or p.distance_to(HOME_ENTRY) < min_dist: return false
	var zb := zone_bounds(p)
	if not zb.grow(-24.0).has_point(p):
		return false
	var z := zone_for_point(p)
	if in_water(p) or fishing_bank(p, false): return false
	if z == "mata":
		if Rect2(215, 235, 305, 165).has_point(p): return false
		if _dist_to_trails(p) < 38.0: return false
	for k: String in anchors:
		if visuals.has(k) and not visuals[k].visible: continue
		if p.distance_to(anchors[k]) < min_dist:
			return false
	for fk: String in dyn_camp_nodes:
		if p.distance_to(dyn_camp_nodes[fk].position) < min_dist:
			return false
	for sk: String in dyn_station_nodes:
		if p.distance_to(dyn_station_nodes[sk].position) < min_dist:
			return false
	return true

func reveal_rooms(viewer: Vector2, delta: float) -> void:
	for hut: Sprite2D in hut_reveals:
		var local_feet := viewer - hut.global_position
		var size := hut.texture.get_size() * hut.scale
		var covered := local_feet.y <= 0 and local_feet.y >= -size.y * 0.98 and absf(local_feet.x) < size.x * 0.52
		var material := hut.material as ShaderMaterial
		var previous: float = hut_reveals[hut]
		var reveal := move_toward(previous, 1.0 if covered else 0.0, delta * 5.0)
		if reveal > 0.0:
			material.set_shader_parameter("viewer", viewer)
		if reveal != previous:
			hut_reveals[hut] = reveal
			material.set_shader_parameter("reveal", reveal)
	if roofs.has("home"):
		var inside := inside_building("home", viewer)
		var relative: Vector2 = viewer - SITES.home[0]
		var roof: Node2D = roofs["home"]
		var ill := roof.get_node("Illustration") as Sprite2D
		var height: float = SITES.home[2]
		var half_width := height * ill.texture.get_width() / ill.texture.get_height() * 0.5
		var behind := relative.y <= 0 and relative.y >= -height and absf(relative.x) <= half_width + 9.0
		var opacity := 0.40 if behind else 1.0
		roof.modulate.a = move_toward(roof.modulate.a, opacity, delta * 5.0)
		interiors["home"].visible = inside

func _terrain_material(bank_sheet: String = "") -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://systems/terrain_blend.gdshader")
	material.set_shader_parameter("low_grass", preload("res://assets/capim_baixo.webp"))
	if riverbanks.has(bank_sheet):
		var rows: Array = riverbanks[bank_sheet]
		var contour := Image.create_empty(1, rows.size(), false, Image.FORMAT_RGF)
		for y in range(rows.size()):
			contour.set_pixel(0, y, Color(float(rows[y][0]) / 400, float(rows[y][1]) / 400, 0))
		material.set_shader_parameter("bank_edges", ImageTexture.create_from_image(contour))
		material.set_shader_parameter("painted_river", true)
	return material

func build(root: Node2D, atlas: RefCounted) -> void:
	art = atlas
	_build_sampled_trails()
	var ground := Sprite2D.new()
	ground.texture = preload("res://assets/ground.webp")
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground.centered = false
	ground.scale = Vector2(1536, 1024) / ground.texture.get_size()
	ground.material = _terrain_material()
	root.add_child(ground)

	var clearing := Sprite2D.new()
	clearing.texture = preload("res://assets/clearing.webp")
	clearing.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clearing.centered = false
	clearing.position.x = 1280
	clearing.scale = Vector2(WORLD_SIZE.x - 1280.0, 1024.0) / clearing.texture.get_size()
	var clear_mat := _terrain_material("clearing")
	clear_mat.set_shader_parameter("fade_left", 0.055)
	clearing.material = clear_mat
	root.add_child(clearing)

	var south := Sprite2D.new()
	south.texture = preload("res://assets/baixada.webp")
	south.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	south.centered = false
	south.position.y = 850
	south.scale = Vector2(WORLD_SIZE.x, WORLD_SIZE.y - 850.0) / south.texture.get_size()
	var south_mat := _terrain_material("baixada")
	south_mat.set_shader_parameter("fade_top", 0.045)
	south_mat.set_shader_parameter("force_opaque_after_top", 0.06)
	south.material = south_mat
	root.add_child(south)

	var varzea_ground := Sprite2D.new()
	varzea_ground.texture = preload("res://assets/varzea_ground.webp")
	varzea_ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	varzea_ground.centered = false
	varzea_ground.position = ZONE_RECTS["varzea"].position
	varzea_ground.scale = ZONE_RECTS["varzea"].size / varzea_ground.texture.get_size()
	varzea_ground.material = _terrain_material("varzea_ground")
	root.add_child(varzea_ground)

	var costa_ground := Sprite2D.new()
	costa_ground.texture = preload("res://assets/costa_ground.webp")
	costa_ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	costa_ground.centered = false
	costa_ground.position = ZONE_RECTS["costa"].position
	costa_ground.scale = ZONE_RECTS["costa"].size / costa_ground.texture.get_size()
	costa_ground.material = _terrain_material("costa_ground")
	root.add_child(costa_ground)

	root.add_child(soil_layer)

	display = Node2D.new()
	display.y_sort_enabled = true
	root.add_child(display)

	road_corridors = []

	for key: String in SITES:
		var d: Array = SITES[key]
		if key == "home":
			visuals[key] = building_cabin(d)
		else:
			visuals[key] = place(d[1], d[0], d[2], d[3], key)
		anchors[key] = d[0] + Vector2(doorways.get(key, 0), 14)
		var tex: Texture2D = art.textures[d[1]]
		var size := tex.get_size() * float(d[2]) / tex.get_height()
		scenery_reservations.append(Rect2(d[0] - Vector2(size.x / 2.0, size.y), size).grow(6))

	book_glint = Polygon2D.new()
	book_glint.color = Color("#ffe885", 0.85)
	book_glint.polygon = PackedVector2Array([Vector2(0, -10), Vector2(4, -3), Vector2(10, 0), Vector2(4, 3), Vector2(0, 10), Vector2(-4, 3), Vector2(-10, 0), Vector2(-4, -3)])
	book_glint.position = Vector2(0, -44)
	visuals["forest_book"].add_child(book_glint)

	if visuals.has("table"):
		table_feast_sprite = art.sprite("tacaca_bowl", 28)
		table_feast_sprite.position = Vector2(0, -48)
		table_feast_sprite.visible = false
		visuals["table"].add_child(table_feast_sprite)
		table_feast_label = Label.new()
		table_feast_label.position = Vector2(-14, -74)
		table_feast_label.add_theme_font_size_override("font_size", 12)
		table_feast_label.add_theme_color_override("font_color", Color("#ffdf7a"))
		table_feast_label.add_theme_color_override("font_outline_color", Color("#1e1208"))
		table_feast_label.add_theme_constant_override("outline_size", 3)
		table_feast_label.visible = false
		visuals["table"].add_child(table_feast_label)

	_build_indigenous_village()
	_build_igarape()
	_build_biodiversity()
	_build_varzea_zone()
	_build_costa_zone()
	_build_station_spots()

func _add_gather_site(key: String, sprite_key: String, pos: Vector2, height: float, solid: float = 10.0) -> void:
	visuals[key] = place(sprite_key, pos, height, solid, key)
	var ill := visuals[key].get_node_or_null("Illustration") as Sprite2D
	if ill:
		gather_illustrations[key] = ill
	anchors[key] = pos + Vector2(0, 14)

func _build_forage_patches(zone: String) -> void:
	var origin: Vector2 = ZONE_RECTS[zone].position
	for patch: Array in FORAGE_PATCHES[zone]:
		_add_gather_site(patch[0], patch[1], origin + Vector2(patch[2]), patch[3], patch[4])

func _build_station_spots() -> void:
	for sk: String in STATION_BUILD_SPOTS:
		var pos: Vector2 = STATION_BUILD_SPOTS[sk]
		var pad := Sprite2D.new()
		pad.texture = _make_moss_texture()
		pad.position = pos + Vector2(0, 4)
		pad.scale = Vector2(1.25, 0.72)
		pad.modulate = Color(0.92, 0.90, 0.80, 0.45)
		soil_layer.add_child(pad)

		var marker := Node2D.new()
		marker.position = pos
		display.add_child(marker)
		if art.textures.has("mossy_boulder_1"):
			var stone_l: Sprite2D = art.sprite("mossy_boulder_1", 13)
			stone_l.position = Vector2(-18, 4)
			stone_l.modulate = Color(0.86, 0.88, 0.80, 0.78)
			marker.add_child(stone_l)
			var stone_r: Sprite2D = art.sprite("mossy_boulder_2", 12)
			stone_r.position = Vector2(18, 4)
			stone_r.modulate = Color(0.86, 0.88, 0.80, 0.78)
			marker.add_child(stone_r)
		if art.textures.has("grass_tuft"):
			for tcfg: Array in [[Vector2(-24, 5), 16.0, false], [Vector2(24, 4), 15.0, true]]:
				var tuft: Sprite2D = art.sprite("grass_tuft", float(tcfg[1]))
				tuft.position = tcfg[0]
				tuft.flip_h = bool(tcfg[2])
				tuft.modulate = Color(0.90, 0.96, 0.84, 0.88)
				marker.add_child(tuft)
		station_spot_markers[sk] = marker
		anchors[sk] = pos + Vector2(0, 12)

func _build_varzea_zone() -> void:
	var vo := ZONE_RECTS["varzea"].position  # (6000, 0)
	_build_forage_patches("varzea")

	# Pequenos roçados agrupam as touceiras em torno do ponto de colheita.
	for row: Array in [
		["crop_feijao", "bean", [[-53, -20, 40], [44, -14, 49], [-75, 13, 36], [66, 18, 34]]],
		["crop_milho_branco", "milho_branco_roca", [[-53, 17, 80], [52, -15, 74]]],
		["crop_cana_1", "sugarcane_real", [[-46, -22, 97], [57, 12, 106]]],
	]:
		var center: Vector2 = visuals[row[0]].position
		var foliage: Array[Sprite2D] = []
		for offset: Array in row[2]:
			var plant := place(row[1], center + Vector2(offset[0], offset[1]), offset[2])
			var leaves := plant.get_node("Illustration") as Sprite2D
			leaves.flip_h = offset[0] < 0
			foliage.append(leaves)
		crop_clumps[row[0]] = foliage

	# Pastagem rústica SW em área gramada a oeste da trilha principal
	for f_cfg: Array in [
		[Vector2(440, 1255), false], [Vector2(500, 1255), false],
		[Vector2(408, 1312), false], [Vector2(534, 1312), true],
		[Vector2(436, 1372), false]
	]:
		var fnode := place("pasture_fence", vo + f_cfg[0], 54, 18)
		var fill := fnode.get_node_or_null("Illustration") as Sprite2D
		if fill:
			fill.flip_h = bool(f_cfg[1])
	_add_gather_site("curral_vaca", "cow", vo + Vector2(465, 1322), 84, 16)
	_add_gather_site("curral_galinheiro", "hen", vo + Vector2(495, 1356), 26, 8)
	curral_bases["curral_vaca"] = vo + Vector2(465, 1322)
	curral_bases["curral_galinheiro"] = vo + Vector2(495, 1356)
	# Barreiro entre a pastagem e a mata. A lama fica sob os cascos e os pés do jogador.
	var mud := Sprite2D.new()
	mud.texture = preload("res://assets/barreiro.webp")
	mud.position = vo + Vector2(965, 1390)
	mud.scale = Vector2.ONE * 330.0 / mud.texture.get_width()
	soil_layer.add_child(mud)
	anchors["boar_tracks"] = mud.position + Vector2(0, 42)
	place("acai_tree", vo + Vector2(854, 1362), 190, 16)
	place("heliconia_clump", vo + Vector2(823, 1378), 58)
	place("tropical_bush_2", vo + Vector2(1045, 1315), 62)
	place("grass_tuft", vo + Vector2(1006, 1460), 23)
	place("mossy_boulder_2", vo + Vector2(871, 1450), 31, 8)
	_add_gather_site("curral_boi", "bull_pasture", vo + Vector2(505, 1286), 90, 14)
	curral_bases["curral_boi"] = vo + Vector2(505, 1286)

	# Pedras, água fresca do riacho e mata selvagem natural em moldura orgânica
	var ptex := _make_paddy_texture()
	for arroz_k: String in ["crop_arroz_1", "crop_arroz_2"]:
		if visuals.has(arroz_k):
			var paddy := Sprite2D.new()
			paddy.texture = ptex
			paddy.position = visuals[arroz_k].position + Vector2(0, 4)
			paddy.scale = Vector2(1.48, 1.16) if arroz_k == "crop_arroz_1" else Vector2(1.62, 1.12)
			if arroz_k == "crop_arroz_2":
				paddy.rotation = 0.08
			soil_layer.add_child(paddy)
	var arroz2_ill := visuals["crop_arroz_2"].get_node_or_null("Illustration") as Sprite2D
	if arroz2_ill:
		arroz2_ill.flip_h = true
		arroz2_ill.scale *= Vector2(0.88, 1.08)
		arroz2_ill.rotation = -0.04
	if visuals.has("crop_arroz_1"):
		place("grass_tuft", visuals["crop_arroz_1"].position + Vector2(-24, 8), 20)
	if visuals.has("crop_arroz_2"):
		place("grass_tuft", visuals["crop_arroz_2"].position + Vector2(26, 6), 22)
	# Áreas alagáveis sazonais na margem oeste do igarapé da várzea
	varzea_flood_pools.clear()
	for pool_cfg: Array in [
		[Vector2(1955, 470), Vector2(1.45, 0.95), 0.12],
		[Vector2(1965, 910), Vector2(1.65, 1.10), -0.18],
		[Vector2(1945, 1140), Vector2(1.35, 0.90), 0.24]
	]:
		var fpool := Sprite2D.new()
		fpool.texture = ptex
		fpool.position = vo + pool_cfg[0]
		fpool.scale = pool_cfg[1]
		fpool.rotation = float(pool_cfg[2])
		fpool.modulate = Color(0.68, 0.88, 0.86, 0.72)
		soil_layer.add_child(fpool)
		varzea_flood_pools.append(fpool)
	_add_gather_site("varzea_pedra", "mossy_boulder_1", vo + Vector2(1740, 1220), 68, 22)
	_add_gather_site("varzea_pedra_oeste", "mossy_boulder_2", vo + Vector2(435, 815), 58, 18)
	var water_v := Node2D.new()
	water_v.position = vo + Vector2(2040, 850)
	display.add_child(water_v)
	visuals["water_varzea"] = water_v
	anchors["water_varzea"] = water_v.position

	# Árvores, arbustos e troncos formando clareiras orgânicas (mantendo saídas oeste/sul e marcos livres)
	for tp: Array in [
		["acai_tree", Vector2(210, 240), 198, 18],
		["samauma", Vector2(310, 560), 312, 26],
		["pequi_tree", Vector2(240, 1180), 188, 20],
		["mango", Vector2(310, 1580), 185, 18],
		["castanha_tree", Vector2(1080, 175), 214, 22],
		["acai_tree", Vector2(1580, 195), 196, 18],
		["pequi_tree", Vector2(1890, 265), 182, 18],
		["mango", Vector2(1180, 1610), 192, 18],
		["castanha_tree", Vector2(1915, 1580), 210, 22],
		["acerola_tree", Vector2(1820, 1545), 165, 16],
		["banana", Vector2(395, 1185), 152, 16],
		["banana", Vector2(575, 735), 158, 16],
		["buriti", Vector2(1195, 555), 228, 18],
		["banana", Vector2(1055, 575), 138, 14],
		["cupuacu_maduro", Vector2(885, 432), 160, 17],
		["acai_tree", Vector2(664, 875), 187, 14],
		["buriti", Vector2(1580, 420), 218, 18],
		["acai_tree", Vector2(1690, 470), 192, 16],
		["castanha_tree", Vector2(2265, 455), 216, 20],
		["buriti", Vector2(2320, 645), 224, 18],
		["acai_tree", Vector2(2245, 785), 196, 16]
	]:
		place(tp[0], vo + tp[1], tp[2], tp[3])
	for bp: Array in [
		["heliconia_clump", Vector2(410, 745), 90, 0],
		["tropical_bush_1", Vector2(540, 1015), 96, 0],
		["tropical_bush_2", Vector2(1265, 625), 98, 0],
		["heliconia_clump", Vector2(1615, 865), 92, 0],
		["fallen_mossy_log", Vector2(1120, 1425), 74, 16],
		["mossy_boulder_2", Vector2(1865, 1345), 56, 18],
		["tropical_bush_1", Vector2(1425, 1650), 102, 0],
		["heliconia_clump", Vector2(552, 747), 54, 0],
		["grass_tuft", Vector2(595, 744), 24, 0],
		["tropical_bush_2", Vector2(1222, 565), 55, 0],
		["grass_tuft", Vector2(873, 449), 25, 0],
		["heliconia_clump", Vector2(917, 442), 49, 0],
		["tropical_bush_1", Vector2(624, 859), 62, 0],
		["grass_tuft", Vector2(681, 884), 24, 0],
		["tropical_bush_1", Vector2(1625, 485), 76, 0],
		["heliconia_clump", Vector2(1735, 495), 64, 0],
		["fallen_mossy_log", Vector2(1555, 635), 70, 14],
		["tropical_bush_2", Vector2(1620, 815), 78, 0],
		["mossy_boulder_1", Vector2(1760, 415), 44, 14],
		["heliconia_clump", Vector2(2205, 515), 68, 0],
		["tropical_bush_1", Vector2(2295, 540), 84, 0],
		["tropical_bush_2", Vector2(2220, 695), 72, 0],
		["mossy_boulder_2", Vector2(2195, 615), 46, 14],
		["heliconia_clump", Vector2(2285, 835), 66, 0],
		["grass_tuft", Vector2(1650, 475), 24, 0],
		["grass_tuft", Vector2(2190, 470), 25, 0],
		["grass_tuft", Vector2(2210, 745), 23, 0],
		["grass_tuft", Vector2(2195, 845), 24, 0]
	]:
		place(bp[0], vo + bp[1], bp[2], bp[3])
	for vl: Array in [
		["vitoria_folha", Vector2(2124, 490), 28, false],
		["vitoria_broto", Vector2(2163, 960), 25, true],
		["vitoria_flor", Vector2(2157, 1020), 28, false]
	]:
		var vspr: Sprite2D = art.sprite(vl[0], vl[2])
		vspr.position = vo + vl[1]
		vspr.flip_h = bool(vl[3])
		soil_layer.add_child(vspr)

func _build_costa_zone() -> void:
	var co := ZONE_RECTS["costa"].position  # (9600, 0)
	_build_forage_patches("costa")
	_add_gather_site("costa_coco_1", "coconut_palm", co + Vector2(640, 460), 276, 20)
	_add_gather_site("costa_coco_2", "coconut_palm", co + Vector2(440, 960), 276, 20)
	_add_gather_site("costa_dende_1", "dende_palm", co + Vector2(1060, 520), 268, 20)
	_add_gather_site("costa_dende_2", "dende_palm", co + Vector2(760, 1020), 268, 20)
	_add_gather_site("costa_sal", "sea_salt_rock", co + Vector2(1290, 950), 68, 20)
	var sal_ill := gather_illustrations.get("costa_sal") as Sprite2D
	if sal_ill:
		sal_ill.modulate = Color(0.95, 0.94, 0.90)
	_add_gather_site("costa_camarao", "shrimp_trap", co + Vector2(1425, 835), 34, 10)
	_add_gather_site("costa_peixe", "build_stake", co + Vector2(1560, 565), 68, 22)
	anchors["costa_peixe"] = co + Vector2(1518, 578)
	var pen_rip := Polygon2D.new()
	var pr_pts := PackedVector2Array()
	for ri in range(20):
		var ra := float(ri) * TAU / 20.0
		pr_pts.append(Vector2(cos(ra) * 54.0, sin(ra) * 18.0 - 2.0))
	pen_rip.polygon = pr_pts
	pen_rip.color = Color("#9ad0c6", 0.34)
	pen_rip.z_index = -1
	visuals["costa_peixe"].add_child(pen_rip)
	var pen_sh := visuals["costa_peixe"].get_node_or_null("Shadow") as Sprite2D
	if pen_sh:
		pen_sh.visible = false

	# Trapiche rústico ancorado firmemente à margem arenosa da foz até águas fundas
	_add_pier_water_shadow(PackedVector2Array([
		Vector2(11172, 730), Vector2(11358, 676), Vector2(11402, 708), Vector2(11220, 766)
	]))
	var foz_pier_spr: Sprite2D = art.sprite("foz_pier", 148.0)
	foz_pier_spr.scale.x *= 1.24
	foz_pier_spr.position = Vector2(11262, 785)
	soil_layer.add_child(foz_pier_spr)
	var foz_rails := StaticBody2D.new()
	for fseg_pts: Array in [
		[Vector2(11130, 718), Vector2(11334, 662)],
		[Vector2(11334, 662), Vector2(11386, 694)],
		[Vector2(11185, 756), Vector2(11386, 694)]
	]:
		var fseg := SegmentShape2D.new()
		fseg.a = fseg_pts[0]
		fseg.b = fseg_pts[1]
		var fcol := CollisionShape2D.new()
		fcol.shape = fseg
		foz_rails.add_child(fcol)
	display.add_child(foz_rails)
	var foz_pier_node := Node2D.new()
	foz_pier_node.position = Vector2(11250, 706)
	display.add_child(foz_pier_node)
	visuals["foz_pier"] = foz_pier_node
	anchors["foz_pier"] = foz_pier_node.position
	var salt_beds := place("salt_drying_beds", co + Vector2(1225, 965), 62.0, 18.0)
	var sb_ill := salt_beds.get_node_or_null("Illustration") as Sprite2D
	if sb_ill:
		sb_ill.modulate = Color(0.88, 0.85, 0.78)

	place("wooden_canoe", co + Vector2(1615, 910), 80, 12)
	place("heliconia_clump", co + Vector2(540, 620), 90, 0)
	place("heliconia_clump", co + Vector2(1175, 585), 82, 0)
	place("tropical_bush_1", co + Vector2(360, 740), 96, 0)
	place("tropical_bush_2", co + Vector2(980, 1180), 104, 0)
	var c_log := place("fallen_mossy_log", co + Vector2(655, 795), 72, 16)
	var c_log_ill := c_log.get_node_or_null("Illustration") as Sprite2D
	if c_log_ill:
		c_log_ill.flip_h = true
	place("mossy_boulder_1", co + Vector2(890, 415), 54, 16)
	place("tropical_bush_1", co + Vector2(804, 691), 52)
	place("grass_tuft", co + Vector2(858, 687), 26)
	place("grass_tuft", co + Vector2(1309, 575), 20)
	place("tropical_bush_2", co + Vector2(920, 425), 82, 0)
	place("heliconia_clump", co + Vector2(1290, 445), 72, 0)
	place("mossy_boulder_2", co + Vector2(1355, 455), 46, 12)
	place("grass_tuft", co + Vector2(1335, 425), 23, 0)
	place("grass_tuft", co + Vector2(1080, 535), 24, 0)
	place("grass_tuft", co + Vector2(755, 445), 22, 0)

	# Coastal edge palms (keeping NW exit corridor open)
	for cp: Array in [
		["coconut_palm", Vector2(260, 620), 272, 18],
		["acai_tree", Vector2(240, 1160), 232, 18],
		["coconut_palm", Vector2(640, 1340), 276, 18],
		["coconut_palm", Vector2(836, 680), 274, 18],
		["coconut_palm", Vector2(730, 430), 278, 18],
		["dende_palm", Vector2(1310, 415), 268, 18]
	]:
		place(cp[0], co + cp[1], cp[2], cp[3])

func _build_simple_campfire(key: String, pos: Vector2) -> void:
	# Marcador discreto no chão antes de construir (terra limpa + gravetos cruzados, sem sombra redonda)
	var marker := Node2D.new()
	marker.position = pos - Vector2(0, 6)
	var ring := Line2D.new()
	ring.width = 1.6
	ring.default_color = Color("#6b5132", 0.50)
	for ri in range(17):
		var a := TAU * float(ri) / 16.0
		ring.add_point(Vector2(cos(a) * 16.0, sin(a) * 9.5))
	marker.add_child(ring)
	for tw: Array in [[Vector2(-9, 3), Vector2(9, -3)], [Vector2(-7, -4), Vector2(8, 3)]]:
		var ln := Line2D.new()
		ln.width = 2.4
		ln.default_color = Color("#5b3e24", 0.78)
		ln.points = PackedVector2Array(tw)
		marker.add_child(ln)
	soil_layer.add_child(marker)
	campfire_markers[key] = marker

func _sample_catmull_rom(pts: Array, subs: int = 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	if pts.size() < 3:
		for pt: Vector2 in pts:
			out.append(pt)
		return out
	var ext: Array[Vector2] = [pts[0]]
	for pt: Vector2 in pts:
		ext.append(pt)
	ext.append(pts[pts.size() - 1])
	for i in range(1, ext.size() - 2):
		var p0: Vector2 = ext[i - 1]
		var p1: Vector2 = ext[i]
		var p2: Vector2 = ext[i + 1]
		var p3: Vector2 = ext[i + 2]
		for s in range(subs):
			var t := float(s) / float(subs)
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			out.append(p)
	out.append(pts[pts.size() - 1])
	return out

func _build_sampled_trails() -> void:
	_sampled_trails.clear()
	for poly: Array in TRAIL_POLYLINES:
		_sampled_trails.append(_sample_catmull_rom(poly, 8))

func _dist_to_poly(pos: Vector2, pts: Array) -> float:
	var best := 1e9
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var closest := Geometry2D.get_closest_point_to_segment(pos, a, b)
		best = minf(best, pos.distance_to(closest))
	return best

func _dist_to_trails(pos: Vector2) -> float:
	if _sampled_trails.is_empty():
		_build_sampled_trails()
	var best := 1e9
	for sp: PackedVector2Array in _sampled_trails:
		for i in range(sp.size() - 1):
			var closest := Geometry2D.get_closest_point_to_segment(pos, sp[i], sp[i + 1])
			best = minf(best, pos.distance_to(closest))
	return best

func _in_river(pos: Vector2, margin: float = 18.0) -> bool:
	var d_spine := _dist_to_poly(pos, RIVER_SPINE)
	var cove_dist := Vector2((pos.x - 2375.0) * 0.92, (pos.y - 1265.0) * 1.15).length() - 62.0
	return minf(d_spine, cove_dist) < (210.0 + margin)

func water_direction(pos: Vector2, wading: bool) -> Vector2:
	if inside_building("home", pos) or in_water(pos) != wading: return Vector2.ZERO
	for i in range(12):
		var direction := Vector2.RIGHT.rotated(i * TAU / 12.0)
		if in_water(pos + direction * (50.0 if wading else 64.0)) != wading:
			return -direction if wading else direction
	return Vector2.ZERO

func fishing_bank(pos: Vector2, wading: bool) -> bool:
	return water_direction(pos, wading) != Vector2.ZERO

func fishing_cast(pos: Vector2, wading: bool) -> Vector2:
	if wading:
		var direction := water_direction(pos, true)
		if direction == Vector2.ZERO: return Vector2.ZERO
		for distance: float in [36.0, 24.0, 12.0]:
			var spot := pos + direction * distance
			if in_water(spot): return spot
		return Vector2.ZERO

	# Do trapiche (clareira ou foz), a linha precisa passar da ponta do deque.
	var pier: Vector2 = anchors.get("pier", Vector2.INF)
	if pos.distance_to(pier) <= 68.0 and not in_water(pos):
		var pool := Vector2(2320, 1255)
		if in_water(pool): return pool
	var foz_pier: Vector2 = anchors.get("foz_pier", Vector2.INF)
	if pos.distance_to(foz_pier) <= 68.0 and not in_water(pos):
		var fpool := Vector2(11420, 700)
		if in_water(fpool): return fpool
	if inside_building("home", pos) or in_water(pos): return Vector2.ZERO
	for distance: float in [64.0, 48.0, 32.0, 16.0]:
		for i in range(12):
			var spot := pos + Vector2.RIGHT.rotated(i * TAU / 12.0) * distance
			if in_water(spot): return spot
	return Vector2.ZERO

func in_water(pos: Vector2) -> bool:
	if inside_building("home", pos):
		return false
	if PIER_BOUNDS.has_point(pos) and Geometry2D.is_point_in_polygon(pos, pier_floor):
		return false
	if BRIDGE_BOUNDS.has_point(pos) and Geometry2D.is_point_in_polygon(pos, bridge_floor):
		return false
	if FOZ_PIER_BOUNDS.has_point(pos) and Geometry2D.is_point_in_polygon(pos, foz_pier_floor):
		return false
	var zone := zone_for_point(pos)
	var bounds: Rect2 = ZONE_RECTS.get(zone, Rect2())
	if not bounds.has_point(pos): return false
	var sheet := zone + "_ground"
	if zone == "mata":
		if pos.y >= 882:
			sheet = "baixada"
			bounds = Rect2(0, 850, WORLD_SIZE.x, WORLD_SIZE.y - 850)
		else:
			sheet = "clearing"
			bounds = Rect2(1280, 0, WORLD_SIZE.x - 1280, 1024)
			if not bounds.has_point(pos): return false
	var uv := (pos - bounds.position) / bounds.size
	var rows: Array = riverbanks[sheet]
	var row := clampf(uv.y * rows.size() - 0.5, 0, rows.size() - 1)
	var a: Array = rows[floori(row)]
	var b: Array = rows[ceili(row)]
	var x := uv.x * 400.0
	return x >= lerpf(a[0], b[0], fmod(row, 1)) and x < lerpf(a[1], b[1], fmod(row, 1))

func _is_clear_for_scenery(pos: Vector2, min_anchor_dist: float = 68.0, min_trail_dist: float = 54.0, allow_river_bank: bool = false) -> bool:
	if not BOUNDS.grow(-18.0).has_point(pos): return false
	if not allow_river_bank and (_in_river(pos, 18.0) or in_water(pos) or in_water(pos + Vector2(20, 0)) or in_water(pos - Vector2(20, 0))): return false
	if pos.distance_to(SPAWN) < min_anchor_dist: return false
	if pos.distance_to(HOME_PORCH) < min_anchor_dist: return false
	if Rect2(370, 580, 465, 215).has_point(pos): return false
	if Rect2(215, 250, 350, 295).has_point(pos): return false
	if Rect2(1655, 445, 245, 175).has_point(pos): return false
	if Rect2(1960, 340, 520, 540).has_point(pos): return false
	if Rect2(1240, 1475, 290, 90).has_point(pos): return false
	for sk: String in STATION_BUILD_SPOTS:
		if pos.distance_to(STATION_BUILD_SPOTS[sk]) < 62.0: return false
	for res: Rect2 in scenery_reservations:
		if res.has_point(pos): return false
	for k: String in anchors:
		if k in HOME_INDOOR: continue
		if pos.distance_to(anchors[k]) < min_anchor_dist: return false
	if _dist_to_trails(pos) < min_trail_dist: return false
	return true

func _add_campfire_smoke(fire_node: Node2D, lit_now: bool) -> CPUParticles2D:
	var smoke := CPUParticles2D.new()
	smoke.texture = art.soft_dot_texture()
	smoke.position = Vector2(0, -34)
	smoke.amount = 6
	smoke.lifetime = 1.65
	smoke.direction = Vector2(0.15, -1.0)
	smoke.spread = 18.0
	smoke.gravity = Vector2(2, -16)
	smoke.initial_velocity_min = 10.0
	smoke.initial_velocity_max = 18.0
	smoke.scale_amount_min = 3.5
	smoke.scale_amount_max = 6.5
	smoke.color = Color(0.84, 0.80, 0.74, 0.24)
	smoke.emitting = lit_now
	fire_node.add_child(smoke)
	return smoke

func _build_indigenous_village() -> void:
	for hut_cfg: Array in [
		["village_hut", Vector2(2105, 360), 216, 78, true, Color(0.95, 0.93, 0.89)],
		["village_hut", Vector2(2385, 425), 236, 86, false, Color(1.0, 0.98, 0.94)],
		["village_hut", Vector2(2330, 815), 204, 70, true, Color(0.92, 0.94, 0.88)]
	]:
		var hnode := place(hut_cfg[0], hut_cfg[1], hut_cfg[2], hut_cfg[3])
		var htex: Texture2D = art.textures[hut_cfg[0]]
		var hsz := htex.get_size() * float(hut_cfg[2]) / htex.get_height()
		scenery_reservations.append(Rect2(Vector2(hut_cfg[1]) - Vector2(hsz.x * 0.5, hsz.y), hsz).grow(14))
		var hill := hnode.get_node_or_null("Illustration") as Sprite2D
		if hill:
			hill.modulate = hut_cfg[5]
			if bool(hut_cfg[4]):
				hill.flip_h = true
				var hsh := hnode.get_node_or_null("CastShadow") as Sprite2D
				if hsh: hsh.flip_h = true

	var village_fire := place("campfire_lit", Vector2(2195, 545), 54, 16)
	var v_unlit_mat := CanvasItemMaterial.new()
	v_unlit_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var vfire_ill := village_fire.get_node_or_null("Illustration") as Sprite2D
	if vfire_ill:
		vfire_ill.material = v_unlit_mat
	var vglow := Sprite2D.new()
	vglow.texture = _make_glow_texture()
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	vglow.material = add_mat
	vglow.scale = Vector2(5.4, 3.6)
	vglow.modulate = Color(1.0, 0.80, 0.38, 0.92)
	vglow.position = village_fire.position - Vector2(0, 14)
	soil_layer.add_child(vglow)
	var vsparks := CPUParticles2D.new()
	vsparks.texture = art.soft_dot_texture()
	vsparks.material = v_unlit_mat
	vsparks.position = Vector2(0, -28)
	vsparks.amount = 10
	vsparks.lifetime = 0.75
	vsparks.direction = Vector2.UP
	vsparks.spread = 26
	vsparks.gravity = Vector2(0, -40)
	vsparks.initial_velocity_min = 14
	vsparks.initial_velocity_max = 30
	vsparks.scale_amount_min = 1.4
	vsparks.scale_amount_max = 2.8
	vsparks.color = Color("#ffb347")
	village_fire.add_child(vsparks)
	_add_campfire_smoke(village_fire, true)

	# Bancos de tronco ao redor da fogueira, cerâmicas marajoaras e canto medicinal do Pajé
	place("village_log_bench_ew", Vector2(2195, 496), 34, 0)
	place("village_log_bench_ew", Vector2(2195, 594), 34, 0)
	place("village_log_bench_ns", Vector2(2126, 544), 56, 0)
	var r_bench := place("village_log_bench_ns", Vector2(2262, 546), 56, 0)
	var r_bench_ill := r_bench.get_node_or_null("Illustration") as Sprite2D
	if r_bench_ill:
		r_bench_ill.flip_h = true
	place("indigenous_pots", Vector2(2278, 466), 29, 10)
	place("indigenous_pots", Vector2(2012, 368), 27, 10)
	place("indigenous_pots", Vector2(2462, 435), 28, 10)
	place("village_log_bench_ew", Vector2(2525, 588), 34, 14)
	place("indigenous_pots", Vector2(2568, 578), 28, 10)
	place("fish_drying_rack", Vector2(2510, 675), 86, 18)
	place("paje_herb_space", Vector2(2415, 515), 78, 22)
	scenery_reservations.append(Rect2(2455, 540, 145, 165))

	# Roçado indígena comunitário decorativo na borda sudoeste da praça
	var v_bed: Sprite2D = art.sprite("tilled_bed", 44)
	v_bed.position = Vector2(1985, 675)
	soil_layer.add_child(v_bed)
	for cx_off: float in [-28.0, 0.0, 28.0]:
		place("cassava", Vector2(1985 + cx_off, 669), 40, 0)

	for npc_cfg: Array in [
		["healer", "healer", Vector2(2312, 528)],
		["elder", "cook", Vector2(2065, 478)],
		["craftsman", "weaver", Vector2(2125, 628)],
		["hunter_npc", "gardener", Vector2(1980, 548)]
	]:
		var key: String = npc_cfg[0]
		var spr_key: String = npc_cfg[1]
		visuals[key] = place(spr_key, npc_cfg[2], 88, 10)
		var ill := visuals[key].get_node("Illustration") as Sprite2D
		if ill: residents[key] = ill
		anchors[key] = npc_cfg[2] + Vector2(0, 14)

func _build_igarape() -> void:
	# Ponte rústica de madeira com sombra suave na água, estacas pintadas e cabeceiras ancoradas nas margens
	_add_pier_water_shadow(PackedVector2Array([
		Vector2(1690, 560), Vector2(1845, 484), Vector2(1895, 514), Vector2(1735, 606)
	]))
	place("mossy_boulder_1", Vector2(1618, 582), 32, 0)
	place("mossy_boulder_2", Vector2(1908, 472), 32, 0)
	for abut_tuft: Array in [
		[Vector2(1666, 588), 22.0, false],
		[Vector2(1708, 604), 20.0, true],
		[Vector2(1874, 512), 22.0, false],
		[Vector2(1846, 464), 19.0, true]
	]:
		var bt: Sprite2D = art.sprite("grass_tuft", float(abut_tuft[1]))
		bt.position = abut_tuft[0]
		bt.flip_h = bool(abut_tuft[2])
		bt.modulate = Color(0.84, 0.90, 0.76, 0.92)
		soil_layer.add_child(bt)
	var bridge_spr: Sprite2D = art.sprite("wooden_bridge", 175.0)
	bridge_spr.position = Vector2(1772, 608)
	soil_layer.add_child(bridge_spr)
	var bridge_rails := StaticBody2D.new()
	for bseg_pts: Array in [
		[Vector2(1672, 536), Vector2(1830, 460)],
		[Vector2(1716, 590), Vector2(1884, 496)]
	]:
		var bseg := SegmentShape2D.new()
		bseg.a = bseg_pts[0]
		bseg.b = bseg_pts[1]
		var bcol := CollisionShape2D.new()
		bcol.shape = bseg
		bridge_rails.add_child(bcol)
	display.add_child(bridge_rails)
	scenery_reservations.append(Rect2(1655, 445, 245, 175))

	# Trapiche assentado em soil_layer sobre a margem oeste da enseada do igarapé
	_add_pier_water_shadow(PackedVector2Array([
		Vector2(2090, 1272), Vector2(2248, 1196), Vector2(2310, 1222), Vector2(2142, 1318)
	]))
	var pier_spr: Sprite2D = art.sprite("pier_deck", 150)
	pier_spr.position = Vector2(2168, 1308)
	soil_layer.add_child(pier_spr)

	var pier_rails := StaticBody2D.new()
	for seg_pts: Array in [
		[Vector2(2047, 1265), Vector2(2218, 1181)],
		[Vector2(2218, 1181), Vector2(2286, 1205)],
		[Vector2(2110, 1304), Vector2(2286, 1205)]
	]:
		var seg := SegmentShape2D.new()
		seg.a = seg_pts[0]
		seg.b = seg_pts[1]
		var col := CollisionShape2D.new()
		col.shape = seg
		pier_rails.add_child(col)
	display.add_child(pier_rails)

	# Vitórias-régias flutuando ao longo do leito do rio igarapé (escala e orientação variadas)
	var lily_cfgs: Array = [
		["vitoria_folha", Vector2(1762, 310), 30, 0.08],
		["vitoria_broto", Vector2(1876, 705), 28, -0.06],
		["vitoria_flor", Vector2(2236, 915), 34, 0.04],
		["vitoria_folha", Vector2(2370, 1170), 38, -0.07],
		["vitoria_broto", Vector2(2402, 1184), 31, 0.09],
		["vitoria_flor", Vector2(2460, 1368), 42, -0.05],
		["vitoria_cobre", Vector2(2502, 1134), 34, 0.06],
		["vitoria_broto", Vector2(2575, 1066), 46, -0.08],
		["vitoria_folha", Vector2(2595, 1498), 40, 0.05],
		["vitoria_flor", Vector2(2720, 1690), 48, -0.04]
	]
	for i_lily in range(lily_cfgs.size()):
		var lily_cfg: Array = lily_cfgs[i_lily]
		var lspr: Sprite2D = art.sprite(lily_cfg[0], lily_cfg[2])
		lspr.position = lily_cfg[1]
		lspr.flip_h = (i_lily % 2 == 1)
		lspr.rotation = float(lily_cfg[3])
		soil_layer.add_child(lspr)

	var pier_node := Node2D.new()
	pier_node.position = Vector2(2132, 1262)
	display.add_child(pier_node)
	visuals["pier"] = pier_node
	anchors["pier"] = pier_node.position

	var stream_pt := Node2D.new()
	stream_pt.position = Vector2(2092, 1346)
	display.add_child(stream_pt)
	visuals["stream_water"] = stream_pt
	anchors["stream_water"] = stream_pt.position

	# Acampamento ribeirinho organizado: canoa atracada limpa das vitórias-régias e do trapiche
	var canoe := place("wooden_canoe", Vector2(2334, 1358), 70)
	var canoe_sh := canoe.get_node_or_null("Shadow") as Sprite2D
	if canoe_sh:
		canoe_sh.modulate = Color(0.03, 0.07, 0.07, 0.42)
	var hull := CollisionPolygon2D.new()
	hull.polygon = PackedVector2Array([Vector2(-58, -32), Vector2(-30, -38),
		Vector2(54, -10), Vector2(58, 2), Vector2(22, 4), Vector2(-52, -16)])
	var hull_body := StaticBody2D.new()
	hull_body.add_child(hull)
	canoe.add_child(hull_body)
	place("village_log_bench_ew", Vector2(1985, 1152), 42, 18)
	place("fish_drying_rack", Vector2(2018, 1105), 86, 18)
	place("mossy_boulder_2", Vector2(2285, 1575), 58, 20)
	place("heliconia_clump", Vector2(1892, 1118), 88, 0)
	place("heliconia_clump", Vector2(2224, 1002), 96, 0)
	place("tropical_bush_1", Vector2(2375, 1685), 104, 0)
	place("tropical_bush_2", Vector2(2550, 1895), 112, 0)
	for bank_prop: Array in [
		["tropical_bush_1", Vector2(2195, 760), 82, 0],
		["mossy_boulder_1", Vector2(2325, 815), 54, 14],
		["acai_tree", Vector2(2590, 745), 210, 16],
		["heliconia_clump", Vector2(2470, 845), 84, 0],
		["tropical_bush_2", Vector2(2640, 860), 90, 0],
		["buriti", Vector2(2740, 910), 224, 18]
	]:
		if not in_water(bank_prop[1]):
			place(bank_prop[0], bank_prop[1], bank_prop[2], bank_prop[3])
	scenery_reservations.append(Rect2(1875, 1080, 295, 165))

func _build_biodiversity() -> void:
	var bananal_spots := [Vector2(152, 940), Vector2(262, 955), Vector2(174, 1075), Vector2(288, 1110)]
	for grove_cfg: Array in [
		["acaizal", "acai_tree", Vector2(280, 1760), 188, 18],
		["castanhal", "castanha_tree", Vector2(760, 1860), 220, 24],
		["cupuacuzal", "cupuacu_maduro", Vector2(2260, 1860), 178, 20],
		["guaranazal", "guarana_em_fruto", Vector2(1820, 1980), 92, 16],
		["bananal", "banana", Vector2(152, 940), 148, 16]
	]:
		var g_name: String = grove_cfg[0]
		var spr_k: String = grove_cfg[1]
		var origin: Vector2 = grove_cfg[2]
		for i in range(4):
			var foot: Vector2 = bananal_spots[i] if g_name == "bananal" else (origin + Vector2((i % 2) * 165 + (i / 2) * 32, (i / 2) * 135 + 10 * sin(i * 1.8)))
			var h_val := float(grove_cfg[3]) * (0.95 + 0.07 * (i % 3))
			var node := place(spr_k, foot, h_val, float(grove_cfg[4]))
			var ill := node.get_node("Illustration") as Sprite2D
			if ill and i % 2 == 1 and g_name not in ["cupuacuzal", "guaranazal"]: ill.flip_h = true
			var tex: Texture2D = art.textures[spr_k]
			var sz := tex.get_size() * h_val / tex.get_height()
			scenery_reservations.append(Rect2(foot - Vector2(sz.x * 0.42, sz.y * 0.90), Vector2(sz.x * 0.84, sz.y * 0.95)).grow(8))
			var key := g_name if i == 0 else "%s/%d" % [g_name, i]
			anchors[key] = foot + Vector2(0, 18)

	var wood_coords := {
		"wood_clareira": [Vector2(735, 548), "firewood", 30],
		"wood_norte": [Vector2(1140, 395), "firewood", 30],
		"wood_igarape": [Vector2(1910, 1185), "firewood", 30],
		"wood_mata_sul": [Vector2(740, 1340), "firewood", 30],
		"shelter_pile_1": [Vector2(860, 725), "shelter_bundle", 38],
		"shelter_pile_2": [Vector2(1440, 845), "shelter_bundle", 38],
		"shelter_pile_3": [Vector2(1720, 1410), "shelter_bundle", 38],
		"breu_tree_1": [Vector2(1370, 515), "breu_resin", 28],
		"breu_tree_2": [Vector2(1630, 1215), "breu_resin", 28],
		"clay_igarape_1": [Vector2(2040, 1365), "clay_lump", 28],
		"clay_igarape_2": [Vector2(2115, 1385), "clay_lump", 28],
		"clay_igarape_3": [Vector2(2145, 1445), "clay_lump", 28]
	}
	for wk: String in wood_coords:
		var wc: Array = wood_coords[wk]
		var sh: Sprite2D = art.ground_shadow(34, 11)
		sh.position = wc[0] + Vector2(7, -1)
		sh.modulate = Color(0.08, 0.07, 0.05, 0.86)
		soil_layer.add_child(sh)
		wood_shadows[wk] = sh
		var wspr: Sprite2D = art.sprite(wc[1], float(wc[2]))
		wspr.position = wc[0]
		display.add_child(wspr)
		wood_visuals[wk] = wspr
		anchors[wk] = wc[0]

	var herb_coords := {
		"herb_copaiba_1": [Vector2(1065, 585), "herb_alecrim"],
		"herb_copaiba_2": [Vector2(2180, 468), "herb_alecrim"],
		"herb_andiroba_1": [Vector2(1485, 445), "herb_camomila"],
		"herb_andiroba_2": [Vector2(1045, 1190), "herb_camomila"],
		"herb_jambu_mata": [Vector2(1945, 1285), "herb_cidreira"],
		"herb_capim_1": [Vector2(245, 670), "herb_cidreira"],
		"herb_capim_2": [Vector2(1590, 615), "herb_cidreira"],
		"herb_pariri_1": [Vector2(2470, 610), "herb_alecrim"],
		"herb_pariri_2": [Vector2(1380, 1340), "herb_alecrim"]
	}
	for hk: String in herb_coords:
		var hc: Array = herb_coords[hk]
		var hsh: Sprite2D = art.ground_shadow(20, 7)
		hsh.position = hc[0] + Vector2(5, -1)
		hsh.modulate = Color(0.15, 0.13, 0.08, 0.80)
		soil_layer.add_child(hsh)
		herb_shadows[hk] = hsh
		var hspr: Sprite2D = art.sprite(hc[1], 30)
		hspr.position = hc[0]
		display.add_child(hspr)
		herbs_visuals[hk] = hspr
		anchors[hk] = hc[0]

	# Pontos de coleta de Pedra e Cipó visíveis na Zona 1 (antes do dossel procedural)
	_add_gather_site("pedra_clareira", "mossy_boulder_1", Vector2(685, 365), 54, 16)
	_add_gather_site("pedra_abrigo", "mossy_boulder_2", Vector2(205, 515), 52, 16)
	_add_gather_site("pedra_trilha", "mossy_boulder_1", Vector2(1265, 435), 56, 16)
	_add_gather_site("pedra_igarape_1", "mossy_boulder_2", Vector2(2195, 1055), 56, 16)
	_add_gather_site("pedra_igarape_2", "mossy_boulder_1", Vector2(1965, 1415), 52, 16)
	_build_forage_patches("mata")
	_add_gather_site("cipo_clareira", "castanha_tree", Vector2(980, 445), 232, 20)
	_add_gather_site("cipo_igarape", "pequi_tree", Vector2(1825, 1215), 210, 18)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	for k: String in ["cipo_clareira", "cipo_igarape"]:
		var hanging: Sprite2D = art.sprite("hanging_vine", 105)
		hanging.position = Vector2(-8, -33)
		visuals[k].add_child(hanging)
	var forest_species := ["castanha_tree", "acai_tree", "pequi_tree", "banana", "mango", "acerola_tree"]

	# Floresta densa ao norte com árvores de grande porte e vegetação fechada
	for north_giant: Array in [
		["samauma", Vector2(910, 260), 318, 28],
		["castanha_tree", Vector2(1195, 235), 252, 24],
		["buriti", Vector2(1430, 255), 245, 20],
		["samauma", Vector2(1555, 315), 296, 26],
		["castanha_tree", Vector2(735, 215), 238, 22]
	]:
		if _is_clear_for_scenery(north_giant[1], 60.0, 56.0):
			plant_tree(north_giant[0], north_giant[1], north_giant[2], north_giant[3])

	# Moldura densa de dossel nas bordas norte, oeste e leste do mundo
	for i in range(28):
		var tx := 88.0 + i * 102.0 + rng.randf_range(-16.0, 16.0)
		var ty := rng.randf_range(155.0, 240.0)
		var tpos := Vector2(tx, ty)
		if _is_clear_for_scenery(tpos, 68.0, 74.0) and _dist_to_trails(tpos + Vector2(0, -48.0)) >= 60.0:
			plant_tree(forest_species[i % forest_species.size()], tpos, rng.randf_range(175.0, 242.0), 20.0)
	for i in range(13):
		var wpos := Vector2(82.0 + rng.randf_range(-12.0, 14.0), 260.0 + i * 148.0)
		if _is_clear_for_scenery(wpos, 68.0, 74.0) and _dist_to_trails(wpos + Vector2(0, -48.0)) >= 60.0:
			plant_tree(forest_species[i % 4], wpos, rng.randf_range(168.0, 224.0), 18.0)
		var epos := Vector2(WORLD_SIZE.x - 84.0 + rng.randf_range(-14.0, 12.0), 260.0 + i * 148.0)
		if _is_clear_for_scenery(epos, 68.0, 74.0) and _dist_to_trails(epos + Vector2(0, -48.0)) >= 60.0:
			plant_tree(forest_species[(i + 2) % forest_species.size()], epos, rng.randf_range(168.0, 224.0), 18.0)

	# Árvores de mata fechada enquadrando todas as clareiras, trilhas e margens (sem cobrir estradas nem pontos focais)
	var placed_trees: Array[Vector2] = []
	var last_sp := ""
	for gy in range(290, 2060, 138):
		for gx in range(175, 2760, 152):
			var cand := Vector2(float(gx) + rng.randf_range(-46.0, 46.0), float(gy) + rng.randf_range(-42.0, 42.0))
			if not _is_clear_for_scenery(cand, 98.0, 108.0): continue
			if _dist_to_trails(cand + Vector2(0, -56.0)) < 78.0: continue
			if _dist_to_trails(cand + Vector2(0, -110.0)) < 82.0: continue
			if _dist_to_trails(cand + Vector2(0, -165.0)) < 68.0: continue
			# Manter linha visual livre logo abaixo das frentes de casa/fogueira/aldeia/pier
			if Rect2(260, 430, 320, 180).has_point(cand): continue
			if Rect2(2020, 460, 440, 430).has_point(cand): continue
			if Rect2(1980, 1180, 280, 220).has_point(cand): continue
			var too_close := false
			for pt: Vector2 in placed_trees:
				if cand.distance_to(pt) < 148.0:
					too_close = true
					break
			if too_close: continue
			var sp_g: String = forest_species[rng.randi_range(0, forest_species.size() - 1)]
			if sp_g == last_sp:
				sp_g = forest_species[(forest_species.find(sp_g) + 1) % forest_species.size()]
			last_sp = sp_g
			var h_g := rng.randf_range(165.0, 232.0)
			var tnode := plant_tree(sp_g, cand, h_g, 19.0)
			if tnode and rng.randf() < 0.5:
				var till := tnode.get_node("Illustration") as Sprite2D
				if till: till.flip_h = true
			placed_trees.append(cand)

	# Sub-bosque rico (arbustos tropicais, helicônias vermelhas, troncos musgosos e tufos) ao longo das trilhas e clareiras
	var placed_shrubs: Array[Vector2] = []
	var bush_keys := ["tropical_bush_1", "tropical_bush_2", "heliconia_clump"]
	for sy in range(230, 2080, 96):
		for sx in range(140, 2760, 108):
			var bpos := Vector2(float(sx) + rng.randf_range(-34.0, 34.0), float(sy) + rng.randf_range(-30.0, 30.0))
			if not _is_clear_for_scenery(bpos, 58.0, 44.0): continue
			if rng.randf() > 0.56: continue
			var overlap := false
			for pb: Vector2 in placed_shrubs:
				if bpos.distance_to(pb) < 76.0:
					overlap = true
					break
			if overlap: continue
			var bk: String = bush_keys[rng.randi_range(0, bush_keys.size() - 1)]
			var bh := rng.randf_range(68.0, 110.0)
			var node := place(bk, bpos, bh, 0)
			var ill := node.get_node("Illustration") as Sprite2D
			if ill:
				if rng.randf() < 0.5:
					ill.flip_h = true
				ill.scale *= Vector2(rng.randf_range(0.92, 1.08), rng.randf_range(0.92, 1.08))
				var tone := rng.randf_range(0.86, 1.04)
				ill.modulate = Color(tone * 0.96, tone, tone * 0.90)
			placed_shrubs.append(bpos)

	# Elementos curados junto à clareira do abrigo e trilhas (como nas Referências 2 e 3)
	for focal_prop: Array in [
		["heliconia_clump", Vector2(182, 415), 96, 0],
		["tropical_bush_1", Vector2(615, 392), 104, 0],
		["heliconia_clump", Vector2(738, 446), 88, 0],
		["fallen_mossy_log", Vector2(124, 574), 76, 16],
		["fallen_mossy_log", Vector2(1185, 1345), 78, 16],
		["fallen_mossy_log", Vector2(1595, 1390), 74, 16],
		["fallen_mossy_log", Vector2(960, 745), 74, 16],
		["fallen_mossy_log", Vector2(1560, 625), 76, 16],
		["heliconia_clump", Vector2(1148, 1552), 92, 0],
		["tropical_bush_2", Vector2(1418, 1575), 98, 0],
		["heliconia_clump", Vector2(1610, 1565), 90, 0]
	]:
		if _is_clear_for_scenery(focal_prop[1], 52.0, 38.0):
			place(focal_prop[0], focal_prop[1], focal_prop[2], focal_prop[3])

	for rock_cfg: Array in [
		["mossy_boulder_1", Vector2(796, 707), 44, 15],
		["mossy_boulder_1", Vector2(144, 805), 60, 22],
		["mossy_boulder_1", Vector2(1318, 564), 50, 19],
		["mossy_boulder_1", Vector2(114, 376), 66, 26],
		["mossy_boulder_1", Vector2(80, 315), 48, 18],
		["mossy_boulder_1", Vector2(106, 668), 54, 20],
		["mossy_boulder_1", Vector2(656, 108), 66, 28],
		["mossy_boulder_1", Vector2(588, 148), 48, 18]
	]:
		place(rock_cfg[0], rock_cfg[1], rock_cfg[2], rock_cfg[3])

	# Tufos soltos de capim e samambaia nas bordas das clareiras e trilhas
	for _t in range(72):
		var gp := Vector2(rng.randf_range(120.0, 2740.0), rng.randf_range(200.0, 2040.0))
		if _is_clear_for_scenery(gp, 42.0, 30.0):
			var g_spr := place("grass_tuft", gp, rng.randf_range(22.0, 34.0), 0)
			if rng.randf() < 0.5:
				var gill := g_spr.get_node("Illustration") as Sprite2D
				if gill: gill.flip_h = true

func plant_tree(key: String, pos: Vector2, height: float, trunk: float) -> Node2D:
	var tex: Texture2D = art.textures[key]
	var size := tex.get_size() * height / tex.get_height()
	var canopy := Rect2(pos - Vector2(size.x / 2.0, size.y), size)
	var foot := Rect2(pos - Vector2(trunk * 1.6, trunk * 1.4), Vector2(trunk * 3.2, trunk * 2.2))
	for reserved in scenery_reservations:
		if canopy.intersects(reserved): return null
	for corridor in road_corridors:
		if foot.intersects(corridor): return null
	return place(key, pos, height, trunk)

func nearest(pos: Vector2, cursor: bool = false) -> String:
	var best := 76.0 if cursor else 68.0
	var target := ""
	for key: String in anchors:
		if key in HOME_INDOOR and not inside_building("home", pos): continue
		if visuals.has(key) and not visuals[key].visible: continue
		var dist := pos.distance_to(anchors[key])
		if cursor and residents.has(key):
			dist = minf(dist, pos.distance_to(anchors[key] - Vector2(0, 42)))
		if (herbs_visuals.has(key) or wood_visuals.has(key)) and dist > 44.0: continue
		if dist < best:
			best = dist
			target = key
	return target

func update_environment(survival: RefCounted, dt: float = 0.25) -> void:
	var now: float = float(survival.state.time)
	var v_night := Weather.is_night(now)
	if indoor_light_shaft:
		indoor_light_shaft.visible = not v_night and not Weather.raining(now)
	if cabin_lantern_glow:
		cabin_lantern_glow.visible = (v_night or Weather.minute_of_day(now) >= 1020) and int(survival.state.get("shelter_stage", 0)) >= 4
	if table_feast_sprite and table_feast_label:
		var feast: Dictionary = survival.state.get("table_feast", {})
		var f_cnt := int(feast.get("servings", 0))
		if f_cnt > 0:
			var f_item := str(feast.get("item", ""))
			var f_sp := bool(feast.get("special", false))
			var feast_sig := "%s:%d:%d" % [f_item, f_cnt, int(f_sp)]
			if str(table_feast_sprite.get_meta("feast_sig", "")) != feast_sig:
				table_feast_sprite.set_meta("feast_sig", feast_sig)
				art.paint(table_feast_sprite, Survival.item_icon(f_item, "tacaca_bowl"), 28.0)
				table_feast_label.text = ("×%d ★" if f_sp else "×%d") % f_cnt
			table_feast_sprite.visible = true
			table_feast_label.visible = true
		else:
			table_feast_sprite.visible = false
			table_feast_label.visible = false

	if book_glint:
		book_glint.visible = not bool(survival.state.get("book_found", false))
		if book_glint.visible:
			book_glint.scale = Vector2.ONE * (0.85 + 0.25 * sin(now * 5.0))

	_env_cooldown_timer += dt
	if _env_cooldown_timer >= 0.20:
		_env_cooldown_timer = 0.0
		for hk: String in herbs_visuals:
			var h_ready := now >= float(survival.state.herbs.get(hk, 0.0))
			if herbs_visuals[hk].visible != h_ready:
				herbs_visuals[hk].visible = h_ready
				herb_shadows[hk].visible = h_ready
		for wk: String in wood_visuals:
			var w_ready := now >= float(survival.state.woods.get(wk, 0.0))
			if wood_visuals[wk].visible != w_ready:
				wood_visuals[wk].visible = w_ready
				wood_shadows[wk].visible = w_ready

		var gcds: Dictionary = survival.state.get("gather_cd", {})
		for gk: String in Survival.GATHER_SPOTS:
			if gk in ["curral_vaca", "curral_boi", "curral_galinheiro"]: continue
			var gill := gather_illustrations.get(gk) as Sprite2D
			if gill:
				var ready_g := now >= float(gcds.get(gk, 0.0))
				var g_tint := Color.WHITE if ready_g else Color(0.65, 0.65, 0.65, 0.55)
				if gill.modulate != g_tint:
					gill.modulate = g_tint
					if crop_clumps.has(gk):
						for leaves: Sprite2D in crop_clumps[gk]:
							leaves.modulate = g_tint

	# Sincronizar objetos dinâmicos apenas quando houver mudança na contagem (fallback de refresh)
	if survival.state.campfires.size() != dyn_camp_nodes.size() or survival.state.placed_stations.size() != dyn_station_nodes.size():
		_sync_dynamic_objects(survival)
	if visuals.has("costa_peixe"):
		var built_int := 1 if survival.state.has("fish_pen") else 0
		if built_int != _last_fish_pen_built:
			_last_fish_pen_built = built_int
			var p_ill := gather_illustrations.get("costa_peixe") as Sprite2D
			if p_ill == null:
				p_ill = visuals.costa_peixe.get_node_or_null("Illustration") as Sprite2D
			if p_ill:
				art.paint(p_ill, "fish_pen" if built_int == 1 else "build_stake", 98.0 if built_int == 1 else 56.0)
				p_ill.modulate = Color(0.84, 0.90, 0.88) if built_int == 1 else Color.WHITE

	# Atualizar chamas, brilhos e ícones de receitas em preparo/prontas
	for fk: String in survival.state.campfires:
		if not visuals.has(fk): continue
		var lit: bool = survival.campfire_lit(fk)
		var cf_data: Dictionary = survival.state.campfires[fk]
		var ill := gather_illustrations.get(fk) as Sprite2D
		if ill == null:
			ill = visuals[fk].get_node("Illustration") as Sprite2D
			gather_illustrations[fk] = ill
		var f_key := "campfire_lit" if lit else "campfire_unlit"
		var f_h := 56.0 if lit else 42.0
		if ill.texture != art.textures[f_key] or not is_equal_approx(ill.scale.y * ill.texture.get_height(), f_h):
			art.paint(ill, f_key, f_h)
		ill.flip_h = bool(cf_data.get("flip_h", false))
		if lit:
			var ph := now * 11.0 + float(fk.hash() % 11)
			ill.modulate = Color(1.0 + 0.04 * sin(ph), 1.0 + 0.02 * cos(ph * 1.3), 1.0)
		else:
			ill.modulate = Color.WHITE
		if campfire_glows.has(fk):
			var g: Sprite2D = campfire_glows[fk]
			g.visible = lit
			if lit:
				var flick := 1.0 + 0.06 * sin(now * 11.0 + float(fk.hash() % 7))
				g.scale = Vector2(3.2, 2.0) * flick
		if campfire_flames.has(fk):
			campfire_flames[fk].emitting = lit
		if campfire_smoke.has(fk):
			campfire_smoke[fk].emitting = lit

	for res_k: String in residents:
		var rspr: Sprite2D = residents[res_k]
		if not is_instance_valid(rspr): continue
		if not rspr.has_meta("base_sy"):
			rspr.set_meta("base_sy", rspr.scale.y)
		var base_sy: float = float(rspr.get_meta("base_sy"))
		var rph := now * 2.2 + float(res_k.hash() % 9)
		rspr.scale.y = base_sy * (1.0 + 0.012 * sin(rph))
		rspr.modulate = Color(1.06, 0.99, 0.90) if v_night else Color.WHITE

	var flood_alpha := 0.88 if Weather.season_index(now) == 0 else 0.08
	for fpool: Sprite2D in varzea_flood_pools:
		if is_instance_valid(fpool):
			fpool.modulate.a = flood_alpha
			fpool.visible = flood_alpha > 0.10

	for ck: String in curral_bases:
		if not visuals.has(ck): continue
		var base_p: Vector2 = curral_bases[ck]
		var spd := 0.28 if ck == "curral_galinheiro" else 0.14
		var rad := Vector2(18.0, 8.0) if ck == "curral_galinheiro" else Vector2(22.0, 10.0)
		var ph := now * spd + float(ck.hash() % 11)
		var off := Vector2(sin(ph) * rad.x, cos(ph * 1.3) * rad.y)
		var next_p := base_p + off
		var cnode: Node2D = visuals[ck]
		var dx := next_p.x - cnode.position.x
		cnode.position = next_p
		anchors[ck] = next_p + Vector2(0, 14)
		var cill := cnode.get_node_or_null("Illustration") as Sprite2D
		if cill and absf(dx) > 0.03:
			cill.flip_h = dx < 0.0

func _sync_dynamic_objects(survival: RefCounted) -> void:
	var c_map: Dictionary = survival.state.get("campfires", {})
	var dead_camps: Array[String] = []
	for fk: String in dyn_camp_nodes:
		if not c_map.has(fk):
			dead_camps.append(fk)
	for fk: String in dead_camps:
		(dyn_camp_nodes[fk] as Node2D).queue_free()
		dyn_camp_nodes.erase(fk)
		gather_illustrations.erase(fk)
		visuals.erase(fk)
		anchors.erase(fk)
		if campfire_glows.has(fk):
			(campfire_glows[fk] as Node2D).queue_free()
			campfire_glows.erase(fk)
		campfire_flames.erase(fk)
		campfire_smoke.erase(fk)

	var glow_tex := _make_glow_texture()
	for fk: String in c_map:
		var cf: Dictionary = c_map[fk]
		if not cf.has("pos") or not cf.pos is Array or cf.pos.size() < 2:
			continue
		var pos := Vector2(float(cf.pos[0]), float(cf.pos[1]))
		if not dyn_camp_nodes.has(fk):
			var lit_now: bool = survival.campfire_lit(fk)
			var node := place("campfire_lit" if lit_now else "campfire_unlit", pos, 56.0 if lit_now else 42.0, 14.0, fk)
			var c_ill := node.get_node_or_null("Illustration") as Sprite2D
			if c_ill:
				c_ill.flip_h = bool(cf.get("flip_h", false))
				gather_illustrations[fk] = c_ill
			dyn_camp_nodes[fk] = node
			visuals[fk] = node
			anchors[fk] = pos + Vector2(0, 14)

			var glow := Sprite2D.new()
			glow.texture = glow_tex
			var add_mat := CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			glow.material = add_mat
			glow.scale = Vector2(3.8, 2.4)
			glow.position = pos - Vector2(0, 14)
			glow.visible = lit_now
			soil_layer.add_child(glow)
			campfire_glows[fk] = glow

			var fire_unlit_mat := CanvasItemMaterial.new()
			fire_unlit_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			if c_ill and lit_now:
				c_ill.material = fire_unlit_mat
			var sparks := CPUParticles2D.new()
			sparks.texture = art.soft_dot_texture()
			sparks.material = fire_unlit_mat
			sparks.position = Vector2(0, -28)
			sparks.amount = 10
			sparks.lifetime = 0.75
			sparks.direction = Vector2.UP
			sparks.spread = 28
			sparks.gravity = Vector2(0, -42)
			sparks.initial_velocity_min = 14
			sparks.initial_velocity_max = 32
			sparks.scale_amount_min = 1.5
			sparks.scale_amount_max = 3.0
			sparks.color = Color("#ffb347")
			sparks.emitting = lit_now
			node.add_child(sparks)
			campfire_flames[fk] = sparks
			campfire_smoke[fk] = _add_campfire_smoke(node, lit_now)

	var p_map: Dictionary = survival.state.get("placed_stations", {})
	var dead_st: Array[String] = []
	for sk: String in dyn_station_nodes:
		if not p_map.has(sk):
			dead_st.append(sk)
	for sk: String in dead_st:
		(dyn_station_nodes[sk] as Node2D).queue_free()
		dyn_station_nodes.erase(sk)
		visuals.erase(sk)
		anchors.erase(sk)

	for sk: String in p_map:
		var ps: Dictionary = p_map[sk]
		if not ps.has("pos") or not ps.pos is Array or ps.pos.size() < 2:
			continue
		var pos := Vector2(float(ps.pos[0]), float(ps.pos[1]))
		if not dyn_station_nodes.has(sk):
			var stype := str(ps.get("type", ""))
			var sdef: Dictionary = survival.station_def(stype)
			var spr_key := str(sdef.get("sprite", "clay_oven"))
			var spr_h := float(sdef.get("height", 104))
			var footprint := clampf(spr_h * art.textures[spr_key].get_width() / art.textures[spr_key].get_height() * 0.28, 8.0, 24.0)
			var snode := place(spr_key, pos, spr_h, footprint, sk)
			var ill := snode.get_node_or_null("Illustration") as Sprite2D
			if ill:
				ill.flip_h = bool(ps.get("flip_h", false))
			if zone_for_point(pos) != "home" and art.textures.has("grass_tuft"):
				for tcfg: Array in [[Vector2(-24, 6), 18.0, false], [Vector2(24, 5), 16.0, true]]:
					var stuft: Sprite2D = art.sprite("grass_tuft", float(tcfg[1]))
					stuft.position = Vector2(signf(tcfg[0].x) * footprint, tcfg[0].y)
					stuft.flip_h = bool(tcfg[2])
					stuft.modulate = Color(0.90, 0.96, 0.84, 0.92)
					snode.add_child(stuft)
			dyn_station_nodes[sk] = snode
			visuals[sk] = snode
			anchors[sk] = pos + Vector2(0, 14)
		else:
			var existing_ill := dyn_station_nodes[sk].get_node_or_null("Illustration") as Sprite2D
			if existing_ill:
				existing_ill.flip_h = bool(ps.get("flip_h", false))

	for sk: String in STATION_BUILD_SPOTS:
		var occupied := p_map.has(sk)
		if station_spot_markers.has(sk):
			station_spot_markers[sk].visible = not occupied
		if not occupied:
			anchors[sk] = STATION_BUILD_SPOTS[sk] + Vector2(0, 12)

func refresh(survival: RefCounted) -> void:
	_sync_dynamic_objects(survival)
	var st := clampi(int(survival.state.get("shelter_stage", 0)), 0, 5)
	if st != _last_shelter_stage:
		_last_shelter_stage = st
		if roofs.has("home"):
			var cabin_ill := roofs["home"].get_node("Illustration") as Sprite2D
			art.paint(cabin_ill, "cabin_stage_%d" % st, 282.0)
			cabin_ill.modulate = Color.WHITE
			var cabin_sh := roofs["home"].get_node_or_null("CastShadow") as Sprite2D
			if cabin_sh:
				art.paint(cabin_sh, "cabin_stage_%d" % st, 282.0)

		if interiors.has("home"):
			var room_spr := interiors["home"].get_node("RoomArt") as Sprite2D
			if room_spr:
				var t := float(st) / 5.0
				room_spr.modulate = Color("#8b9180").lerp(Color.WHITE, t)
				for key: String in HOME_INDOOR:
					var furniture := visuals[key].get_node("Illustration") as Sprite2D
					furniture.modulate = Color("#979d89").lerp(Color("#e5e5d6"), t)



	for bk: String in Survival.BUILD_COSTS:
		if not visuals.has(bk): continue
		var is_built: bool = survival.station_built(bk)
		var stake_vis: bool = survival.station_stake_visible(bk)
		visuals[bk].visible = is_built or stake_vis
		var ill := visuals[bk].get_node("Illustration") as Sprite2D
		if is_built:
			art.paint(ill, str(SITES[bk][1]), float(SITES[bk][2]))
			ill.modulate = Color.WHITE
			if site_obstacles.has(bk): site_obstacles[bk].disabled = false
		elif stake_vis:
			art.paint(ill, str(SITES[bk][1]), float(SITES[bk][2]) * 0.88)
			ill.modulate = Color(0.85, 0.80, 0.72, 0.42)
			if site_obstacles.has(bk): site_obstacles[bk].disabled = true
		else:
			if site_obstacles.has(bk): site_obstacles[bk].disabled = true

func face_speaker(key: String, where: Vector2) -> void:
	if residents.has(key):
		var portrait: Sprite2D = residents[key]
		portrait.flip_h = where.x < portrait.global_position.x

func update_canopy_fade(viewer: Vector2, delta: float) -> void:
	var rate := clampf(delta * 9.0, 0.0, 1.0)
	for cn: Dictionary in canopy_nodes:
		var spr := cn.spr as Sprite2D
		if not is_instance_valid(spr):
			continue
		var pos: Vector2 = cn.pos
		var dx := absf(viewer.x - pos.x)
		var target_a := 1.0
		if dx < float(cn.w) * 0.46 and viewer.y < pos.y - 6.0 and viewer.y > pos.y - float(cn.h) * 0.94:
			target_a = 0.38
		if absf(spr.modulate.a - target_a) > 0.01:
			spr.modulate.a = lerpf(spr.modulate.a, target_a, rate)
