extends RefCounted

const Survival = preload("res://systems/survival.gd")
const Weather = preload("res://systems/weather.gd")
const WIND_SHADER = preload("res://systems/wind_sway.gdshader")
const PAINTERLY_SHADER = preload("res://systems/painterly_grounding.gdshader")
const SILHOUETTE_SHADOW_SHADER = preload("res://systems/silhouette_shadow.gdshader")

const GROUND_Y := 560.0
const WATER_SURFACE_Y := 566.0
const WATER_FLOOR_Y := 652.0

const HOME_INDOOR := ["table", "bed", "forest_book"]
const HOME_ROOM_ORIGIN := Vector2(4600, 1400)
const HOME_ENTRY := Vector2(4600, 1348)
const HOME_PORCH := Vector2(375, GROUND_Y)
const HOME_FLOOR_RECT := Rect2(4195, 1192, 810, 188)

const SPAWN := Vector2(620, GROUND_Y)
const WORLD_SIZE := Vector2(5200, 720)
const BOUNDS := Rect2(48, 40, 5104, 660)

const ZONE_RECTS := {
	"mata": Rect2(0, 0, 5200, 720),
	"varzea": Rect2(6000, 0, 4400, 720),
	"costa": Rect2(11200, 0, 3600, 720)
}
const ZONE_NAMES := {
	"home": "Interior da Casa",
	"mata": "Clareira & Igarapé",
	"varzea": "Várzea dos Cultivos & Engenho",
	"costa": "Foz dos Coqueirais & Dendê"
}
const ZONE_EXITS := {
	"mata_to_varzea": {"zone": "mata", "rect": Rect2(5060, 320, 140, 300), "pos": Vector2(5130, GROUND_Y), "target_zone": "varzea", "arrival": Vector2(6160, GROUND_Y)},
	"varzea_to_mata": {"zone": "varzea", "rect": Rect2(6000, 320, 120, 300), "pos": Vector2(6055, GROUND_Y), "target_zone": "mata", "arrival": Vector2(4960, GROUND_Y)},
	"varzea_to_costa": {"zone": "varzea", "rect": Rect2(10260, 320, 140, 300), "pos": Vector2(10330, GROUND_Y), "target_zone": "costa", "arrival": Vector2(11360, GROUND_Y)},
	"costa_to_varzea": {"zone": "costa", "rect": Rect2(11200, 320, 120, 300), "pos": Vector2(11255, GROUND_Y), "target_zone": "varzea", "arrival": Vector2(10160, GROUND_Y)}
}

# Trechos de água (igarapé e foz) em coordenadas globais X por zona.
const WATER_SPANS := {
	"mata": [Vector2(2480, 2980)],
	"varzea": [Vector2(9520, 9940)],
	"costa": [Vector2(13840, 14800)]
}

# Pontes e trapiches que permitem caminhar sobre a água (one-way / deck sólido)
const DECK_SPANS := [
	{"zone": "mata", "x0": 2495.0, "x1": 2965.0, "y": GROUND_Y - 4.0},   # Ponte da aldeia
	{"zone": "mata", "x0": 2410.0, "x1": 2520.0, "y": GROUND_Y - 2.0},   # Trapiche clareira
	{"zone": "costa", "x0": 13790.0, "x1": 14220.0, "y": GROUND_Y - 2.0} # Trapiche da foz
]

# Plataformas elevadas puláveis (estilo Mario / Kirby / Crash 2D)
const PLATFORMS := [
	# Zona 1: Clareira, Mata & Igarapé
	{"zone": "mata", "x": 960.0, "y": 448.0, "w": 210.0},
	{"zone": "mata", "x": 1480.0, "y": 452.0, "w": 230.0},
	{"zone": "mata", "x": 1790.0, "y": 362.0, "w": 220.0},
	{"zone": "mata", "x": 2110.0, "y": 446.0, "w": 210.0},
	{"zone": "mata", "x": 2730.0, "y": 428.0, "w": 240.0},
	{"zone": "mata", "x": 3920.0, "y": 450.0, "w": 210.0},
	{"zone": "mata", "x": 4560.0, "y": 446.0, "w": 230.0},
	# Zona 2: Várzea & Engenho
	{"zone": "varzea", "x": 6860.0, "y": 450.0, "w": 220.0},
	{"zone": "varzea", "x": 7760.0, "y": 448.0, "w": 210.0},
	{"zone": "varzea", "x": 8720.0, "y": 448.0, "w": 230.0},
	{"zone": "varzea", "x": 9640.0, "y": 484.0, "w": 150.0},
	{"zone": "varzea", "x": 9825.0, "y": 462.0, "w": 150.0},
	# Zona 3: Foz & Coqueirais
	{"zone": "costa", "x": 11920.0, "y": 452.0, "w": 220.0},
	{"zone": "costa", "x": 12320.0, "y": 374.0, "w": 210.0},
	{"zone": "costa", "x": 13120.0, "y": 454.0, "w": 220.0},
]

const FORAGE_PATCHES := {
	"mata": [
		["mandioca_clareira", "mandioca_roca", Vector2(880, GROUND_Y), 58, 0],
		["crop_abobora", "abobora_roca", Vector2(1070, GROUND_Y), 52, 0],
		["crop_milho_verde_2", "milho_verde_roca", Vector2(1260, GROUND_Y), 96, 0],
		["crop_pimenta", "pimenta_cheiro_roca", Vector2(2190, GROUND_Y), 58, 0],
		["crop_temperos_1", "alho_cebola_coentro_roca", Vector2(3690, GROUND_Y), 54, 0],
		["crop_horta", "couve_tomate_roca", Vector2(3840, GROUND_Y), 64, 0],
	],
	"varzea": [
		["crop_milho_verde_1", "milho_verde_roca", Vector2(310, GROUND_Y), 96, 0],
		["crop_milho_branco", "milho_branco_roca", Vector2(540, GROUND_Y), 92, 0],
		["crop_cana_1", "sugarcane_real", Vector2(780, GROUND_Y), 118, 0],
		["crop_feijao", "bean", Vector2(990, GROUND_Y), 60, 0],
		["crop_mandioca", "mandioca_roca", Vector2(1180, GROUND_Y), 62, 0],
		["varzea_horta", "couve_tomate_roca", Vector2(1370, GROUND_Y), 64, 0],
		["crop_arroz_1", "rice", Vector2(3280, GROUND_Y), 64, 0],
		["crop_arroz_2", "rice", Vector2(3410, GROUND_Y), 66, 0],
	],
	"costa": [
		["crop_cana_2", "sugarcane_real", Vector2(340, GROUND_Y), 116, 0],
		["crop_amendoim", "amendoim_roca", Vector2(590, GROUND_Y), 54, 0],
		["crop_temperos_2", "acafrao_roca", Vector2(880, GROUND_Y), 58, 0],
		["crop_feijao_variedades", "feijao_verde_roca", Vector2(1140, GROUND_Y), 64, 0],
		["crop_especiarias", "especiarias_colhidas", Vector2(1420, GROUND_Y), 44, 0],
	]
}

const STATION_BUILD_SPOTS := {
	"spot_mata_1": Vector2(535, GROUND_Y),
	"spot_mata_2": Vector2(705, GROUND_Y),
	"spot_mata_3": Vector2(960, GROUND_Y),
	"spot_mata_4": Vector2(1145, GROUND_Y),
	"spot_varzea_1": Vector2(8220, GROUND_Y),
	"spot_varzea_2": Vector2(8340, GROUND_Y),
	"spot_varzea_3": Vector2(8460, GROUND_Y),
	"spot_varzea_4": Vector2(8580, GROUND_Y),
	"spot_varzea_5": Vector2(8700, GROUND_Y),
	"spot_varzea_6": Vector2(8820, GROUND_Y),
	"spot_varzea_7": Vector2(8940, GROUND_Y),
	"spot_varzea_8": Vector2(9060, GROUND_Y),
	"spot_varzea_9": Vector2(9180, GROUND_Y),
	"spot_varzea_10": Vector2(9300, GROUND_Y),
	"spot_costa_1": Vector2(12920, GROUND_Y),
	"spot_costa_2": Vector2(13080, GROUND_Y)
}

const SITES := {
	"home": [Vector2(420, GROUND_Y), "cabin_stage_0", 268, 0],
	"craft_bench": [Vector2(765, GROUND_Y), "craft_stump", 52, 0],
	"shelter_work": [Vector2(290, GROUND_Y), "shelter_bundle", 38, 0],
	"table": [Vector2(4520, 1368), "home_table", 86, 0],
	"bed": [Vector2(4855, 1368), "home_bed", 96, 0],
	"forest_book": [Vector2(4680, 1368), "home_diary", 58, 0]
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
var site_obstacles: Dictionary = {}
var residents: Dictionary = {}
var varzea_flood_pools: Array[Sprite2D] = []
var canopy_nodes: Array[Dictionary] = []
var curral_bases: Dictionary = {}
var hut_reveals: Dictionary[Sprite2D, float] = {}
var roofs: Dictionary = {}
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
var parallax_bgs: Dictionary = {}
var _last_shelter_stage := -1
var _last_fish_pen_built := -1
var _env_cooldown_timer := 0.25

var glow_texture: ImageTexture
var moss_tex: ImageTexture
var paddy_tex: ImageTexture

# Pinturas de segmento (carregadas do disco via ImageTexture)
var segment_textures: Dictionary = {}
var current_segment_idx := 0
var segment_boundaries := [0, 1500, 3000, 4300, 5200] # Mata zone x boundaries

# Texturas tradicionais de fundo
var bg_mata_tex: Texture2D = preload("res://assets/side_bg_mata.webp")
var bg_varzea_tex: Texture2D = preload("res://assets/side_bg_varzea.webp")
var bg_costa_tex: Texture2D = preload("res://assets/side_bg_costa.webp")
var g_tile: Texture2D = preload("res://assets/side_ground_tile.webp")
var s_tile: Texture2D = preload("res://assets/side_sand_tile.webp")

func _load_segment_texture(name: String) -> ImageTexture:
	var path := "res://flux-images/mata/" + name + ".jpg"
	var img := Image.new()
	img.load(path)
	var tex := ImageTexture.create_from_image(img)
	return tex

func _traditional_background(root: Node2D, zone: String, zr: Rect2) -> void:
	"""Background tradicional para zonas varzea e costa."""
	var bg_holder := Node2D.new()
	bg_holder.z_index = -30
	var bg_w := 1280.0
	var count := ceili(zr.size.x / bg_w) + 2
	for i in range(-1, count):
		var sp := Sprite2D.new()
		var tex: Texture2D = bg_mata_tex
		if zone == "varzea": tex = bg_varzea_tex
		if zone == "costa": tex = bg_costa_tex
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.centered = false
		sp.flip_h = (absi(i) % 2 == 1)
		sp.position = Vector2(zr.position.x + float(i) * bg_w, 0.0)
		sp.scale = Vector2(bg_w / tex.get_width(), 720.0 / tex.get_height())
		bg_holder.add_child(sp)
	root.add_child(bg_holder)
	parallax_bgs[zone] = {"node": bg_holder, "origin_x": zr.position.x}

func _load_segment_textures() -> void:
	if not segment_textures.is_empty(): return
	segment_textures["segA"] = _load_segment_texture("segA")
	segment_textures["segB"] = _load_segment_texture("segB")
	segment_textures["segC"] = _load_segment_texture("segC")
	segment_textures["segD"] = _load_segment_texture("segD")

func _current_place_segment_images(root: Node2D, zone: String, zr: Rect2) -> void:
	"""Coloca as 4 segmentos FLUX.1-dev como fundo contínuo com sobreposição de 120px."""
	_load_segment_textures()
	var seg_names := ["segA", "segB", "segC", "segD"]
	var segment_w := 1024.0
	var segment_h := 576.0
	var overlap := 120.0 # Sobreposição para feather/continuidade

	for si in range(4):
		var tex: Texture2D = segment_textures.get(seg_names[si], null)
		if tex == null:
			continue
		var sp := Sprite2D.new()
		sp.texture = tex
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.centered = false
		
		# Posicionar segmento: o segmento A começa em x=0, B em x=1500-120, etc.
		var seg_x_start: float = segment_boundaries[si]
		var seg_x_end: float = segment_boundaries[si + 1]
		var seg_width_real := seg_x_end - seg_x_start
		
		# Escalar para cobrir a largura deste segmento
		var scale_x: float = seg_width_real / segment_w
		var scale_y: float = zr.size.y / segment_h
		
		sp.position = Vector2(seg_x_start - overlap * si, 0.0) # Deslocamento para criar sobreposição
		sp.scale = Vector2(scale_x, scale_y)
		sp.z_index = -20 # Atrás do chão, mas na frente do parallax
		root.add_child(sp)

		# Armazenar para parallax posteriormente
		if si == 0:
			parallax_bgs[zone] = {"node": root, "origin_x": zr.position.x, "segment_w": segment_w}

func _add_zone_side_scenery(root: Node2D, zone: String, bg_tex: Texture2D, ground_tex: Texture2D, sand_start_x: float = -1.0, sand_tex: Texture2D = null) -> void:
	var zr: Rect2 = ZONE_RECTS[zone]

	if zone == "mata":
		_current_place_segment_images(root, zone, zr)
	else:
		_traditional_background(root, zone, zr)

	# 2. Recortar o chão e gerar solo + colisões + água animada
	# O chão segue a pintura, mantendo a linha do chão em y=GROUND_Y
	var spans: Array = WATER_SPANS.get(zone, [])
	var cursor := zr.position.x
	var solid_segs: Array = []
	for ws: Vector2 in spans:
		if ws.x > cursor:
			solid_segs.append(Vector2(cursor, ws.x))
		cursor = maxf(cursor, ws.y)
	if cursor < zr.end.x:
		solid_segs.append(Vector2(cursor, zr.end.x))

	var tile_w := 512.0
	var tile_h := 206.0
	for seg: Vector2 in solid_segs:
		_add_floor_segment(root, seg.x, seg.y, GROUND_Y, 180.0, false)
		var sx := seg.x
		while sx < seg.y - 0.5:
			var seg_w := minf(tile_w, seg.y - sx)
			var use_sand := sand_tex != null and sand_start_x >= 0.0 and sx >= sand_start_x
			var tex: Texture2D = sand_tex if use_sand else ground_tex
			if tex == null: continue
			var gsp := Sprite2D.new()
			gsp.texture = tex
			gsp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			gsp.centered = false
			gsp.region_enabled = true
			var reg_w := float(tex.get_width()) * (seg_w / tile_w)
			gsp.region_rect = Rect2(0, 0, reg_w, tex.get_height())
			gsp.position = Vector2(sx, GROUND_Y - 26.0)
			gsp.scale = Vector2(seg_w / reg_w, tile_h / float(tex.get_height()))
			gsp.z_index = -2
			root.add_child(gsp)
			sx += seg_w

	# 3. Trechos de água (igarapé / foz): fundo submerso + camada translúcida à frente + espuma na superfície
	for ws: Vector2 in spans:
		_add_floor_segment(root, ws.x, ws.y, WATER_FLOOR_Y, 120.0, false)
		var w_bed := Polygon2D.new()
		w_bed.polygon = PackedVector2Array([
			Vector2(ws.x, WATER_SURFACE_Y), Vector2(ws.y, WATER_SURFACE_Y),
			Vector2(ws.y, 740.0), Vector2(ws.x, 740.0)
		])
		w_bed.color = Color("#12484d", 0.94)
		w_bed.z_index = -3
		root.add_child(w_bed)

		var w_surf := Polygon2D.new()
		w_surf.polygon = PackedVector2Array([
			Vector2(ws.x, WATER_SURFACE_Y), Vector2(ws.y, WATER_SURFACE_Y),
			Vector2(ws.y, 740.0), Vector2(ws.x, 740.0)
		])
		w_surf.vertex_colors = PackedColorArray([
			Color(0.24, 0.72, 0.74, 0.42), Color(0.24, 0.72, 0.74, 0.42),
			Color(0.06, 0.24, 0.28, 0.68), Color(0.06, 0.24, 0.28, 0.68)
		])
		w_surf.z_index = 4
		root.add_child(w_surf)

		var foam := Line2D.new()
		foam.width = 3.5
		foam.default_color = Color("#b8ece8", 0.62)
		foam.z_index = 5
		var steps := maxi(6, int((ws.y - ws.x) / 36.0))
		for si in range(steps + 1):
			var fx := lerpf(ws.x, ws.y, float(si) / float(steps))
			foam.add_point(Vector2(fx, WATER_SURFACE_Y + sin(float(si) * 1.4) * 2.0))
		root.add_child(foam)

	# 4. Paredes invisíveis nas extremidades esquerda/direita de cada zona
	_add_floor_segment(root, zr.position.x - 40.0, zr.position.x, -200.0, 960.0, false)
	_add_floor_segment(root, zr.end.x, zr.end.x + 40.0, -200.0, 960.0, false)

	# 5. Plataformas elevadas puláveis (one-way)
	var plat_tex: Texture2D = preload("res://assets/side_platform_wood.webp")
	for pcfg: Dictionary in PLATFORMS:
		if str(pcfg.zone) != zone: continue
		var px: float = float(pcfg.x)
		var py: float = float(pcfg.y)
		var pw: float = float(pcfg.w)
		_add_floor_segment(root, px - pw * 0.5, px + pw * 0.5, py, 20.0, true)
		var psp := Sprite2D.new()
		psp.texture = plat_tex
		psp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		psp.position = Vector2(px, py + 12.0)
		psp.scale = Vector2(pw / float(plat_tex.get_width()), 42.0 / float(plat_tex.get_height()))
		psp.z_index = -1
		root.add_child(psp)

	# 6. Placas visuais de transição de zona nas extremidades
	for ek: String in ZONE_EXITS:
		var ec: Dictionary = ZONE_EXITS[ek]
		if str(ec.zone) != zone: continue
		var sign_x := float(ec.pos.x)
		var lbl := Label.new()
		var tname := str(ZONE_NAMES.get(ec.target_zone, ""))
		lbl.text = ("← " + tname) if sign_x < zr.get_center().x else (tname + " →")
		lbl.position = Vector2(sign_x - 115.0, GROUND_Y - 120.0)
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color("#ffe8a3"))
		lbl.add_theme_color_override("font_outline_color", Color("#1d140a"))
		lbl.add_theme_constant_override("outline_size", 4)
		lbl.z_index = 6
		root.add_child(lbl)

func update_parallax(cam_x: float, zone: String) -> void:
	if zone != "mata": return # Apenas mata tem fundo de segmento
	var info: Dictionary = parallax_bgs[zone]
	if info == null: return
	var bg_node := info["node"] as Node2D
	if not is_instance_valid(bg_node): return
	bg_node.visible = true
	# Parallax dos 4 segmentos com sobreposição
	var ox: float = float(info.origin_x)
	var segment_w: float = info.segment_w if info.has("segment_w") else 1024.0
	for si in range(4):
		var sp: Sprite2D = bg_node.get_child(si)
		if not is_instance_valid(sp): continue
		var base_x: float = segment_boundaries[si] - 120.0 * si
		sp.position.x = (cam_x - ox) * 0.35 + base_x

func place(key: String, pos: Vector2, height: float, solid: float = 0, site_key: String = "", bg_layer: bool = false) -> Node2D:
	var node := Node2D.new()
	node.position = pos
	node.z_index = -5 if bg_layer else -1
	display.add_child(node)
	var tex: Texture2D = art.textures[key]
	var sprite_width := height * tex.get_width() / tex.get_height()
	var is_tree := key in ["samauma", "buriti", "acai_tree", "castanha_tree", "pequi_tree", "cupuacu_maduro", "banana", "mango", "acerola_tree", "coconut_palm", "dende_palm"]
	var is_bush := key in ["tropical_bush_1", "tropical_bush_2", "heliconia_clump", "fallen_mossy_log", "mossy_boulder_1", "mossy_boulder_2", "sea_salt_rock", "especiarias_colhidas", "pasture_fence"]
	var is_building := key in ["village_hut", "cabin_stage_0", "cabin_stage_1", "cabin_stage_2", "cabin_stage_3", "cabin_stage_4", "cabin_stage_5"]
	var is_fire := key in ["campfire_lit", "campfire_unlit"]

	if key not in ["fishing_rod", "hunting_bow", "home_bed", "pier_deck", "grass_tuft", "build_stake", "wooden_canoe"] and not is_fire and not bg_layer:
		var sh_w := sprite_width * (0.45 if is_tree else (0.72 if is_building else 0.65))
		var sh_d := maxf(6.0, height * 0.10)
		var sh: Sprite2D = art.ground_shadow(sh_w, sh_d)
		sh.name = "Shadow"
		sh.position = Vector2(2.0, 2.0)
		sh.modulate = Color(0.05, 0.07, 0.04, 0.55)
		node.add_child(sh)

	var illustration: Sprite2D = art.sprite(key, height)
	illustration.name = "Illustration"
	if bg_layer:
		illustration.modulate = Color(0.84, 0.90, 0.84, 0.94)
	elif is_tree or is_bush:
		illustration.modulate = Color(0.96, 0.99, 0.94)
	if key in ["samauma", "buriti", "acai_tree", "castanha_tree", "pequi_tree", "cupuacu_maduro", "banana", "mango", "acerola_tree", "tropical_bush_1", "tropical_bush_2", "heliconia_clump", "coconut_palm", "dende_palm", "especiarias_colhidas"]:
		var wmat := ShaderMaterial.new()
		wmat.shader = WIND_SHADER
		var inv_scale := float(tex.get_height()) / maxf(height, 1.0)
		wmat.set_shader_parameter("amplitude", (3.6 if is_tree else 2.0) * inv_scale)
		wmat.set_shader_parameter("speed", 1.55 if is_tree else 1.85)
		wmat.set_shader_parameter("phase_offset", fmod(pos.x * 0.017 + pos.y * 0.011, TAU))
		wmat.set_shader_parameter("sprite_h", float(tex.get_height()))
		wmat.set_shader_parameter("grounding_strength", 0.28 if is_tree else 0.22)
		illustration.material = wmat
	elif not is_fire and not (site_key in HOME_INDOOR) and key not in ["grass_tuft", "wooden_canoe", "healer", "cook", "weaver", "gardener"]:
		var pmat := ShaderMaterial.new()
		pmat.shader = PAINTERLY_SHADER
		pmat.set_shader_parameter("sprite_h", float(tex.get_height()))
		pmat.set_shader_parameter("grounding_strength", 0.28 if is_building else 0.22)
		illustration.material = pmat
	node.add_child(illustration)

	if is_tree and art.textures.has("grass_tuft") and not bg_layer:
		var tuft: Sprite2D = art.sprite("grass_tuft", maxf(16.0, height * 0.10))
		tuft.position = Vector2(0.0, 4.0)
		tuft.modulate = Color(0.86, 0.94, 0.80, 0.92)
		node.add_child(tuft)

	# No modo plataforma lateral, apenas móveis internos da casa têm colisão sólida
	if solid > 0 and site_key in HOME_INDOOR:
		var col := obstacle(node, solid, minf(48.0, height * 0.24))
		site_obstacles[site_key] = col
	return node

func building_cabin(d: Array) -> Node2D:
	var center: Vector2 = d[0]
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
	# Piso e paredes da sala interna
	_add_floor_segment(display, HOME_FLOOR_RECT.position.x, HOME_FLOOR_RECT.end.x, HOME_FLOOR_RECT.end.y, 40.0, false)
	_add_floor_segment(display, HOME_FLOOR_RECT.position.x - 30.0, HOME_FLOOR_RECT.position.x, HOME_FLOOR_RECT.position.y - 120.0, 360.0, false)
	_add_floor_segment(display, HOME_FLOOR_RECT.end.x, HOME_FLOOR_RECT.end.x + 30.0, HOME_FLOOR_RECT.position.y - 120.0, 360.0, false)

	var mat_outer := Polygon2D.new()
	mat_outer.color = Color("#4d351f", 0.88)
	mat_outer.polygon = PackedVector2Array([Vector2(-42, -26), Vector2(42, -26), Vector2(48, -8), Vector2(-48, -8)])
	inside.add_child(mat_outer)
	var mat_inner := Polygon2D.new()
	mat_inner.color = Color("#87653b", 0.82)
	mat_inner.polygon = PackedVector2Array([Vector2(-34, -23), Vector2(34, -23), Vector2(39, -11), Vector2(-39, -11)])
	inside.add_child(mat_inner)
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

	doorways["home"] = -45.0
	var front := place(d[1], center, d[2], 0, "home")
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
	cabin_lantern_glow.position = center + Vector2(-72, -62)
	cabin_lantern_glow.visible = false
	soil_layer.add_child(cabin_lantern_glow)
	return front

func inside_building(key: String, viewer: Vector2) -> bool:
	if key == "home":
		return HOME_FLOOR_RECT.grow(16.0).has_point(viewer)
	return false

func zone_for_point(p: Vector2) -> String:
	if HOME_FLOOR_RECT.grow(16.0).has_point(p):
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
	return Rect2(zr.position + Vector2(24.0, 20.0), zr.size - Vector2(48.0, 30.0))

func find_nearest_free_spot(pos: Vector2, placed_stations: Dictionary, max_dist: float = 160.0) -> String:
	var best_k := ""
	var best_d := max_dist
	for sk: String in STATION_BUILD_SPOTS:
		if placed_stations.has(sk): continue
		var d := absf(pos.x - STATION_BUILD_SPOTS[sk].x)
		if d < best_d and absf(pos.y - STATION_BUILD_SPOTS[sk].y) < 120.0:
			best_d = d
			best_k = sk
	return best_k

func _on_deck(pos: Vector2) -> bool:
	for dk: Dictionary in DECK_SPANS:
		if pos.x >= float(dk.x0) and pos.x <= float(dk.x1) and pos.y <= float(dk.y) + 10.0:
			return true
	return false

func in_water(pos: Vector2) -> bool:
	if inside_building("home", pos): return false
	if _on_deck(pos): return false
	var z := zone_for_point(pos)
	for ws: Vector2 in WATER_SPANS.get(z, []):
		if pos.x >= ws.x and pos.x <= ws.y and pos.y >= WATER_SURFACE_Y - 12.0:
			return true
	return false

func _near_water_x(pos: Vector2, margin: float = 95.0) -> float:
	var z := zone_for_point(pos)
	for ws: Vector2 in WATER_SPANS.get(z, []):
		if pos.x >= ws.x - margin and pos.x <= ws.y + margin:
			if pos.x < ws.x: return 1.0
			if pos.x > ws.y: return -1.0
			return 1.0
	return 0.0

func water_direction(pos: Vector2, wading: bool) -> Vector2:
	if inside_building("home", pos): return Vector2.ZERO
	if in_water(pos) != wading: return Vector2.ZERO
	var dx := _near_water_x(pos, 85.0)
	if dx != 0.0:
		return Vector2(-dx if wading else dx, 0.0)
	return Vector2.ZERO

func fishing_bank(pos: Vector2, wading: bool) -> bool:
	if inside_building("home", pos): return false
	if _on_deck(pos) and not wading:
		return true
	return water_direction(pos, wading) != Vector2.ZERO

func fishing_cast(pos: Vector2, wading: bool) -> Vector2:
	if inside_building("home", pos) or in_water(pos) != wading: return Vector2.ZERO
	var z := zone_for_point(pos)
	for ws: Vector2 in WATER_SPANS.get(z, []):
		if pos.x >= ws.x - 95.0 and pos.x <= ws.y + 95.0:
			var target_x := clampf(pos.x + (72.0 if pos.x < (ws.x + ws.y) * 0.5 else -72.0), ws.x + 28.0, ws.y - 28.0)
			if _on_deck(pos):
				target_x = clampf(pos.x + 76.0, ws.x + 28.0, ws.y - 28.0)
			return Vector2(target_x, WATER_SURFACE_Y + 6.0)
	return Vector2.ZERO

func can_place_world_object(p: Vector2, min_dist: float = 56.0, allow_indoor: bool = false) -> bool:
	if HOME_FLOOR_RECT.grow(16.0).has_point(p):
		if not allow_indoor or p.distance_to(HOME_ENTRY) < min_dist: return false
		return true
	var zb := zone_bounds(p)
	if not zb.grow(-24.0).has_point(p): return false
	var z := zone_for_point(p)
	for ws: Vector2 in WATER_SPANS.get(z, []):
		if p.x >= ws.x - 42.0 and p.x <= ws.y + 42.0:
			return false
	for k: String in ["home", "healer", "elder", "craftsman", "hunter_npc"]:
		if anchors.has(k) and absf(p.x - anchors[k].x) < min_dist and absf(p.y - anchors[k].y) < 70.0:
			return false
	for k: String in dyn_camp_nodes:
		if dyn_camp_nodes.has(k) and p.distance_to(dyn_camp_nodes[k].position) < min_dist:
			return false
	for sk: String in dyn_station_nodes:
		if p.distance_to(dyn_station_nodes[sk].position) < min_dist:
			return false
	return true

func reveal_rooms(_viewer: Vector2, _delta: float) -> void:
	pass

func _dist_to_trails(_pos: Vector2) -> float:
	return 120.0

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

func _add_gather_site(key: String, sprite_key: String, pos: Vector2, height: float, solid: float = 0.0) -> void:
	visuals[key] = place(sprite_key, pos, height, solid, key)
	var ill := visuals[key].get_node_or_null("Illustration") as Sprite2D
	if ill:
		gather_illustrations[key] = ill
	anchors[key] = pos

func _build_forage_patches(zone: String) -> void:
	var origin: Vector2 = ZONE_RECTS[zone].position
	for patch: Array in FORAGE_PATCHES[zone]:
		_add_gather_site(patch[0], patch[1], origin + Vector2(patch[2]), patch[3], patch[4])

func build(root: Node2D, atlas: RefCounted) -> void:
	art = atlas
	# Os backgrounds de segmento são carregados internamente por _add_zone_side_scenery
	# para a zona mata. As outras zonas mantêm os fundos tradicionais.
	_add_zone_side_scenery(root, "mata", null, null)
	_add_zone_side_scenery(root, "varzea", bg_varzea_tex, g_tile)
	_add_zone_side_scenery(root, "costa", bg_costa_tex, g_tile, 12650.0, s_tile)

	root.add_child(soil_layer)
	display = Node2D.new()
	display.y_sort_enabled = false
	root.add_child(display)

	# Decks sólidos de ponte e trapiches (one-way para pular de baixo pra cima!)
	for dk: Dictionary in DECK_SPANS:
		_add_floor_segment(root, float(dk.x0), float(dk.x1), float(dk.y), 18.0, true)

	for key: String in SITES:
		var d: Array = SITES[key]
		if key == "home":
			visuals[key] = building_cabin(d)
			anchors[key] = d[0] + Vector2(doorways.get(key, 0.0), 0.0)
		else:
			visuals[key] = place(d[1], d[0], d[2], d[3], key)
			anchors[key] = d[0]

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

func _build_station_spots() -> void:
	for sk: String in STATION_BUILD_SPOTS:
		var pos: Vector2 = STATION_BUILD_SPOTS[sk]
		var marker := Node2D.new()
		marker.position = pos
		marker.z_index = -1
		display.add_child(marker)
		if art.textures.has("mossy_boulder_1"):
			var stone_l: Sprite2D = art.sprite("mossy_boulder_1", 12)
			stone_l.position = Vector2(-18, 2)
			stone_l.modulate = Color(0.86, 0.88, 0.88, 0.72)
			marker.add_child(stone_l)
			var stone_r: Sprite2D = art.sprite("mossy_boulder_2", 11)
			stone_r.position = Vector2(18, 2)
			stone_r.modulate = Color(0.86, 0.88, 0.88, 0.72)
			marker.add_child(stone_r)
		station_spot_markers[sk] = marker
		anchors[sk] = pos

func _build_indigenous_village() -> void:
	for hut_cfg: Array in [
		["village_hut", Vector2(3180, GROUND_Y), 210, true, Color(0.95, 0.93, 0.89)],
		["village_hut", Vector2(3540, GROUND_Y), 228, false, Color(1.0, 0.98, 0.94)],
		["village_hut", Vector2(4040, GROUND_Y), 205, true, Color(0.93, 0.95, 0.90)]
	]:
		var hnode := place(hut_cfg[0], hut_cfg[1], hut_cfg[2], 0, "", true)
		var hill := hnode.get_node_or_null("Illustration") as Sprite2D
		if hill:
			hill.modulate = hut_cfg[4]
			if bool(hut_cfg[3]): hill.flip_h = true

	var village_fire := place("campfire_lit", Vector2(3390, GROUND_Y), 54, 0)
	var v_unlit_mat := CanvasItemMaterial.new()
	var vfire_ill := village_fire.get_node_or_null("Illustration") as Sprite2D
	if vfire_ill: vfire_ill.material = v_unlit_mat
	var vglow := Sprite2D.new()
	vglow.texture = _make_glow_texture()
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	vglow.material = add_mat
	vglow.scale = Vector2(5.0, 3.2)
	vglow.modulate = Color(1.0, 0.80, 0.38, 0.88)
	vglow.position = village_fire.position - Vector2(0, 18)
	soil_layer.add_child(vglow)
	_add_campfire_smoke(village_fire, true)

	place("village_log_bench_ew", Vector2(3315, GROUND_Y), 32, 0)
	place("village_log_bench_ew", Vector2(3465, GROUND_Y), 32, 0)
	place("indigenous_pots", Vector2(3250, GROUND_Y), 28, 0)
	place("indigenous_pots", Vector2(3620, GROUND_Y), 28, 0)
	place("paje_herb_space", Vector2(3760, GROUND_Y), 78, 0)
	place("fish_drying_rack", Vector2(3940, GROUND_Y), 84, 0)

	for npc_cfg: Array in [
		["hunter_npc", "gardener", Vector2(3120, GROUND_Y)],
		["elder", "cook", Vector2(3340, GROUND_Y)],
		["healer", "healer", Vector2(3500, GROUND_Y)],
		["craftsman", "weaver", Vector2(3650, GROUND_Y)]
	]:
		var key: String = npc_cfg[0]
		visuals[key] = place(npc_cfg[1], npc_cfg[2], 88, 0)
		var ill := visuals[key].get_node("Illustration") as Sprite2D
		if ill: residents[key] = ill
		anchors[key] = npc_cfg[2]

func _build_igarape() -> void:
	# Ponte rústica atravessando todo o igarapé da Zona 1 (x = 2495..2965)
	var b_tex: Texture2D = art.textures["wooden_bridge"]
	var bridge_spr := Sprite2D.new()
	bridge_spr.texture = b_tex
	bridge_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	bridge_spr.position = Vector2(2730.0, GROUND_Y + 6.0)
	bridge_spr.scale = Vector2(490.0 / float(b_tex.get_width()), 118.0 / float(b_tex.get_height()))
	bridge_spr.z_index = -1
	soil_layer.add_child(bridge_spr)

	# Trapiche de pesca na margem oeste
	var p_tex: Texture2D = art.textures["pier_deck"]
	var pier_spr := Sprite2D.new()
	pier_spr.texture = p_tex
	pier_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pier_spr.position = Vector2(2468.0, GROUND_Y + 12.0)
	pier_spr.scale = Vector2(130.0 / float(p_tex.get_width()), 78.0 / float(p_tex.get_height()))
	pier_spr.z_index = -1
	soil_layer.add_child(pier_spr)

	var pier_node := Node2D.new()
	pier_node.position = Vector2(2455, GROUND_Y)
	display.add_child(pier_node)
	visuals["pier"] = pier_node
	anchors["pier"] = pier_node.position

	var stream_pt := Node2D.new()
	stream_pt.position = Vector2(2420, GROUND_Y)
	display.add_child(stream_pt)
	visuals["stream_water"] = stream_pt
	anchors["stream_water"] = stream_pt.position

	# Vitórias-régias e canoa na superfície da água
	for lx: Array in [
		["vitoria_folha", 2580.0, 32.0],
		["vitoria_flor", 2720.0, 36.0],
		["vitoria_broto", 2860.0, 30.0]
	]:
		var lspr: Sprite2D = art.sprite(lx[0], lx[2])
		lspr.position = Vector2(lx[1], WATER_SURFACE_Y + 8.0)
		lspr.z_index = 3
		soil_layer.add_child(lspr)

	var canoe := place("wooden_canoe", Vector2(2910, WATER_SURFACE_Y + 18.0), 62, 0)
	canoe.z_index = 2

func _build_biodiversity() -> void:
	# Bosques frutíferos ao longo da fase lateral Zona 1
	for grove_cfg: Array in [
		["bananal", "banana", Vector2(1380, GROUND_Y), 156, 78.0],
		["acaizal", "acai_tree", Vector2(1680, GROUND_Y), 196, 84.0],
		["castanhal", "castanha_tree", Vector2(2040, GROUND_Y), 224, 92.0],
		["guaranazal", "guarana_em_fruto", Vector2(4320, GROUND_Y), 92, 68.0],
		["cupuacuzal", "cupuacu_maduro", Vector2(4680, GROUND_Y), 182, 86.0]
	]:
		var g_name: String = grove_cfg[0]
		var spr_k: String = grove_cfg[1]
		var origin: Vector2 = grove_cfg[2]
		var step_x: float = float(grove_cfg[4])
		for i in range(4):
			var foot := Vector2(origin.x + float(i) * step_x, origin.y)
			var h_val := float(grove_cfg[3]) * (0.94 + 0.08 * (i % 3))
			var node := place(spr_k, foot, h_val, 0)
			var ill := node.get_node("Illustration") as Sprite2D
			if ill and i % 2 == 1 and g_name not in ["cupuacuzal", "guaranazal"]: ill.flip_h = true
			var key := g_name if i == 0 else "%s/%d" % [g_name, i]
			anchors[key] = foot

	# Coletáveis (lenha, feixes, breu, argila) — alguns em cima das plataformas puláveis!
	var wood_coords := {
		"wood_clareira": [Vector2(670, GROUND_Y), "firewood", 30],
		"wood_norte": [Vector2(1480, 452.0), "firewood", 30],
		"wood_igarape": [Vector2(2360, GROUND_Y), "firewood", 30],
		"wood_mata_sul": [Vector2(4560, 446.0), "firewood", 30],
		"shelter_pile_1": [Vector2(960, 448.0), "shelter_bundle", 38],
		"shelter_pile_2": [Vector2(2110, 446.0), "shelter_bundle", 38],
		"shelter_pile_3": [Vector2(4210, GROUND_Y), "shelter_bundle", 38],
		"breu_tree_1": [Vector2(1790, 362.0), "breu_resin", 28],
		"breu_tree_2": [Vector2(2730, 428.0), "breu_resin", 28],
		"clay_igarape_1": [Vector2(2430, GROUND_Y), "clay_lump", 28],
		"clay_igarape_2": [Vector2(3015, GROUND_Y), "clay_lump", 28],
		"clay_igarape_3": [Vector2(3060, GROUND_Y), "clay_lump", 28]
	}
	for wk: String in wood_coords:
		var wc: Array = wood_coords[wk]
		var sh: Sprite2D = art.ground_shadow(32, 9)
		sh.position = wc[0] + Vector2(3, 1)
		sh.modulate = Color(0.08, 0.07, 0.05, 0.72)
		soil_layer.add_child(sh)
		wood_shadows[wk] = sh
		var wspr: Sprite2D = art.sprite(wc[1], float(wc[2]))
		wspr.position = wc[0]
		wspr.z_index = 0
		display.add_child(wspr)
		wood_visuals[wk] = wspr
		anchors[wk] = wc[0]

	var herb_coords := {
		"herb_copaiba_1": [Vector2(1010, GROUND_Y), "herb_alecrim"],
		"herb_copaiba_2": [Vector2(3920, 450.0), "herb_alecrim"],
		"herb_andiroba_1": [Vector2(1540, GROUND_Y), "herb_camomila"],
		"herb_andiroba_2": [Vector2(2290, GROUND_Y), "herb_camomila"],
		"herb_jambu_mata": [Vector2(3035, GROUND_Y), "herb_cidreira"],
		"herb_capim_1": [Vector2(220, GROUND_Y), "herb_cidreira"],
		"herb_capim_2": [Vector2(1890, GROUND_Y), "herb_cidreira"],
		"herb_pariri_1": [Vector2(3890, GROUND_Y), "herb_alecrim"],
		"herb_pariri_2": [Vector2(4490, GROUND_Y), "herb_alecrim"]
	}
	for hk: String in herb_coords:
		var hc: Array = herb_coords[hk]
		var hsh: Sprite2D = art.ground_shadow(20, 6)
		hsh.position = hc[0] + Vector2(2, 1)
		hsh.modulate = Color(0.12, 0.11, 0.07, 0.70)
		soil_layer.add_child(hsh)
		herb_shadows[hk] = hsh
		var hspr: Sprite2D = art.sprite(hc[1], 30)
		hspr.position = hc[0]
		hspr.z_index = 0
		display.add_child(hspr)
		herbs_visuals[hk] = hspr
		anchors[hk] = hc[0]

	_add_gather_site("pedra_clareira", "mossy_boulder_1", Vector2(820, GROUND_Y), 52, 0)
	_add_gather_site("pedra_abrigo", "mossy_boulder_2", Vector2(180, GROUND_Y), 50, 0)
	_add_gather_site("pedra_trilha", "mossy_boulder_1", Vector2(1610, GROUND_Y), 54, 0)
	_add_gather_site("pedra_igarape_1", "mossy_boulder_2", Vector2(2390, GROUND_Y), 52, 0)
	_add_gather_site("pedra_igarape_2", "mossy_boulder_1", Vector2(3085, GROUND_Y), 50, 0)
	_build_forage_patches("mata")
	_add_gather_site("cipo_clareira", "castanha_tree", Vector2(1190, GROUND_Y), 226, 0)
	_add_gather_site("cipo_igarape", "pequi_tree", Vector2(2320, GROUND_Y), 210, 0)
	for k: String in ["cipo_clareira", "cipo_igarape"]:
		var hanging: Sprite2D = art.sprite("hanging_vine", 105)
		hanging.position = Vector2(-8, -33)
		visuals[k].add_child(hanging)

	# Moldura rica de árvores e sub-bosque ao fundo (bg_layer = true para dar profundidade!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var bg_trees := ["samauma", "castanha_tree", "buriti", "acai_tree", "pequi_tree", "mango", "acerola_tree"]
	var bushes := ["tropical_bush_1", "tropical_bush_2", "heliconia_clump"]
	for x_i in range(120, 5050, 210):
		if x_i >= 2440 and x_i <= 3020: continue
		if x_i >= 300 and x_i <= 560: continue
		if x_i >= 3120 and x_i <= 4100: continue
		var sp: String = bg_trees[rng.randi_range(0, bg_trees.size() - 1)]
		var h_t := rng.randf_range(195.0, 285.0)
		place(sp, Vector2(float(x_i) + rng.randf_range(-40.0, 40.0), GROUND_Y + 4.0), h_t, 0, "", true)
	for x_b in range(140, 5040, 155):
		if x_b >= 2450 and x_b <= 3000: continue
		var bk: String = bushes[rng.randi_range(0, bushes.size() - 1)]
		place(bk, Vector2(float(x_b) + rng.randf_range(-25.0, 25.0), GROUND_Y + 3.0), rng.randf_range(58.0, 86.0), 0, "", true)

func _build_varzea_zone() -> void:
	var vo := ZONE_RECTS["varzea"].position # (6000, 0)
	_build_forage_patches("varzea")

	# Pastagem rústica & curral
	for fx: float in [1560.0, 1650.0, 1740.0, 1830.0]:
		place("pasture_fence", vo + Vector2(fx, GROUND_Y), 56, 0, "", true)
	_add_gather_site("curral_vaca", "cow", vo + Vector2(1630, GROUND_Y), 84, 0)
	_add_gather_site("curral_boi", "bull_pasture", vo + Vector2(1740, GROUND_Y), 88, 0)
	_add_gather_site("curral_galinheiro", "hen", vo + Vector2(1815, GROUND_Y), 28, 0)
	curral_bases["curral_vaca"] = vo + Vector2(1630, GROUND_Y)
	curral_bases["curral_boi"] = vo + Vector2(1740, GROUND_Y)
	curral_bases["curral_galinheiro"] = vo + Vector2(1815, GROUND_Y)

	# Barreiro dos javalis
	var mud := Sprite2D.new()
	mud.texture = preload("res://assets/barreiro.webp")
	mud.position = vo + Vector2(2040, GROUND_Y + 4.0)
	mud.scale = Vector2(260.0 / float(mud.texture.get_width()), 56.0 / float(mud.texture.get_height()))
	mud.z_index = -1
	soil_layer.add_child(mud)
	anchors["boar_tracks"] = vo + Vector2(2040, GROUND_Y)

	# Arrozais alagáveis & água da várzea
	var ptex := _make_paddy_texture()
	for arroz_k: String in ["crop_arroz_1", "crop_arroz_2"]:
		if visuals.has(arroz_k):
			var paddy := Sprite2D.new()
			paddy.texture = ptex
			paddy.position = visuals[arroz_k].position + Vector2(0, 2)
			paddy.scale = Vector2(1.4, 0.8)
			paddy.z_index = -1
			soil_layer.add_child(paddy)

	_add_gather_site("varzea_pedra", "mossy_boulder_1", vo + Vector2(3160, GROUND_Y), 64, 0)
	_add_gather_site("varzea_pedra_oeste", "mossy_boulder_2", vo + Vector2(440, GROUND_Y), 56, 0)
	var water_v := Node2D.new()
	water_v.position = vo + Vector2(3485, GROUND_Y)
	display.add_child(water_v)
	visuals["water_varzea"] = water_v
	anchors["water_varzea"] = water_v.position

	# Árvores e vegetação de fundo na Várzea
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var v_trees := ["buriti", "acai_tree", "mango", "castanha_tree", "pequi_tree", "acerola_tree", "banana"]
	for x_v in range(220, 4280, 290):
		if x_v >= 3480 and x_v <= 3980: continue
		place(v_trees[rng.randi_range(0, v_trees.size() - 1)], vo + Vector2(float(x_v), GROUND_Y + 4.0), rng.randf_range(185.0, 248.0), 0, "", true)
	for lx: float in [3610.0, 3760.0, 3870.0]:
		var vspr: Sprite2D = art.sprite("vitoria_flor", 30)
		vspr.position = vo + Vector2(lx, WATER_SURFACE_Y + 8.0)
		vspr.z_index = 3
		soil_layer.add_child(vspr)

func _build_costa_zone() -> void:
	var co := ZONE_RECTS["costa"].position # (11200, 0)
	_build_forage_patches("costa")
	_add_gather_site("costa_coco_1", "coconut_palm", co + Vector2(470, GROUND_Y), 268, 0)
	_add_gather_site("costa_coco_2", "coconut_palm", co + Vector2(1010, GROUND_Y), 268, 0)
	_add_gather_site("costa_dende_1", "dende_palm", co + Vector2(730, GROUND_Y), 258, 0)
	_add_gather_site("costa_dende_2", "dende_palm", co + Vector2(1270, GROUND_Y), 258, 0)
	_add_gather_site("costa_sal", "sea_salt_rock", co + Vector2(2140, GROUND_Y), 64, 0)
	place("salt_drying_beds", co + Vector2(2290, GROUND_Y), 62, 0)
	_add_gather_site("costa_camarao", "shrimp_trap", co + Vector2(2560, GROUND_Y), 34, 0)
	_add_gather_site("costa_peixe", "build_stake", co + Vector2(2880, WATER_SURFACE_Y + 6.0), 64, 0)
	anchors["costa_peixe"] = co + Vector2(2860, GROUND_Y)

	# Trapiche rústico sobre o estuário da Foz
	var fp_tex: Texture2D = art.textures["foz_pier"]
	var foz_pier_spr := Sprite2D.new()
	foz_pier_spr.texture = fp_tex
	foz_pier_spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	foz_pier_spr.position = co + Vector2(2805.0, GROUND_Y + 18.0)
	foz_pier_spr.scale = Vector2(440.0 / float(fp_tex.get_width()), 110.0 / float(fp_tex.get_height()))
	foz_pier_spr.z_index = -1
	soil_layer.add_child(foz_pier_spr)

	var foz_pier_node := Node2D.new()
	foz_pier_node.position = co + Vector2(2920, GROUND_Y)
	display.add_child(foz_pier_node)
	visuals["foz_pier"] = foz_pier_node
	anchors["foz_pier"] = foz_pier_node.position

	var canoe := place("wooden_canoe", co + Vector2(3160, WATER_SURFACE_Y + 18.0), 72, 0)
	canoe.z_index = 2

	for cx: float in [240.0, 620.0, 1560.0, 1980.0, 2420.0]:
		place("coconut_palm" if int(cx) % 3 != 0 else "dende_palm", co + Vector2(cx, GROUND_Y + 4.0), 262.0, 0, "", true)

func nearest(pos: Vector2, cursor: bool = false) -> String:
	var best := 84.0 if cursor else 74.0
	var target := ""
	for key: String in anchors:
		if key in HOME_INDOOR and not inside_building("home", pos): continue
		if visuals.has(key) and not visuals[key].visible: continue
		var dist := pos.distance_to(anchors[key])
		if cursor and residents.has(key):
			dist = minf(dist, pos.distance_to(anchors[key] - Vector2(0, 42)))
		if (herbs_visuals.has(key) or wood_visuals.has(key)) and dist > 56.0: continue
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
				art.paint(p_ill, "fish_pen" if built_int == 1 else "build_stake", 92.0 if built_int == 1 else 56.0)
				p_ill.modulate = Color(0.84, 0.90, 0.88) if built_int == 1 else Color.WHITE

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

	for ck: String in curral_bases:
		if not visuals.has(ck): continue
		var base_p: Vector2 = curral_bases[ck]
		var spd := 0.28 if ck == "curral_galinheiro" else 0.14
		var rad_x := 22.0 if ck == "curral_galinheiro" else 28.0
		var ph := now * spd + float(ck.hash() % 11)
		var next_p := Vector2(base_p.x + sin(ph) * rad_x, base_p.y)
		var cnode: Node2D = visuals[ck]
		var dx := next_p.x - cnode.position.x
		cnode.position = next_p
		anchors[ck] = next_p
		var cill := cnode.get_node_or_null("Illustration") as Sprite2D
		if cill and absf(dx) > 0.03:
			cill.flip_h = dx < 0.0

func _sync_dynamic_objects(survival: RefCounted) -> void:
	var c_map: Dictionary = survival.state.get("campfires", {})
	var dead_camps: Array[String] = []
	for fk: String in dyn_camp_nodes:
		if not c_map.has(fk): dead_camps.append(fk)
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
		if not cf.has("pos") or not cf.pos is Array or cf.pos.size() < 2: continue
		var pos := Vector2(float(cf.pos[0]), float(cf.pos[1]))
		if not dyn_camp_nodes.has(fk):
			var lit_now: bool = survival.campfire_lit(fk)
			var node := place("campfire_lit" if lit_now else "campfire_unlit", pos, 56.0 if lit_now else 42.0, 0, fk)
			var c_ill := node.get_node_or_null("Illustration") as Sprite2D
			if c_ill:
				c_ill.flip_h = bool(cf.get("flip_h", false))
				gather_illustrations[fk] = c_ill
			dyn_camp_nodes[fk] = node
			visuals[fk] = node
			anchors[fk] = pos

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
			if c_ill and lit_now: c_ill.material = fire_unlit_mat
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
		if not p_map.has(sk): dead_st.append(sk)
	for sk: String in dead_st:
		(dyn_station_nodes[sk] as Node2D).queue_free()
		dyn_station_nodes.erase(sk)
		visuals.erase(sk)
		anchors.erase(sk)

	for sk: String in p_map:
		var ps: Dictionary = p_map[sk]
		if not ps.has("pos") or not ps.pos is Array or ps.pos.size() < 2: continue
		var pos := Vector2(float(ps.pos[0]), float(ps.pos[1]))
		if not dyn_station_nodes.has(sk):
			var stype := str(ps.get("type", ""))
			var sdef: Dictionary = survival.station_def(stype)
			var spr_key := str(sdef.get("sprite", "clay_oven"))
			var spr_h := float(sdef.get("height", 104))
			var snode := place(spr_key, pos, spr_h, 0, sk)
			var ill := snode.get_node_or_null("Illustration") as Sprite2D
			if ill: ill.flip_h = bool(ps.get("flip_h", false))
			dyn_station_nodes[sk] = snode

# --- Funções de colisão e texturas auxiliares (correção de build) ---

func _add_floor_segment(root: Node2D, x0: float, x1: float, y: float, height: float, is_platform: bool = false) -> void:
	"""Cria um CollisionShape2D retangular para piso ou plataforma."""
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(maxf(1.0, x1 - x0), height)
	col.shape = shape
	col.position = Vector2((x0 + x1) * 0.5, y - height * 0.5)
	if is_platform:
		col.set_one_way_collision(true)
		col.one_way_collision_margin = 4.0
	root.add_child(col)

func obstacle(node: Node2D, size: float, depth: float) -> CollisionShape2D:
	"""Cria um CollisionShape2D retangular centrado no nó."""
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(size, depth)
	col.shape = shape
	col.position = Vector2.ZERO
	node.add_child(col)
	return col

func _make_glow_texture() -> ImageTexture:
	"""Cria uma textura radial de brilho para fogueiras e lanternas."""
	var sz := 64
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var center := Vector2((sz - 1) * 0.5, (sz - 1) * 0.5)
	var rad := sz * 0.45
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x, y).distance_to(center) / rad
			if d < 1.0:
				var a := pow(1.0 - d, 1.8)
				img.set_pixel(x, y, Color(1.0, 0.85, 0.55, a))
			else:
				img.set_pixel(x, y, Color(1.0, 0.85, 0.55, 0.0))
	return ImageTexture.create_from_image(img)

func _make_paddy_texture() -> ImageTexture:
	"""Cria uma textura simples para canteiro de arroz alagado."""
	var sz := 32
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	for y in range(sz):
		for x in range(sz):
			var a := 0.55 + 0.15 * sin(float(x) * 0.5) * cos(float(y) * 0.5)
			img.set_pixel(x, y, Color(0.12, 0.45, 0.48, a))
	return ImageTexture.create_from_image(img)

# --- Métodos chamados por village.gd ---

func refresh(survival: RefCounted) -> void:
	"""Sincroniza objetos dinâmicos (fogues, estações) com o estado do jogo."""
	_sync_dynamic_objects(survival)

func update_canopy_fade(viewer: Vector2, delta: float) -> void:
	"""Aplica fade de opacidade em copas de árvores na frente do jogador (stub)."""
	# Implementação básica: não faz fade por enquanto para evitar regressões
	pass

func face_speaker(key: String, target_pos: Vector2) -> void:
	"""Faz o NPC virar o rosto em direção ao jogador (stub)."""
	# Implementação básica: não faz rotação de rosto por enquanto
	pass