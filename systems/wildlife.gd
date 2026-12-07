extends RefCounted

const Survival = preload("res://systems/survival.gd")
const Weather = preload("res://systems/weather.gd")
const SILHOUETTE_SHADOW_SHADER = preload("res://systems/silhouette_shadow.gdshader")

const ANIM_FRAMES := {
	"javali": ["javali_0", "javali_1", "javali_2", "javali_1"],
	"onca": ["onca_0", "onca_1", "onca_2", "onca_3"],
	"cutia": ["cutia_0", "cutia_1", "cutia_2", "cutia_3"],
	"mutum": ["mutum_0", "mutum_1", "mutum_2", "mutum_3"],
	"jararaca": ["jararaca_0", "jararaca_1", "jararaca_2", "jararaca_1"],
	"lacraia": ["lacraia_0", "lacraia_1", "lacraia_2", "lacraia_1"]
}

const SPAWNS := [
	{"id": "snake_1", "species": "Jararaca", "anim": "jararaca", "height": 22.0, "home": Vector2(1280, 620), "radius": 110.0, "speed": 68.0, "hostile": true, "hp": 2},
	{"id": "snake_2", "species": "Jararaca", "anim": "jararaca", "height": 22.0, "home": Vector2(880, 1460), "radius": 120.0, "speed": 72.0, "hostile": true, "hp": 2},
	{"id": "centipede_1", "species": "Lacraia", "anim": "lacraia", "height": 15.0, "home": Vector2(1560, 960), "radius": 95.0, "speed": 78.0, "hostile": true, "hp": 1},
	{"id": "centipede_2", "species": "Lacraia", "anim": "lacraia", "height": 15.0, "home": Vector2(7250, 385), "radius": 95.0, "speed": 80.0, "hostile": true, "hp": 1},
	{"id": "jaguar_1", "species": "Onça-pintada", "anim": "onca", "height": 66.0, "home": Vector2(1420, 1520), "radius": 240.0, "speed": 134.0, "hostile": true, "hp": 4},
	{"id": "prey_1", "species": "Cutia", "anim": "cutia", "height": 31.0, "home": Vector2(980, 920), "radius": 150.0, "speed": 96.0, "hostile": false, "hp": 1},
	{"id": "prey_2", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(1740, 1080), "radius": 140.0, "speed": 92.0, "hostile": false, "hp": 1},
	{"id": "prey_3", "species": "Paca", "anim": "paca", "height": 34.0, "home": Vector2(10055, 1080), "radius": 110.0, "speed": 98.0, "hostile": false, "hp": 1},
	{"id": "prey_varzea_1", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(6650, 620), "radius": 145.0, "speed": 90.0, "hostile": false, "hp": 1},
	{"id": "prey_varzea_2", "species": "Cutia", "anim": "cutia", "height": 32.0, "home": Vector2(7380, 1460), "radius": 150.0, "speed": 94.0, "hostile": false, "hp": 1},
	{"id": "prey_costa_2", "species": "Cutia", "anim": "cutia", "height": 31.0, "home": Vector2(10522, 822), "radius": 100.0, "speed": 94.0, "hostile": false, "hp": 1},
	{"id": "prey_costa_1", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(10180, 820), "radius": 145.0, "speed": 92.0, "hostile": false, "hp": 1},
	{"id": "javali_1", "species": "Javali", "anim": "javali", "height": 45.0, "home": Vector2(6907, 1395), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"},
	{"id": "javali_2", "species": "Javali", "anim": "javali", "height": 42.0, "home": Vector2(6980, 1357), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"},
	{"id": "javali_3", "species": "Javali", "anim": "javali", "height": 37.0, "home": Vector2(7020, 1428), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"},
	# Predadores adicionais
	{"id": "onca_parda_1", "species": "Onça-parda", "anim": "onca_parda", "height": 62.0, "home": Vector2(1060, 260), "radius": 200.0, "speed": 130.0, "hostile": true, "hp": 4},
	{"id": "jaguatirica_1", "species": "Jaguatirica", "anim": "jaguatirica", "height": 42.0, "home": Vector2(6480, 320), "radius": 170.0, "speed": 118.0, "hostile": true, "hp": 2},
	{"id": "jacare_1", "species": "Jacaré-açu", "anim": "jacare_acu", "height": 72.0, "home": Vector2(2258, 1525), "radius": 38.0, "speed": 68.0, "hostile": true, "hp": 3},
	{"id": "jacare_2", "species": "Jacaré-açu", "anim": "jacare_acu", "height": 72.0, "home": Vector2(10915, 1180), "radius": 65.0, "speed": 68.0, "hostile": true, "hp": 3},
	{"id": "sucuri_1", "species": "Sucuri", "anim": "sucuri", "height": 64.0, "home": Vector2(7960, 1140), "radius": 75.0, "speed": 54.0, "hostile": true, "hp": 3},
	# Caça adicional e ave terrestre
	{"id": "tatu_1", "species": "Tatu", "anim": "tatu", "height": 26.0, "home": Vector2(10380, 580), "radius": 115.0, "speed": 82.0, "hostile": false, "hp": 1},
	{"id": "capivara_1", "species": "Capivara", "anim": "capivara", "height": 46.0, "home": Vector2(7820, 960), "radius": 135.0, "speed": 88.0, "hostile": false, "hp": 2},
	{"id": "caititu_1", "species": "Caititu", "anim": "caititu", "height": 38.0, "home": Vector2(540, 1240), "radius": 140.0, "speed": 94.0, "hostile": false, "hp": 2},
	{"id": "queixada_1", "species": "Queixada", "anim": "queixada", "height": 42.0, "home": Vector2(1380, 280), "radius": 150.0, "speed": 96.0, "hostile": false, "hp": 2},
	{"id": "anta_1", "species": "Anta", "anim": "anta", "height": 64.0, "home": Vector2(6560, 980), "radius": 160.0, "speed": 92.0, "hostile": false, "hp": 3},
	{"id": "veado_1", "species": "Veado", "anim": "veado", "height": 68.0, "home": Vector2(6460, 1180), "radius": 175.0, "speed": 112.0, "hostile": false, "hp": 2},
	{"id": "jacamim_1", "species": "Jacamim", "anim": "jacamim", "height": 34.0, "home": Vector2(1140, 1180), "radius": 130.0, "speed": 90.0, "hostile": false, "hp": 1},
	# Peçonhentos adicionais
	{"id": "surucucu_1", "species": "Surucucu", "anim": "surucucu", "height": 26.0, "home": Vector2(1540, 270), "radius": 100.0, "speed": 72.0, "hostile": true, "hp": 2},
	{"id": "coral_1", "species": "Cobra-coral", "anim": "cobra_coral", "height": 22.0, "home": Vector2(1180, 1660), "radius": 90.0, "speed": 66.0, "hostile": true, "hp": 1},
	{"id": "scorpion_1", "species": "Escorpião", "anim": "escorpiao", "height": 18.0, "home": Vector2(10420, 460), "radius": 85.0, "speed": 62.0, "hostile": true, "hp": 1},
	{"id": "armadeira_1", "species": "Aranha-armadeira", "anim": "aranha_armadeira", "height": 20.0, "home": Vector2(340, 1040), "radius": 85.0, "speed": 76.0, "hostile": true, "hp": 1}
]

const VENOMOUS_SPECIES := ["Jararaca", "Surucucu", "Cobra-coral", "Escorpião", "Lacraia", "Aranha-armadeira"]
const PREDATOR_SPECIES := ["Onça-pintada", "Onça-parda", "Jaguatirica", "Jacaré-açu", "Sucuri"]

# Trechos pelo pasto e borda da mata, terminando no ponto de lama de cada animal.
const BOAR_ROUTE := [
	Vector2(12, -75), Vector2(84, -106), Vector2(156, -65),
	Vector2(151, 29), Vector2(80, 85), Vector2(14, 63), Vector2.ZERO
]
const BOAR_QUIET_TIME := 1.4

const OBSERVATION_SECONDS := 2.0
const OBSERVATION_DISTANCE := 210.0
const FLEE_DISTANCE := 135.0
const HUNT_VIGOR := 6.0
const DROP_REACH := 58.0

const RESPAWN_TIME := 38.0
const SAFE_ZONES := [
	[Vector2(450, 520), 210.0],  # Clareira imediata do abrigo
	[Vector2(2220, 520), 290.0]  # Aldeia indígena protegida
]

var entities: Array[Dictionary] = []
var nodes: Dictionary = {}
var alert_badges: Dictionary = {}
var drop_nodes: Dictionary = {}
var ambient_layer: Node2D
var water_life_layer: Node2D
var ambient_motes: Array[CPUParticles2D] = []
var ambient_fauna: Array[Dictionary] = []
var mosquito_clouds: Array[Dictionary] = []
var electric_eels: Array[Dictionary] = []
var ant_trails: Array[Dictionary] = []
var _eel_cooldowns: Dictionary = {}
var _mosquito_exposure: Dictionary = {}
var _ambient_observers: Dictionary = {}
var _display_critter_nodes: Array[Node2D] = []
var art_ref: RefCounted

static func clamp_to_zone(pt: Vector2, home: Vector2) -> Vector2:
	if home.x >= 9600.0:
		return pt.clamp(Vector2(9690, 140), Vector2(11000, 1360))
	if home.x >= 6000.0:
		return pt.clamp(Vector2(6090, 160), Vector2(8020, 1690))
	return pt.clamp(Vector2(110, 210), Vector2(2760, 2060))

static func _zone_of(pt: Vector2) -> int:
	if pt.x >= 9600.0: return 2
	if pt.x >= 6000.0: return 1
	return 0

func build(display: Node2D, art: RefCounted) -> void:
	art_ref = art
	for k: String in nodes:
		if is_instance_valid(nodes[k]):
			nodes[k].queue_free()
	for holder: Node2D in drop_nodes.values():
		if is_instance_valid(holder):
			holder.queue_free()
	for dnode: Node2D in _display_critter_nodes:
		if is_instance_valid(dnode):
			dnode.queue_free()
	_display_critter_nodes.clear()
	if is_instance_valid(ambient_layer):
		ambient_layer.queue_free()
	if is_instance_valid(water_life_layer):
		water_life_layer.queue_free()
	entities.clear()
	nodes.clear()
	alert_badges.clear()
	drop_nodes.clear()
	ambient_motes.clear()
	ambient_fauna.clear()
	mosquito_clouds.clear()
	electric_eels.clear()
	ant_trails.clear()
	_eel_cooldowns.clear()
	_mosquito_exposure.clear()
	_ambient_observers.clear()

	water_life_layer = Node2D.new()
	water_life_layer.z_index = -1
	display.add_child(water_life_layer)

	ambient_layer = Node2D.new()
	ambient_layer.z_index = 45
	display.add_child(ambient_layer)
	_build_ambient_life(display, art)
	for cfg: Dictionary in SPAWNS:
		var ent := cfg.duplicate(true)
		ent["pos"] = cfg.home
		ent["vel"] = Vector2.ZERO
		ent["hp_cur"] = int(cfg.hp)
		ent["respawn_at"] = 0.0
		ent["cooldown"] = 0.0
		ent["windup"] = 0.0
		ent["hit_flash"] = 0.0
		ent["alert"] = false
		ent["anim_phase"] = 0.0
		ent["frame_key"] = ""
		if ent.anim == "javali":
			ent["route_step"] = 0
			ent["mud_wait"] = float(str(ent.id).get_slice("_", 1).to_int()) * 1.4
		entities.append(ent)

		var holder := Node2D.new()
		holder.position = cfg.home
		display.add_child(holder)
		var first_frame: String = ANIM_FRAMES[cfg.anim][0] if ANIM_FRAMES.has(cfg.anim) else str(cfg.anim)
		var cast_sh: Sprite2D = art.sprite(first_frame, float(cfg.height))
		cast_sh.name = "CastShadow"
		cast_sh.z_index = -1
		var smat := ShaderMaterial.new()
		smat.shader = SILHOUETTE_SHADOW_SHADER
		var ftex: Texture2D = art.textures[first_frame]
		smat.set_shader_parameter("sprite_h", float(ftex.get_height()))
		smat.set_shader_parameter("skew_x", 0.44)
		smat.set_shader_parameter("squash_y", 0.28)
		smat.set_shader_parameter("shadow_opacity", 0.32)
		cast_sh.material = smat
		holder.add_child(cast_sh)
		var sh_w := float(cfg.height) * (1.15 if str(cfg.anim).begins_with("onca") or cfg.anim == "jaguatirica" else 0.78)
		var contact_sh: Sprite2D = art.ground_shadow(sh_w, maxf(6.0, float(cfg.height) * 0.18))
		contact_sh.position = Vector2(2.0, 1.0)
		contact_sh.modulate = Color(0.06, 0.08, 0.04, 0.46)
		holder.add_child(contact_sh)
		var spr: Sprite2D = art.sprite(first_frame, float(cfg.height))
		spr.name = "Sprite"
		ent["frame_key"] = first_frame
		ent["base_scale"] = spr.scale
		holder.add_child(spr)

		var badge := Label.new()
		badge.text = "!"
		badge.position = Vector2(-6, -float(cfg.height) - 24.0)
		badge.add_theme_font_size_override("font_size", 18)
		badge.add_theme_color_override("font_color", Color("#ff5b45"))
		badge.add_theme_color_override("font_outline_color", Color("#24120b"))
		badge.add_theme_constant_override("outline_size", 4)
		badge.visible = false
		holder.add_child(badge)

		nodes[cfg.id] = holder
		alert_badges[cfg.id] = badge

func _add_ambient_critter(parent: Node2D, art: RefCounted, species: String, tex_key: String, home: Vector2, height: float, mode: String, amp: Vector2, speed: float, tint: Color = Color.WHITE, shadow: bool = false, water_ripple: bool = false) -> void:
	var holder := Node2D.new()
	holder.position = home
	if shadow:
		holder.add_child(art.ground_shadow(height * 0.95, maxf(5.0, height * 0.24)))
	if water_ripple:
		var rip := Polygon2D.new()
		var pts := PackedVector2Array()
		for ri in range(16):
			var ang := float(ri) * TAU / 16.0
			pts.append(Vector2(cos(ang) * height * 0.62, sin(ang) * height * 0.19 - 2.0))
		rip.polygon = pts
		rip.color = Color("#9ed2c8", 0.34)
		rip.z_index = -1
		holder.add_child(rip)
	var spr: Sprite2D = art.sprite(tex_key, height)
	spr.name = "Sprite"
	spr.modulate = tint
	holder.add_child(spr)
	parent.add_child(holder)
	if parent != ambient_layer and parent != water_life_layer:
		_display_critter_nodes.append(holder)
	ambient_fauna.append({
		"species": species,
		"node": holder,
		"sprite": spr,
		"home": home,
		"pos": home,
		"mode": mode,
		"amp": amp,
		"speed": speed,
		"base_tint": tint,
		"zone": _zone_of(home)
	})

func _build_ambient_life(display: Node2D, art: RefCounted) -> void:
	for mote_pos: Vector2 in [
		Vector2(450, 500), Vector2(1280, 820), Vector2(2150, 520),
		Vector2(6980, 740), Vector2(7420, 1080), Vector2(10280, 720)
	]:
		var motes := CPUParticles2D.new()
		motes.texture = art.soft_dot_texture()
		motes.position = mote_pos
		motes.amount = 10
		motes.lifetime = 4.2
		motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		motes.emission_rect_extents = Vector2(260, 160)
		motes.direction = Vector2(0.4, -0.6)
		motes.spread = 45.0
		motes.gravity = Vector2(0, -3)
		motes.initial_velocity_min = 4.0
		motes.initial_velocity_max = 11.0
		motes.scale_amount_min = 1.2
		motes.scale_amount_max = 2.4
		motes.color = Color("#fff3b0", 0.34)
		ambient_layer.add_child(motes)
		ambient_motes.append(motes)

	# 1. Arborícolas (nas copas das grandes árvores)
	_add_ambient_critter(ambient_layer, art, "Macaco-prego", "macaco_prego", Vector2(1020, 310), 32.0, "canopy", Vector2(26, 9), 1.4)
	_add_ambient_critter(ambient_layer, art, "Macaco-aranha", "macaco_aranha", Vector2(1515, 195), 34.0, "canopy", Vector2(32, 12), 1.7)
	_add_ambient_critter(ambient_layer, art, "Bugio", "bugio", Vector2(6310, 410), 34.0, "canopy", Vector2(14, 5), 0.7)
	_add_ambient_critter(ambient_layer, art, "Preguiça", "preguica", Vector2(910, 130), 30.0, "sloth", Vector2(4, 2), 0.22)

	# 2. Aves em voo e copas (recolhem à noite e sob temporal)
	_add_ambient_critter(ambient_layer, art, "Arara", "arara", Vector2(740, 420), 26.0, "fly", Vector2(360, 110), 0.42)
	_add_ambient_critter(ambient_layer, art, "Arara", "arara", Vector2(7050, 470), 26.0, "fly", Vector2(320, 120), 0.38)
	_add_ambient_critter(ambient_layer, art, "Arara", "arara", Vector2(10420, 420), 26.0, "fly", Vector2(280, 100), 0.40)
	_add_ambient_critter(ambient_layer, art, "Tucano", "tucano", Vector2(215, 1620), 22.0, "perch_day", Vector2(10, 4), 1.1)
	_add_ambient_critter(ambient_layer, art, "Papagaio", "papagaio", Vector2(7620, 340), 20.0, "perch_day", Vector2(12, 4), 1.3)
	_add_ambient_critter(ambient_layer, art, "Papagaio", "papagaio", Vector2(10240, 310), 20.0, "perch_day", Vector2(12, 4), 1.2)
	_add_ambient_critter(ambient_layer, art, "Harpia", "harpia", Vector2(1250, 210), 38.0, "fly", Vector2(420, 95), 0.28)

	# 3. Aquáticos (igarapé, várzea e foz)
	_add_ambient_critter(water_life_layer, art, "Boto-cor-de-rosa", "boto_rosa", Vector2(2360, 1265), 62.0, "swim_arc", Vector2(65, 24), 0.65, Color(1.0, 0.94, 0.96, 0.98), false, true)
	_add_ambient_critter(water_life_layer, art, "Boto-cor-de-rosa", "boto_rosa", Vector2(11340, 620), 62.0, "swim_arc", Vector2(55, 26), 0.58, Color(1.0, 0.94, 0.96, 0.98), false, true)
	_add_ambient_critter(water_life_layer, art, "Ariranha", "ariranha", Vector2(2285, 1175), 36.0, "swim_arc", Vector2(26, 14), 0.52, Color(0.94, 0.98, 0.96, 0.96), false, true)
	_add_ambient_critter(water_life_layer, art, "Ariranha", "ariranha", Vector2(8095, 760), 38.0, "swim_arc", Vector2(14, 28), 0.48, Color(0.94, 0.98, 0.96, 0.96), false, true)
	_add_ambient_critter(water_life_layer, art, "Peixe-boi", "peixe_boi", Vector2(11340, 845), 72.0, "swim", Vector2(36, 42), 0.30, Color(0.90, 0.97, 0.96, 0.92), false, true)
	_add_ambient_critter(display, art, "Tracajá", "tracaja", Vector2(2320, 1405), 24.0, "turtle", Vector2(9, 6), 0.28, Color.WHITE, true)
	_add_ambient_critter(display, art, "Tracajá", "tracaja", Vector2(8048, 960), 24.0, "turtle", Vector2(8, 6), 0.26, Color.WHITE, true)

	# 4. Peixes translúcidos nadando sob a água (incluindo Poraquê que dá choque se pisado/nadado)
	for fish_cfg: Array in [
		["Pirarucu", "item_pirarucu", Vector2(2430, 1235), 40.0, Vector2(45, 22), 0.42],
		["Tambaqui", "item_tambaqui", Vector2(2375, 1300), 24.0, Vector2(32, 18), 0.72],
		["Tucunaré", "item_tucunare", Vector2(8115, 620), 22.0, Vector2(14, 42), 0.85],
		["Piranha", "item_piranha", Vector2(2405, 1185), 17.0, Vector2(24, 16), 1.05],
		["Pacu", "item_pacu", Vector2(8110, 1050), 20.0, Vector2(14, 38), 0.76],
		["Jaraqui", "item_jaraqui", Vector2(11310, 745), 19.0, Vector2(28, 24), 0.95],
		["Poraquê", "item_poraque", Vector2(2420, 1420), 28.0, Vector2(24, 20), 0.54],
		["Poraquê", "item_poraque", Vector2(8142, 920), 28.0, Vector2(14, 30), 0.50]
	]:
		_add_ambient_critter(water_life_layer, art, fish_cfg[0], fish_cfg[1], fish_cfg[2], fish_cfg[3], "underwater", fish_cfg[4], fish_cfg[5], Color(0.76, 0.95, 0.92, 0.78))
		if fish_cfg[0] == "Poraquê":
			electric_eels.append(ambient_fauna.back())

	# 5. Anfíbios (Sapos, Rãs, Pererecas — ativos perto de água e barro, mais visíveis à noite/chuva)
	_add_ambient_critter(display, art, "Sapos", "sapo", Vector2(6910, 1445), 11.0, "amphibian", Vector2(12, 6), 1.4, Color.WHITE, true)
	_add_ambient_critter(display, art, "Sapos", "sapo", Vector2(2055, 1410), 11.0, "amphibian", Vector2(10, 6), 1.3, Color.WHITE, true)
	_add_ambient_critter(display, art, "Rãs", "ra", Vector2(7925, 625), 10.0, "amphibian", Vector2(10, 6), 1.8, Color.WHITE, true)
	_add_ambient_critter(display, art, "Rãs", "ra", Vector2(2075, 1345), 10.0, "amphibian", Vector2(10, 6), 1.6, Color.WHITE, true)
	_add_ambient_critter(display, art, "Pererecas", "perereca", Vector2(1890, 1135), 9.5, "amphibian", Vector2(8, 8), 2.1, Color.WHITE, true)
	_add_ambient_critter(display, art, "Pererecas", "perereca", Vector2(7935, 1020), 9.5, "amphibian", Vector2(8, 8), 2.0, Color.WHITE, true)

	# 6. Insetos (Borboletas, Abelhas/Colmeia, Mosquitos, Formigas, Besouros, Cupins/Cupinzeiro)
	_add_ambient_critter(ambient_layer, art, "Borboletas", "borboleta_azul", Vector2(560, 560), 11.5, "butterfly", Vector2(68, 32), 1.4)
	_add_ambient_critter(ambient_layer, art, "Borboletas", "borboleta_azul", Vector2(6850, 640), 11.5, "butterfly", Vector2(72, 36), 1.3, Color("#ffd97d"))
	_add_ambient_critter(ambient_layer, art, "Borboletas", "borboleta_azul", Vector2(10220, 640), 11.5, "butterfly", Vector2(62, 28), 1.5)
	_add_ambient_critter(display, art, "Abelhas", "colmeia", Vector2(310, 1620), 28.0, "static_day_bees", Vector2.ZERO, 1.0, Color.WHITE, false)
	_add_ambient_critter(display, art, "Abelhas", "colmeia", Vector2(6580, 610), 28.0, "static_day_bees", Vector2.ZERO, 1.0, Color.WHITE, false)
	_add_ambient_critter(display, art, "Besouros", "besouro", Vector2(960, 750), 12.0, "crawl", Vector2(22, 8), 0.7, Color.WHITE, true)
	_add_ambient_critter(display, art, "Besouros", "besouro", Vector2(7120, 1435), 12.0, "crawl", Vector2(18, 8), 0.65, Color.WHITE, true)
	_add_ambient_critter(display, art, "Cupins", "cupinzeiro", Vector2(6320, 1430), 34.0, "static", Vector2.ZERO, 0.0, Color.WHITE, true)
	_add_ambient_critter(display, art, "Cupins", "cupinzeiro", Vector2(1380, 1480), 36.0, "static", Vector2.ZERO, 0.0, Color.WHITE, true)

	# Nuvens de mosquitos (áreas alagáveis / barreiro — mais ativas na Cheia e crepúsculo/noite)
	for mpos: Vector2 in [Vector2(6970, 1350), Vector2(7960, 780), Vector2(2280, 1470)]:
		var mcloud := CPUParticles2D.new()
		mcloud.texture = art.soft_dot_texture()
		mcloud.position = mpos
		mcloud.amount = 14
		mcloud.lifetime = 1.6
		mcloud.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		mcloud.emission_sphere_radius = 22.0
		mcloud.direction = Vector2(0.0, -1.0)
		mcloud.spread = 180.0
		mcloud.gravity = Vector2.ZERO
		mcloud.initial_velocity_min = 6.0
		mcloud.initial_velocity_max = 16.0
		mcloud.scale_amount_min = 1.2
		mcloud.scale_amount_max = 2.0
		mcloud.color = Color("#242018", 0.65)
		ambient_layer.add_child(mcloud)
		mosquito_clouds.append({"pos": mpos, "node": mcloud, "zone": _zone_of(mpos)})

	# Formigas cortadeiras carregando folhas no chão da mata
	for apath: Array in [[Vector2(675, 760), Vector2(745, 745)], [Vector2(1425, 815), Vector2(1495, 800)]]:
		var holder := Node2D.new()
		holder.position = apath[0]
		display.add_child(holder)
		_display_critter_nodes.append(holder)
		var dots: Array[Polygon2D] = []
		for ai in range(5):
			var ant := Polygon2D.new()
			ant.polygon = PackedVector2Array([Vector2(-2.2, -1.2), Vector2(2.2, -1.2), Vector2(2.2, 1.2), Vector2(-2.2, 1.2)])
			ant.color = Color("#3a1b10")
			var leaf := Polygon2D.new()
			leaf.polygon = PackedVector2Array([Vector2(-1.5, -4.0), Vector2(2.5, -2.5), Vector2(0.5, -0.5)])
			leaf.color = Color("#5f9c38")
			ant.add_child(leaf)
			holder.add_child(ant)
			dots.append(ant)
		ant_trails.append({"start": apath[0], "end": apath[1], "node": holder, "ants": dots, "zone": _zone_of(apath[0])})

func tick_ambient(_dt: float, now: float, active_zones: Array = []) -> void:
	var night := Weather.is_night(now)
	var rain := Weather.raining(now)
	var cheia := Weather.season_index(now) == 0
	for m: CPUParticles2D in ambient_motes:
		if not is_instance_valid(m): continue
		m.emitting = not rain
		if night:
			m.scale_amount_min = 2.0
			m.scale_amount_max = 2.4
			m.color = Color(0.92, 1.0, 0.44, 0.72)
		else:
			m.scale_amount_min = 1.2
			m.scale_amount_max = 2.4
			m.color = Color("#fff3b0", 0.34)

	for af: Dictionary in ambient_fauna:
		var node: Node2D = af.node
		if not is_instance_valid(node): continue
		if not active_zones.is_empty() and not (int(af.zone) in active_zones):
			if node.visible: node.visible = false
			continue
		var mode: String = af.mode
		var spr: Sprite2D = af.sprite
		var home: Vector2 = af.home
		var amp: Vector2 = af.amp
		var spd: float = af.speed
		var ph := now * spd + float(str(af.species).hash() % 13)
		if mode in ["fly", "perch_day", "butterfly", "static_day_bees"]:
			var show_day := not night and not rain
			node.visible = show_day
			if not show_day: continue
		else:
			node.visible = true

		if mode == "fly":
			var nx := home.x + cos(ph) * amp.x
			var ny := home.y + sin(ph * 1.3) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.05: spr.flip_h = dx < 0.0
			spr.position.y = -48.0 + sin(now * 5.2 + ph) * 3.5
			spr.rotation = clampf(dx * 0.025, -0.14, 0.14)
		elif mode == "butterfly":
			var nx := home.x + sin(ph) * amp.x
			var ny := home.y + cos(ph * 1.7) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.05: spr.flip_h = dx < 0.0
			spr.scale.x = absf(spr.scale.y) * (0.55 + 0.45 * absf(sin(now * 9.0 + ph)))
		elif mode in ["canopy", "sloth", "perch_day"]:
			var nx := home.x + sin(ph) * amp.x
			var ny := home.y + cos(ph * 0.8) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.02 and mode != "sloth": spr.flip_h = dx < 0.0
		elif mode in ["swim", "swim_arc", "underwater"]:
			var nx := home.x + sin(ph) * amp.x
			var ny := home.y + cos(ph * 0.7) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.03: spr.flip_h = dx < 0.0
			spr.skew = sin(now * 3.2 + ph) * 0.045
			if mode == "swim_arc":
				var arc := maxf(0.0, sin(ph * 1.8))
				spr.position.y = -arc * 5.5
				spr.modulate.a = 0.76 + 0.24 * arc
		elif mode == "amphibian":
			# Pausa natural no chão entre saltos curtos (sem quicar sem parar)
			var cycle := fposmod(ph * 0.65, 1.0)
			var hop := sin(clampf(cycle / 0.35, 0.0, 1.0) * PI) if cycle < 0.35 else 0.0
			var nx := home.x + sin(ph * 0.35) * amp.x
			var ny := home.y + cos(ph * 0.35) * amp.y
			node.position = Vector2(nx, ny)
			af.pos = node.position
			spr.position.y = -hop * (5.5 if (night or rain or cheia) else 2.8)
		elif mode == "crawl":
			var nx := home.x + sin(ph) * amp.x
			var ny := home.y + cos(ph * 1.1) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.02: spr.flip_h = dx < 0.0
			spr.skew = sin(now * 6.0 + ph) * 0.03
		elif mode == "turtle":
			var nx := home.x + sin(ph) * amp.x
			var ny := home.y + cos(ph * 0.9) * amp.y
			var dx := nx - node.position.x
			node.position = Vector2(nx, ny)
			af.pos = node.position
			if absf(dx) > 0.02: spr.flip_h = dx < 0.0
			spr.position.y = 0.0

	for mc: Dictionary in mosquito_clouds:
		var mnode: CPUParticles2D = mc.node
		if not is_instance_valid(mnode): continue
		var in_z := active_zones.is_empty() or (int(mc.zone) in active_zones)
		mnode.emitting = in_z and (night or rain or Weather.minute_of_day(now) >= 990)

	for at: Dictionary in ant_trails:
		var anode: Node2D = at.node
		if not is_instance_valid(anode): continue
		var in_z := active_zones.is_empty() or (int(at.zone) in active_zones)
		anode.visible = in_z and not rain
		if not anode.visible: continue
		var delta_v: Vector2 = Vector2(at.end) - Vector2(at.start)
		var ants: Array = at.ants
		for ai in range(ants.size()):
			var u := fposmod(now * 0.22 + float(ai) * 0.2, 1.0)
			(ants[ai] as Polygon2D).position = delta_v * u

func _in_safe_zone(pt: Vector2, survival: RefCounted, anchors: Dictionary) -> bool:
	for sz: Array in SAFE_ZONES:
		if pt.distance_to(sz[0]) < float(sz[1]):
			return true
	if survival.near_any_lit_fire(pt, anchors, 185.0):
		return true
	return false

func tick(dt: float, survival: RefCounted, actors: Dictionary, anchors: Dictionary, indoor_check: Callable) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	var now: float = float(survival.state.time)
	var is_night := Weather.is_night(now)
	var detect_mult := 0.75 if survival.life_stage() == 3 else 1.0
	var active_zones := []
	for pid: int in actors:
		var z := _zone_of(actors[pid].position)
		if not (z in active_zones):
			active_zones.append(z)

	for ent: Dictionary in entities:
		var id_str: String = ent.id
		if float(ent.respawn_at) > now:
			ent.erase("observers")
			ent.alert = false
			continue
		if int(ent.hp_cur) <= 0:
			ent.hp_cur = int(ent.hp)
			ent.pos = ent.home
			ent.vel = Vector2.ZERO
			if ent.anim == "javali":
				ent.route_step = 0
				ent.mud_wait = 3.0
				ent.erase("flee_to")
		ent.cooldown = maxf(0.0, float(ent.cooldown) - dt)
		ent["hit_flash"] = maxf(0.0, float(ent.get("hit_flash", 0.0)) - dt)

		var ez := _zone_of(ent.home)
		if not active_zones.is_empty() and not (ez in active_zones):
			continue

		var pos: Vector2 = ent.pos
		var home: Vector2 = ent.home
		var nearest_peer := -1
		var nearest_dist := 99999.0
		var nearest_pos := Vector2.ZERO
		for pid: int in actors:
			var ppos: Vector2 = actors[pid].position
			if indoor_check.call("home", ppos): continue
			var d := pos.distance_to(ppos)
			if d < nearest_dist:
				nearest_dist = d
				nearest_peer = pid
				nearest_pos = ppos

		var sp_name := str(ent.species)
		if survival.state.book_found and not sp_name in survival.state.book:
			var previous: Dictionary = ent.get("observers", {})
			var watching := {}
			for peer: int in actors:
				var observer = actors[peer]
				var distance: float = pos.distance_to(observer.position)
				if distance <= FLEE_DISTANCE or distance > OBSERVATION_DISTANCE or observer.velocity.length() > 5.0 or observer.sleeping:
					continue
				var duration := float(previous.get(peer, 0.0)) + dt
				if duration >= OBSERVATION_SECONDS:
					survival.discover(sp_name)
					events.append({"kind": "sighting", "peer": peer, "species": sp_name, "pos": pos})
					break
				watching[peer] = duration
			ent.observers = watching
		else:
			ent.erase("observers")

		var target_vel := Vector2.ZERO
		var alert_now := false

		if bool(ent.hostile):
			var season_mult := 1.0
			if sp_name in VENOMOUS_SPECIES:
				season_mult = 1.12 if Weather.season_index(now) == 0 else 0.88
			var base_aggro := 235.0 if sp_name in ["Onça-pintada", "Onça-parda"] else (175.0 if sp_name in PREDATOR_SPECIES else 125.0)
			if sp_name in ["Jaguatirica", "Escorpião"]:
				base_aggro *= (1.28 if is_night else 0.82)
			var aggro_range := base_aggro * (1.22 if is_night else 1.0) * detect_mult * season_mult
			if _in_safe_zone(pos, survival, anchors):
				ent.windup = 0.0
				target_vel = (home - pos).normalized() * float(ent.speed) * 1.25
			elif nearest_peer != -1 and is_night and sp_name in ["Onça-pintada", "Onça-parda", "Jaguatirica"] and str(survival.hands.get(nearest_peer, "")) == "Resina de breu" and nearest_dist < 105.0:
				ent.windup = 0.0
				alert_now = true
				target_vel = (pos - nearest_pos).normalized() * float(ent.speed) * 0.72
			elif nearest_peer != -1 and nearest_dist < aggro_range and not _in_safe_zone(nearest_pos, survival, anchors):
				alert_now = true
				var chase_dir := (nearest_pos - pos).normalized()
				var bite_reach := 40.0 if sp_name in ["Onça-pintada", "Onça-parda"] else 30.0
				if float(ent.get("windup", 0.0)) > 0.0:
					ent.windup = maxf(0.0, float(ent.windup) - dt)
					target_vel = -chase_dir * float(ent.speed) * 0.25
					if float(ent.windup) <= 0.0:
						if nearest_dist <= bite_reach * 1.45:
							ent.cooldown = 3.2
							var msg: String = survival.apply_hazard_hit(nearest_peer, sp_name)
							events.append({"kind": "bite", "peer": nearest_peer, "species": sp_name, "pos": pos, "message": msg})
						else:
							ent.cooldown = 1.2
							events.append({"kind": "dodge", "peer": nearest_peer, "species": sp_name, "pos": pos})
				else:
					if pos.distance_to(home) < float(ent.radius) * 1.65:
						target_vel = chase_dir * float(ent.speed)
					else:
						target_vel = (home - pos).normalized() * float(ent.speed) * 0.8
					if nearest_dist <= bite_reach and float(ent.cooldown) <= 0.0:
						ent.windup = 0.55 if sp_name in ["Onça-pintada", "Onça-parda"] else 0.48
						events.append({"kind": "telegraph", "peer": nearest_peer, "species": sp_name, "pos": pos})
			else:
				ent.windup = 0.0
				var phase := now * 0.65 + float(id_str.hash() % 17)
				var patrol := home + Vector2(cos(phase), sin(phase * 0.8)) * (float(ent.radius) * 0.45)
				if pos.distance_to(patrol) > 8.0:
					target_vel = (patrol - pos).normalized() * float(ent.speed) * 0.42
		elif ent.anim == "javali":
			target_vel = boar_velocity(ent, nearest_pos, nearest_dist, FLEE_DISTANCE * detect_mult, dt)
		else:
			var spook_range := FLEE_DISTANCE * detect_mult
			if nearest_peer != -1 and nearest_dist < spook_range:
				var flee := (pos - nearest_pos).normalized()
				var candidate := pos + flee * float(ent.speed) * dt
				if candidate.distance_to(home) < float(ent.radius) * 1.8:
					target_vel = flee * float(ent.speed)
				else:
					target_vel = (home - pos).normalized() * float(ent.speed) * 0.6
			else:
				var pphase := now * 0.55 + float(id_str.hash() % 13)
				var wander := home + Vector2(sin(pphase), cos(pphase * 0.9)) * (float(ent.radius) * 0.4)
				if pos.distance_to(wander) > 6.0:
					target_vel = (wander - pos).normalized() * float(ent.speed) * 0.35

		if bool(ent.hostile) or ent.anim == "javali":
			ent.vel = target_vel
		else:
			ent.vel = Vector2(ent.vel).move_toward(target_vel, 320.0 * dt)
		var eff_vel: Vector2 = ent.vel
		var next_pos: Vector2 = clamp_to_zone(pos + eff_vel * dt, home)
		if bool(ent.hostile) and nearest_peer != -1 and next_pos.distance_to(nearest_pos) < 26.0:
			var sep_dir := (next_pos - nearest_pos).normalized()
			if sep_dir == Vector2.ZERO: sep_dir = Vector2.RIGHT
			next_pos = clamp_to_zone(nearest_pos + sep_dir * 26.0, home)
		ent.pos = next_pos
		if eff_vel.length() > 5.0:
			ent.anim_phase = float(ent.anim_phase) + eff_vel.length() * dt * (0.115 if ent.anim == "javali" else 0.155)
		if not ent.alert and alert_now:
			events.append({"kind": "alert", "species": sp_name, "pos": ent.pos})
		ent.alert = alert_now

	tick_ambient(dt, now, active_zones)

	# Observação passiva da fauna ambiental pelo Livro + riscos ambientais (Poraquê e Mosquitos)
	for pid: int in actors:
		var observer = actors[pid]
		var ppos: Vector2 = observer.position
		if indoor_check.call("home", ppos): continue
		if survival.state.book_found and observer.velocity.length() <= 5.0 and not observer.sleeping:
			for af: Dictionary in ambient_fauna:
				var asp := str(af.species)
				if asp in survival.state.book or not (int(af.zone) in active_zones):
					continue
				if ppos.distance_to(Vector2(af.pos)) <= 185.0:
					var key := "%d:%s" % [pid, asp]
					var dur := float(_ambient_observers.get(key, 0.0)) + dt
					if dur >= 1.5:
						_ambient_observers.erase(key)
						survival.discover(asp)
						events.append({"kind": "sighting", "peer": pid, "species": asp, "pos": Vector2(af.pos)})
					else:
						_ambient_observers[key] = dur

		# Choque de Poraquê na água rasa
		if observer.get("swimming") == true:
			for eel: Dictionary in electric_eels:
				if ppos.distance_to(Vector2(eel.pos)) <= 26.0 and now >= float(_eel_cooldowns.get(pid, 0.0)):
					_eel_cooldowns[pid] = now + 6.0
					var emsg: String = survival.apply_hazard_hit(pid, "Poraquê")
					events.append({"kind": "bite", "peer": pid, "species": "Poraquê", "pos": ppos, "message": emsg})
					break

		# Mosquitos transmitem Febre da Mata ao entardecer/Cheia longe de fumaça de fogueira
		var near_cloud := false
		for mc: Dictionary in mosquito_clouds:
			var mnode: CPUParticles2D = mc.node
			if is_instance_valid(mnode) and mnode.emitting and ppos.distance_to(Vector2(mc.pos)) <= 48.0:
				near_cloud = true
				break
		if near_cloud and not survival.near_any_lit_fire(ppos, anchors, 185.0):
			var exp_t := float(_mosquito_exposure.get(pid, 0.0)) + dt
			if exp_t >= 2.0:
				_mosquito_exposure[pid] = 0.0
				var mmsg: String = survival.apply_illness(pid, "Mosquitos")
				events.append({"kind": "illness", "peer": pid, "species": "Mosquitos", "pos": ppos, "message": mmsg})
			else:
				_mosquito_exposure[pid] = exp_t
		else:
			_mosquito_exposure[pid] = 0.0

	sync_visuals(now, active_zones)
	return events

func boar_velocity(ent: Dictionary, observer: Vector2, distance: float, spook_range: float, dt: float) -> Vector2:
	var pos: Vector2 = ent.pos
	var home: Vector2 = ent.home
	var velocity: Vector2 = ent.vel
	if distance < spook_range and not ent.has("flee_to"):
		var away := observer.direction_to(pos)
		if away == Vector2.ZERO: away = Vector2.RIGHT
		var escape := pos + away * 116.0
		ent.flee_to = clamp_to_zone(home + (escape - home).limit_length(200.0), home)
		ent.quiet_for = 0.0
	if ent.has("flee_to"):
		ent.quiet_for = float(ent.quiet_for) + dt if distance > spook_range + 25.0 else 0.0
		if float(ent.quiet_for) < BOAR_QUIET_TIME:
			return steer_boar(pos, velocity, ent.flee_to, float(ent.speed), dt)
		ent.erase("flee_to")
		ent.mud_wait = 0.0
	if float(ent.mud_wait) > 0.0:
		ent.mud_wait = maxf(0.0, float(ent.mud_wait) - dt)
		return steer_boar(pos, velocity, home, 34.0, dt)
	var step_idx := int(ent.route_step)
	var waypoint := home + Vector2(BOAR_ROUTE[step_idx])
	if pos.distance_to(waypoint) <= 10.0:
		ent.route_step = (step_idx + 1) % BOAR_ROUTE.size()
		if int(ent.route_step) == 0:
			ent.mud_wait = 2.5 + float(str(ent.id).get_slice("_", 1).to_int()) * 0.6
			return steer_boar(pos, velocity, home, 34.0, dt)
		waypoint = home + Vector2(BOAR_ROUTE[int(ent.route_step)])
	return steer_boar(pos, velocity, waypoint, 37.0, dt)

func steer_boar(pos: Vector2, velocity: Vector2, goal: Vector2, speed: float, dt: float) -> Vector2:
	var distance := pos.distance_to(goal)
	var desired := pos.direction_to(goal) * minf(speed, maxf(0.0, distance - 4.0) * 4.0)
	return velocity.move_toward(desired, 160.0 * dt)

func hunt_target_center(animal: Dictionary) -> Vector2:
	return Vector2(animal.pos) - Vector2(0.0, float(animal.height) * 0.44)

func _arrow_intersection(origin: Vector2, direction: Vector2, animal: Dictionary) -> float:
	var height := float(animal.height)
	var radii := Vector2(0.68, 0.55) * height
	var offset := (origin - hunt_target_center(animal)) / radii
	var ray := direction / radii
	var a := ray.length_squared()
	var b := offset.dot(ray)
	var c := offset.length_squared() - 1.0
	var discriminant := b * b - a * c
	if discriminant < 0.0 or (c > 0.0 and b >= 0.0):
		return INF
	return maxf(0.0, (-b - sqrt(discriminant)) / a)

func shoot_arrow(shooter_id: int, origin: Vector2, aim_dir: Vector2, survival: RefCounted) -> Dictionary:
	if not survival.has_tool(4):
		return {"fired": false, "hit": false, "end": origin, "message": "Construa o arco indígena no tronco de criação."}
	if not aim_dir.is_finite() or not is_finite(aim_dir.length_squared()) or aim_dir.length_squared() <= 0.0025:
		return {"fired": false, "hit": false, "end": origin, "message": "Aponte o arco para disparar."}
	if float(survival.ensure_peer(shooter_id).stamina) < survival.stamina_cost(shooter_id, HUNT_VIGOR):
		return {"fired": false, "hit": false, "end": origin, "message": "Recupere o vigor antes de disparar."}

	var direction := aim_dir.normalized()
	var level: int = survival.hunt_level()
	var max_range := 230.0 + float(level - 1) * 45.0
	var nearest_distance := max_range
	var struck := {}
	var now: float = survival.state.time
	for animal: Dictionary in entities:
		if int(animal.hp_cur) <= 0 or float(animal.respawn_at) > now:
			continue
		var distance := _arrow_intersection(origin, direction, animal)
		if distance < nearest_distance:
			nearest_distance = distance
			struck = animal

	survival.spend_stamina(shooter_id, HUNT_VIGOR)
	var impact := origin + direction * nearest_distance
	if struck.is_empty():
		return {"fired": true, "hit": false, "end": impact, "message": "A flecha não atingiu um animal."}

	struck.hit_flash = 0.18
	var life_stage: int = survival.life_stage()
	if struck.species == "Onça-pintada" and life_stage == 0:
		struck.pos = clamp_to_zone(Vector2(struck.pos) + direction * 48.0, struck.home)
		struck.cooldown = 2.0
		struck.windup = 0.0
		survival.discover("Onça-pintada")
		return {"fired": true, "hit": true, "end": impact, "message": "A onça é forte demais para uma criança! Ela recuou. Corra para a fogueira."}

	var power := 1 + int(life_stage >= 1) + int(level >= 3)
	struck.hp_cur = int(struck.hp_cur) - power
	if int(struck.hp_cur) > 0:
		struck.pos = clamp_to_zone(Vector2(struck.pos) + direction * 22.0, struck.home)
		var sp_l := str(struck.species).to_lower()
		var art_w := "a " if (sp_l.ends_with("a") or sp_l.begins_with("onça") or sp_l == "sucuri" or sp_l == "harpia" or sp_l == "jararaca" or sp_l == "surucucu" or sp_l == "lacraia" or sp_l == "aranha-armadeira") else "o "
		return {"fired": true, "hit": true, "end": impact, "message": "Você atingiu %s%s. O animal ainda está de pé." % [art_w, sp_l]}

	struck.respawn_at = now + RESPAWN_TIME
	struck.alert = false
	struck.windup = 0.0
	var rested_bonus := 1 if survival.is_rested() else 0
	survival.state.hunt_xp = int(survival.state.get("hunt_xp", 0)) + (3 if bool(struck.hostile) else 2) + rested_bonus
	survival.discover(str(struck.species))
	survival.evaluate_progression(shooter_id)
	sync_visuals(now)
	if bool(struck.hostile):
		return {"fired": true, "hit": true, "end": impact, "killed": true, "message": "Perigo afastado: %s." % struck.species}
	var drop_key := _leave_meat(survival, struck, survival.hunt_level() >= 2)
	return {"fired": true, "hit": true, "end": impact, "killed": true, "drop_id": drop_key, "message": "Caça bem-sucedida (%s). Aproxime-se para recolher a carne." % struck.species}

func _leave_meat(survival: RefCounted, animal: Dictionary, special: bool) -> String:
	var drops: Dictionary = survival.state.get("hunting_drops", {})
	var next_id := int(survival.state.get("next_hunting_drop", 1))
	var key := "hunt_%d" % next_id
	while drops.has(key):
		next_id += 1
		key = "hunt_%d" % next_id
	drops[key] = {
		"pos": animal.pos,
		"item": str(animal.get("meat", "Carne de caça")),
		"qty": 2 if animal.species == "Javali" else 1,
		"special": special,
		"species": str(animal.species)
	}
	survival.state.hunting_drops = drops
	survival.state.next_hunting_drop = next_id + 1
	return key

func nearest_drop(survival: RefCounted, point: Vector2, reach: float = DROP_REACH) -> String:
	var drops: Dictionary = survival.state.get("hunting_drops", {})
	var best := reach
	var closest := ""
	for key: String in drops:
		var position: Vector2 = drops[key].pos
		var distance := point.distance_to(position)
		if distance < best:
			best = distance
			closest = key
	return closest

func drop_prompt(survival: RefCounted, key: String) -> String:
	var drop: Dictionary = survival.state.get("hunting_drops", {}).get(key, {})
	if drop.is_empty():
		return ""
	return "Recolher %d× %s%s" % [int(drop.qty), str(drop.item), " ★" if bool(drop.special) else ""]

func collect_drop(survival: RefCounted, id: int, key: String, position: Vector2) -> String:
	var drops: Dictionary = survival.state.get("hunting_drops", {})
	var drop: Dictionary = drops.get(key, {})
	if drop.is_empty() or not position.is_finite() or position.distance_to(drop.pos) > DROP_REACH:
		return ""
	if not survival.add_item(id, str(drop.item), bool(drop.special), false, int(drop.qty)):
		return ""
	drops.erase(key)
	return "Você recolheu %d× %s%s." % [int(drop.qty), str(drop.item), " ★" if bool(drop.special) else ""]

func sync_drops(survival: RefCounted, display: Node2D) -> void:
	var drops: Dictionary = survival.state.get("hunting_drops", {})
	for key: String in drop_nodes.keys():
		if not drops.has(key) or not is_instance_valid(drop_nodes[key]):
			if is_instance_valid(drop_nodes[key]):
				drop_nodes[key].queue_free()
			drop_nodes.erase(key)
	for key: String in drops:
		var drop: Dictionary = drops[key]
		var holder: Node2D = drop_nodes.get(key)
		if holder == null:
			holder = Node2D.new()
			holder.add_child(art_ref.ground_shadow(30.0, 12.0))
			var sprite: Sprite2D = art_ref.sprite(Survival.item_icon(str(drop.item)), 18.0)
			sprite.name = "Meat"
			holder.add_child(sprite)
			display.add_child(holder)
			drop_nodes[key] = holder
		elif holder.get_meta("item", "") != drop.item:
			art_ref.paint(holder.get_node("Meat"), Survival.item_icon(str(drop.item)), 18.0)
		holder.set_meta("item", drop.item)
		holder.position = drop.pos

func serialize_net(active_zones: Array = []) -> Array:
	var out := []
	for i in range(entities.size()):
		var ent: Dictionary = entities[i]
		if not active_zones.is_empty() and not (_zone_of(ent.home) in active_zones):
			continue
		out.append([i, Vector2(roundi(ent.pos.x), roundi(ent.pos.y)), Vector2(roundi(ent.vel.x), roundi(ent.vel.y)), float(ent.respawn_at), bool(ent.alert), float(ent.anim_phase)])
	return out

func apply_net(snapshot: Array, now: float) -> void:
	for i in range(snapshot.size()):
		var row: Array = snapshot[i]
		var idx := int(row[0]) if row.size() >= 6 else i
		if idx < 0 or idx >= entities.size():
			continue
		var r_off := 1 if row.size() >= 6 else 0
		var ent := entities[idx]
		var position: Vector2 = row[r_off]
		var vel_v: Vector2 = row[r_off + 1]
		var resp_v: float = float(row[r_off + 2])
		var alert_v: bool = bool(row[r_off + 3])
		var respawned := float(ent.respawn_at) > 0.0 and resp_v <= now and float(ent.respawn_at) != resp_v
		if ent.anim == "javali":
			if not ent.has("net_pos") or Vector2(ent.pos).distance_to(position) > 150.0 or respawned:
				ent.pos = position
				ent.vel = vel_v
				if row.size() > r_off + 4: ent.anim_phase = row[r_off + 4]
			ent.net_pos = position
			ent.net_vel = vel_v
			ent.net_prediction = 0.0
		else:
			ent.pos = position
			ent.vel = vel_v
			if row.size() > r_off + 4: ent.anim_phase = row[r_off + 4]
		ent.respawn_at = resp_v
		ent.alert = alert_v

func serialize_net_packed(active_zones: Array = []) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in range(entities.size()):
		var ent: Dictionary = entities[i]
		if not active_zones.is_empty() and not (_zone_of(ent.home) in active_zones):
			continue
		var phase_bits := roundi(fposmod(float(ent.anim_phase), 1000.0) * 100.0) << 1
		var flags := (1 if bool(ent.alert) else 0) | phase_bits
		out.append(i)
		out.append(roundi(ent.pos.x))
		out.append(roundi(ent.pos.y))
		out.append(roundi(ent.vel.x))
		out.append(roundi(ent.vel.y))
		out.append(roundi(float(ent.respawn_at) * 10.0))
		out.append(flags)
	return out

func apply_net_packed(packed: PackedInt32Array, now: float) -> void:
	var count := packed.size() - 6
	var k := 0
	while k < count:
		var idx := int(packed[k])
		if idx >= 0 and idx < entities.size():
			var ent: Dictionary = entities[idx]
			var position := Vector2(float(packed[k + 1]), float(packed[k + 2]))
			var vel_v := Vector2(float(packed[k + 3]), float(packed[k + 4]))
			var resp_v := float(packed[k + 5]) * 0.1
			var flags := int(packed[k + 6])
			var alert_v := (flags & 1) != 0
			var phase_v := float(flags >> 1) * 0.01
			var respawned := float(ent.respawn_at) > 0.0 and resp_v <= now and float(ent.respawn_at) != resp_v
			if ent.anim == "javali":
				if not ent.has("net_pos") or Vector2(ent.pos).distance_to(position) > 150.0 or respawned:
					ent.pos = position
					ent.vel = vel_v
					ent.anim_phase = phase_v
				ent.net_pos = position
				ent.net_vel = vel_v
				ent.net_prediction = 0.0
			else:
				ent.pos = position
				ent.vel = vel_v
				ent.anim_phase = phase_v
			ent.respawn_at = resp_v
			ent.alert = alert_v
		k += 7

func advance_remote(dt: float) -> void:
	for ent: Dictionary in entities:
		var vel: Vector2 = ent.vel
		if ent.anim == "javali" and ent.has("net_pos"):
			ent.net_prediction = minf(float(ent.net_prediction) + dt, 0.12)
			var target: Vector2 = ent.net_pos + Vector2(ent.net_vel) * float(ent.net_prediction)
			ent.pos = Vector2(ent.pos).lerp(target, 1.0 - exp(-16.0 * dt))
			vel = vel.lerp(ent.net_vel, 1.0 - exp(-14.0 * dt))
			ent.vel = vel
		else:
			ent.pos = clamp_to_zone(Vector2(ent.pos) + vel * dt, ent.home)
		if vel.length() > 5.0:
			ent.anim_phase = float(ent.anim_phase) + vel.length() * dt * 0.115

func sync_visuals(now: float, active_zones: Array = []) -> void:
	for ent: Dictionary in entities:
		var holder: Node2D = nodes.get(ent.id)
		if not holder: continue
		if not active_zones.is_empty() and not (_zone_of(ent.home) in active_zones):
			if holder.visible: holder.visible = false
			continue
		var alive := float(ent.respawn_at) <= now
		holder.visible = alive
		if not alive: continue
		holder.position = ent.pos
		var spr := holder.get_node("Sprite") as Sprite2D
		var cast_sh := holder.get_node_or_null("CastShadow") as Sprite2D
		var vel: Vector2 = ent.vel
		var boar: bool = ent.anim == "javali"
		if absf(vel.x) > (9.0 if boar else 8.0):
			spr.flip_h = vel.x < 0.0
			if cast_sh: cast_sh.flip_h = spr.flip_h
		var moving := vel.length() > 5.0
		if boar:
			moving = vel.length() > (6.0 if ent.get("walking", false) else 13.0)
			ent.walking = moving
		var anim_k: String = str(ent.anim)
		if ANIM_FRAMES.has(anim_k):
			var seq: Array = ANIM_FRAMES[anim_k]
			var frame_idx := int(ent.anim_phase) % seq.size() if moving else 0
			var desired_key: String = "javali_3" if boar and not moving else seq[frame_idx]
			if ent.get("frame_key", "") != desired_key and art_ref != null:
				var height := float(ent.height)
				if boar:
					var reference: Texture2D = art_ref.textures["javali_0"]
					var frame: Texture2D = art_ref.textures[desired_key]
					height *= float(frame.get_height()) / float(reference.get_height())
				art_ref.paint(spr, desired_key, height)
				if cast_sh:
					art_ref.paint(cast_sh, desired_key, height)
				ent["frame_key"] = desired_key
				ent["base_scale"] = spr.scale
			var is_crawler := anim_k in ["jararaca", "lacraia"]
			spr.position.y = -absf(sin(float(ent.anim_phase) * PI * 0.5)) * 0.9 if (moving and not boar and not is_crawler) else 0.0
			spr.skew = (sin(float(ent.anim_phase) * PI * 0.65) * 0.05) if (moving and is_crawler) else 0.0
		else:
			var base_sc: Vector2 = ent.get("base_scale", spr.scale)
			var ph_a := float(ent.anim_phase) * PI * 0.55
			if anim_k in ["sucuri", "surucucu", "cobra_coral"]:
				# Serpentes deslizam rente ao chão com ondulação lateral (sem quicar!)
				var wave := sin(ph_a) if moving else sin(now * 1.4 + float(str(ent.id).hash() % 7)) * 0.25
				spr.position.y = 0.0
				spr.rotation = 0.0
				spr.skew = wave * 0.075
				spr.scale = Vector2(base_sc.x * (1.0 + wave * 0.035), base_sc.y * (1.0 - wave * 0.025))
			elif anim_k == "jacare_acu":
				# Jacaré arrasta-se baixo e pesado (sem pulos nem balanço de pêndulo)
				var sway := sin(ph_a * 0.8) if moving else 0.0
				spr.position.y = 0.0
				spr.rotation = 0.0
				spr.skew = sway * 0.045
				spr.scale = base_sc
			elif anim_k in ["aranha_armadeira", "escorpiao"]:
				# Aracnídeos correm rente ao solo com micro-vibração lateral rápida
				var scurry := sin(ph_a * 1.9) if moving else 0.0
				spr.position.y = 0.0
				spr.rotation = 0.0
				spr.skew = scurry * 0.055
				spr.scale = base_sc
			else:
				# Quadrúpedes e aves terrestres: passada orgânica com leve compressão e respiração parada
				var stride := sin(ph_a)
				var breathe := sin(now * 2.1 + float(str(ent.id).hash() % 11)) * 0.014
				spr.position.y = -absf(stride) * 1.1 if moving else 0.0
				spr.rotation = 0.0
				spr.skew = (stride * 0.032) if moving else 0.0
				spr.scale = Vector2(base_sc.x * (1.0 - breathe), base_sc.y * (1.0 + breathe))
		if float(ent.get("hit_flash", 0.0)) > 0.0:
			spr.modulate = Color(1.5, 1.4, 1.15)
		elif float(ent.get("windup", 0.0)) > 0.0:
			spr.modulate = Color(1.22, 1.08, 0.88)
		else:
			spr.modulate = Color.WHITE
		var badge: Label = alert_badges.get(ent.id)
		if badge:
			badge.visible = bool(ent.alert)
			badge.text = "!!" if float(ent.get("windup", 0.0)) > 0.0 else "!"
