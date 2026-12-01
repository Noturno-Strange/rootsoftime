extends RefCounted

const Survival = preload("res://systems/survival.gd")
const HOME_INDOOR := ["stove", "table", "pan", "mix", "bed", "forest_book"]
const HOME_ROOM_ORIGIN := Vector2(4600, 820)
const HOME_ENTRY := Vector2(4600, 768)
const HOME_PORCH := Vector2(302, 404)
const HOME_FLOOR_RECT := Rect2(4195, 612, 810, 188)
const PLOT_STEP := Vector2(92.0, 84.0)
const SPAWN := Vector2(610, 680)
const WORLD_SIZE := Vector2(2880, 2200)
const BOUNDS := Rect2(90, 175, 2700, 1950)

const TRAIL_POLYLINES := [
	[Vector2(305, 412), Vector2(485, 515), Vector2(780, 535), Vector2(1120, 512), Vector2(1440, 514), Vector2(1745, 542), Vector2(2060, 540)],
	[Vector2(790, 535), Vector2(1045, 680), Vector2(1325, 865), Vector2(1655, 1085), Vector2(1960, 1265), Vector2(2095, 1275)],
	[Vector2(525, 538), Vector2(470, 745), Vector2(390, 965), Vector2(610, 1190), Vector2(880, 1345), Vector2(1190, 1460), Vector2(1490, 1505), Vector2(1830, 1410), Vector2(2035, 1335)],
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

const SITES := {
	"home": [Vector2(365, 375), "cabin_ruin", 275, 152],
	"craft_bench": [Vector2(404, 488), "craft_stump", 44, 18],
	"campfire": [Vector2(506, 522), "campfire_unlit", 48, 20],
	"camp_east": [Vector2(1745, 540), "campfire_unlit", 44, 18],
	"camp_south": [Vector2(1190, 1460), "campfire_unlit", 44, 18],
	"shelter_work": [Vector2(272, 416), "shelter_bundle", 42, 18],
	"oven": [Vector2(204, 492), "clay_oven", 98, 42],
	"stove": [Vector2(4380, 658), "home_stove", 96, 44],
	"pan": [Vector2(4295, 742), "home_pan", 68, 34],
	"mix": [Vector2(4445, 742), "home_mix", 68, 30],
	"table": [Vector2(4600, 712), "home_table", 80, 44],
	"bed": [Vector2(4864, 634), "home_bed", 68, 38],
	"forest_book": [Vector2(4726, 654), "home_diary", 54, 20]
}

var herbs_visuals: Dictionary = {}
var herb_shadows: Dictionary = {}
var wood_visuals: Dictionary = {}
var wood_shadows: Dictionary = {}
var campfire_glows: Dictionary = {}
var campfire_flames: Dictionary = {}
var campfire_markers: Dictionary = {}
var campfire_sticks: Dictionary = {}
var campfire_live_flames: Dictionary = {}
var site_obstacles: Dictionary = {}
var residents: Dictionary = {}
var hut_exteriors: Array[Sprite2D] = []
var roofs: Dictionary = {}
var scenery_reservations: Array[Rect2] = []
var road_corridors: Array[Rect2] = []
var doorways: Dictionary = {}
var interiors: Dictionary = {}
var anchors: Dictionary = {}
var visuals: Dictionary = {}
var seed_groups: Array[Node2D] = []
var plants: Array[Sprite2D] = []
var beds: Array[Sprite2D] = []
var plot_bases: Array[Node2D] = []
var plot_obstacles: Array[CollisionShape2D] = []
var worked_ground: Sprite2D
var pier_line: Line2D
var pier_bobber: Polygon2D
var pier_ripple: Line2D
var book_glint: Polygon2D
var soil_layer := Node2D.new()
var display: Node2D
var art: RefCounted

func _make_glow_texture() -> ImageTexture:
	var sz := 96
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var c := Vector2(sz * 0.5, sz * 0.5)
	for y in range(sz):
		for x in range(sz):
			var d := Vector2(x, y).distance_to(c) / (sz * 0.5)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.4)
			img.set_pixel(x, y, Color(1.0, 0.68, 0.24, a * 0.28))
	return ImageTexture.create_from_image(img)

var moss_tex: ImageTexture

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
	var is_tree := key in ["acai_tree", "castanha_tree", "pequi_tree", "banana", "mango", "acerola_tree"]
	var is_bush := key in ["tropical_bush_1", "tropical_bush_2", "heliconia_clump", "fallen_mossy_log", "mossy_boulder_1", "mossy_boulder_2"]
	var is_fire := key in ["campfire_lit", "campfire_unlit"]
	if is_tree:
		var moss := Sprite2D.new()
		moss.texture = _make_moss_texture()
		moss.position = pos + Vector2(0, 4)
		moss.scale = Vector2(sprite_width / 72.0, maxf(0.55, height / 210.0))
		soil_layer.add_child(moss)
	if key not in ["fishing_rod", "hunting_bow", "home_bed", "pier_deck", "lily_pad_cluster_1", "lily_pad_cluster_2", "wooden_canoe", "grass_tuft"] and not is_fire:
		var sh: Sprite2D = art.ground_shadow(sprite_width * (0.78 if is_tree else (0.86 if is_bush else 0.92)), maxf(7.0, height * (0.17 if (is_tree or is_bush) else 0.22)))
		sh.name = "Shadow"
		if is_tree or is_bush:
			sh.modulate = Color(0.22, 0.26, 0.14, 0.58)
		node.add_child(sh)
	var illustration: Sprite2D = art.sprite(key, height)
	illustration.name = "Illustration"
	if is_tree or is_bush:
		illustration.modulate = Color(0.95, 0.98, 0.93)
	node.add_child(illustration)
	if is_tree and art.textures.has("grass_tuft"):
		var tuft: Sprite2D = art.sprite("grass_tuft", maxf(18.0, height * 0.12))
		tuft.position = Vector2(0, 5)
		tuft.modulate = Color(0.92, 0.96, 0.86, 0.94)
		node.add_child(tuft)
	if key == "village_hut":
		hut_exteriors.append(illustration)
	if solid > 0:
		var depth := minf(62.0, height * 0.24)
		var col := obstacle(node, solid, depth)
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
	mat_outer.color = Color("#543a22", 0.92)
	mat_outer.polygon = PackedVector2Array([Vector2(-38, -28), Vector2(38, -28), Vector2(44, -8), Vector2(-44, -8)])
	inside.add_child(mat_outer)
	var mat_inner := Polygon2D.new()
	mat_inner.color = Color("#8f6c40", 0.92)
	mat_inner.polygon = PackedVector2Array([Vector2(-30, -25), Vector2(30, -25), Vector2(35, -11), Vector2(-35, -11)])
	inside.add_child(mat_inner)
	var mat_chev := Line2D.new()
	mat_chev.width = 2.0
	mat_chev.default_color = Color("#efe0c4", 0.85)
	mat_chev.points = PackedVector2Array([Vector2(-8, -21), Vector2(0, -14), Vector2(8, -21)])
	inside.add_child(mat_chev)
	inside.visible = true

	var extent := width / 2.0 - 14.0
	var door := -63.0
	doorways["home"] = door
	var opening := 34.0
	var left := door - opening + extent
	var right := extent - door - opening
	var walls := [
		[Vector2(0, -65), extent, 64.0],
		[Vector2(-extent + 5, 0), 5.0, 64.0],
		[Vector2(extent - 5, 0), 5.0, 64.0],
		[Vector2(-extent + left / 2.0, 0), left / 2.0, 12.0],
		[Vector2(extent - right / 2.0, 0), right / 2.0, 12.0]
	]
	for piece: Array in walls:
		var wall := Node2D.new()
		wall.position = center + piece[0]
		display.add_child(wall)
		obstacle(wall, piece[1], piece[2])
	var front := place(d[1], center, d[2])
	roofs["home"] = front
	interiors["home"] = inside
	return front

func inside_building(key: String, viewer: Vector2) -> bool:
	if key == "home":
		return HOME_FLOOR_RECT.has_point(viewer)
	return false

func reveal_rooms(viewer: Vector2, delta: float) -> void:
	for hut in hut_exteriors:
		var local_feet := viewer - hut.global_position
		var size := hut.texture.get_size() * hut.scale
		var covered := local_feet.y <= 0 and local_feet.y >= -size.y and absf(local_feet.x) < size.x * 0.47
		hut.self_modulate.a = move_toward(hut.self_modulate.a, 0.32 if covered else 1.0, delta * 5.0)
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

func build(root: Node2D, atlas: RefCounted) -> void:
	art = atlas
	var ground := Sprite2D.new()
	ground.texture = preload("res://assets/ground.webp")
	ground.centered = false
	ground.scale = Vector2(1536, 1024) / ground.texture.get_size()
	root.add_child(ground)

	var clearing := Sprite2D.new()
	clearing.texture = preload("res://assets/clearing.webp")
	clearing.centered = false
	clearing.position.x = 1280
	clearing.scale = Vector2(WORLD_SIZE.x - 1280.0, 1024.0) / clearing.texture.get_size()
	var clear_mat := ShaderMaterial.new()
	clear_mat.shader = preload("res://systems/terrain_blend.gdshader")
	clear_mat.set_shader_parameter("fade_left", 0.055)
	clearing.material = clear_mat
	root.add_child(clearing)

	var south := Sprite2D.new()
	south.texture = preload("res://assets/baixada.webp")
	south.centered = false
	south.position.y = 850
	south.scale = Vector2(WORLD_SIZE.x, WORLD_SIZE.y - 850.0) / south.texture.get_size()
	var south_mat := ShaderMaterial.new()
	south_mat.shader = preload("res://systems/terrain_blend.gdshader")
	south_mat.set_shader_parameter("fade_top", 0.045)
	south_mat.set_shader_parameter("force_opaque_after_top", 0.06)
	south.material = south_mat
	root.add_child(south)

	root.add_child(soil_layer)
	worked_ground = Sprite2D.new()
	worked_ground.texture = preload("res://assets/garden_ground.webp")
	worked_ground.centered = false
	worked_ground.position = Vector2(390, 598)
	worked_ground.scale = Vector2.ONE * 0.5
	worked_ground.visible = false
	soil_layer.add_child(worked_ground)

	display = Node2D.new()
	display.y_sort_enabled = true
	root.add_child(display)

	road_corridors = []

	var glow_tex := _make_glow_texture()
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

		if key in ["campfire", "camp_east", "camp_south"]:
			_build_simple_campfire(key, d[0])
			var glow := Sprite2D.new()
			glow.texture = glow_tex
			var add_mat := CanvasItemMaterial.new()
			add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			glow.material = add_mat
			glow.scale = Vector2(3.4, 2.2)
			glow.position = d[0] - Vector2(0, 14)
			glow.visible = false
			soil_layer.add_child(glow)
			campfire_glows[key] = glow

			var sparks := CPUParticles2D.new()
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
			sparks.emitting = false
			visuals[key].add_child(sparks)
			campfire_flames[key] = sparks

	book_glint = Polygon2D.new()
	book_glint.color = Color("#ffe885", 0.85)
	book_glint.polygon = PackedVector2Array([Vector2(0, -10), Vector2(4, -3), Vector2(10, 0), Vector2(4, 3), Vector2(0, 10), Vector2(-4, 3), Vector2(-10, 0), Vector2(-4, -3)])
	book_glint.position = Vector2(0, -44)
	visuals["forest_book"].add_child(book_glint)

	for i in range(Survival.PLOTS_TOTAL):
		var pos := compute_plot_position(i)
		anchors["plot%d" % i] = pos
		var base := Node2D.new()
		base.position = pos
		base.visible = false
		display.add_child(base)
		plot_bases.append(base)
		var bed: Sprite2D = art.sprite("dry_bed", 36)
		bed.position = pos + Vector2(0, 5)
		bed.visible = false
		soil_layer.add_child(bed)
		var col_shape := obstacle(base, 32, 24)
		col_shape.disabled = true
		plot_obstacles.append(col_shape)
		var seeds := Node2D.new()
		base.add_child(seeds)
		seed_groups.append(seeds)
		for j in range(6):
			var grain := Polygon2D.new()
			grain.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(0, -1.5), Vector2(2, 0), Vector2(0, 1)])
			grain.color = Color("#edc378")
			grain.position = Vector2(-20 + (j % 3) * 18, -9 - (j / 3) * 9)
			seeds.add_child(grain)
		beds.append(bed)
		var plant: Sprite2D = art.sprite("seedling", 16)
		plant.position.y = -9
		base.add_child(plant)
		plants.append(plant)

	_build_indigenous_village()
	_build_igarape()
	_build_biodiversity()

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

func _dist_to_poly(pos: Vector2, pts: Array) -> float:
	var best := 1e9
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var closest := Geometry2D.get_closest_point_to_segment(pos, a, b)
		best = minf(best, pos.distance_to(closest))
	return best

func _in_river(pos: Vector2, margin: float = 18.0) -> bool:
	var d_spine := _dist_to_poly(pos, RIVER_SPINE)
	var cove_dist := Vector2((pos.x - 2375.0) * 0.92, (pos.y - 1265.0) * 1.15).length() - 62.0
	return minf(d_spine, cove_dist) < (210.0 + margin)

func _is_clear_for_scenery(pos: Vector2, min_anchor_dist: float = 68.0, min_trail_dist: float = 54.0, allow_river_bank: bool = false) -> bool:
	if not BOUNDS.grow(-18.0).has_point(pos): return false
	if not allow_river_bank and _in_river(pos, 18.0): return false
	if pos.distance_to(SPAWN) < min_anchor_dist: return false
	if pos.distance_to(HOME_PORCH) < min_anchor_dist: return false
	if Rect2(370, 580, 465, 215).has_point(pos): return false
	if Rect2(215, 250, 350, 295).has_point(pos): return false
	if Rect2(1960, 340, 510, 395).has_point(pos): return false
	if Rect2(1240, 1475, 290, 90).has_point(pos): return false
	for k: String in anchors:
		if k in HOME_INDOOR or k.begins_with("plot"): continue
		if pos.distance_to(anchors[k]) < min_anchor_dist: return false
	for poly: Array in TRAIL_POLYLINES:
		if _dist_to_poly(pos, poly) < min_trail_dist: return false
	return true

func _build_indigenous_village() -> void:
	for hut_cfg: Array in [
		["village_hut", Vector2(2105, 360), 178, 78],
		["village_hut", Vector2(2385, 425), 190, 86],
		["village_hut", Vector2(2265, 725), 162, 70]
	]:
		place(hut_cfg[0], hut_cfg[1], hut_cfg[2], hut_cfg[3])

	var village_fire := place("campfire_lit", Vector2(2195, 545), 54, 16)
	var vglow := Sprite2D.new()
	vglow.texture = _make_glow_texture()
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	vglow.material = add_mat
	vglow.scale = Vector2(3.2, 2.1)
	vglow.position = village_fire.position - Vector2(0, 14)
	soil_layer.add_child(vglow)
	var vsparks := CPUParticles2D.new()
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

	# Bancos de tronco ao redor da fogueira, totem cerimonial, cerâmicas e rancho da aldeia
	place("village_log_bench_ew", Vector2(2195, 496), 34, 0)
	place("village_log_bench_ew", Vector2(2195, 594), 34, 0)
	place("village_log_bench_ns", Vector2(2126, 544), 38, 0)
	place("village_log_bench_ns", Vector2(2262, 546), 38, 0)
	place("indigenous_totem", Vector2(2278, 462), 112, 14)
	place("indigenous_pots", Vector2(2182, 372), 44, 10)
	place("indigenous_pots", Vector2(2462, 435), 46, 10)
	place("thatched_shed", Vector2(2545, 575), 168, 44)
	place("fish_drying_rack", Vector2(2495, 675), 104, 18)

	# Roçado indígena comunitário decorativo na borda sudoeste da praça
	var v_bed: Sprite2D = art.sprite("tilled_bed", 44)
	v_bed.position = Vector2(1915, 668)
	soil_layer.add_child(v_bed)
	for cx_off: float in [-28.0, 0.0, 28.0]:
		place("cassava", Vector2(1915 + cx_off, 662), 40, 0)

	for npc_cfg: Array in [
		["healer", "healer", Vector2(2335, 492)],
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
	# Trapiche assentado em soil_layer sobre a margem oeste da enseada do igarapé
	var pier_spr: Sprite2D = art.sprite("pier_deck", 150)
	pier_spr.position = Vector2(2168, 1308)
	soil_layer.add_child(pier_spr)

	# Vitórias-régias flutuando ao longo do leito do rio igarapé
	for lily_cfg: Array in [
		["lily_pad_cluster_1", Vector2(2285, 1205), 58],
		["lily_pad_cluster_2", Vector2(2390, 1322), 62],
		["lily_pad_cluster_1", Vector2(2468, 1182), 54],
		["lily_pad_cluster_2", Vector2(2575, 1085), 60],
		["lily_pad_cluster_1", Vector2(2585, 1485), 64],
		["lily_pad_cluster_2", Vector2(2720, 1690), 58]
	]:
		var lspr: Sprite2D = art.sprite(lily_cfg[0], lily_cfg[2])
		lspr.position = lily_cfg[1]
		soil_layer.add_child(lspr)

	# Colisores invisíveis sobre o canal fundo do rio (mantendo trapiche, margem e pontos de argila livres)
	for water_col: Array in [
		[Vector2(2305, 1255), 76.0, 82.0],
		[Vector2(2460, 1190), 112.0, 110.0],
		[Vector2(2640, 1020), 135.0, 135.0],
		[Vector2(2825, 860), 125.0, 115.0],
		[Vector2(2485, 1425), 118.0, 115.0],
		[Vector2(2660, 1630), 135.0, 135.0],
		[Vector2(2840, 1850), 125.0, 125.0]
	]:
		var pond_water := Node2D.new()
		pond_water.position = water_col[0]
		display.add_child(pond_water)
		obstacle(pond_water, water_col[1], water_col[2])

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

	# Acampamento ribeirinho: canoa atracada, rancho coberto, varal de peixes, pedras e helicônias na margem
	place("wooden_canoe", Vector2(2170, 1328), 76, 0)
	place("thatched_shed", Vector2(1955, 1140), 168, 44)
	place("fish_drying_rack", Vector2(2138, 1158), 108, 18)
	place("mossy_boulder_2", Vector2(2195, 1055), 54, 18)
	place("mossy_boulder_2", Vector2(2028, 1396), 44, 14)
	place("mossy_boulder_2", Vector2(2285, 1575), 58, 20)
	place("heliconia_clump", Vector2(1998, 1212), 88, 0)
	place("heliconia_clump", Vector2(2268, 1015), 96, 0)
	place("tropical_bush_1", Vector2(2375, 1685), 104, 0)
	place("tropical_bush_2", Vector2(2550, 1895), 112, 0)

	pier_line = Line2D.new()
	pier_line.width = 1.6
	pier_line.default_color = Color("#f2ede0", 0.90)
	pier_line.visible = false
	pier_node.add_child(pier_line)
	pier_ripple = Line2D.new()
	pier_ripple.width = 1.8
	pier_ripple.default_color = Color("#e8f8ff", 0.75)
	pier_ripple.visible = false
	for r_i in range(25):
		var a := TAU * r_i / 24.0
		pier_ripple.add_point(Vector2(cos(a) * 14.0, sin(a) * 5.5))
	pier_node.add_child(pier_ripple)
	pier_bobber = Polygon2D.new()
	pier_bobber.polygon = PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)])
	pier_bobber.color = Color("#d8432e")
	pier_bobber.visible = false
	pier_node.add_child(pier_bobber)

func _build_biodiversity() -> void:
	for grove_cfg: Array in [
		["acaizal", "acai_tree", Vector2(280, 1760), 188, 18],
		["castanhal", "castanha_tree", Vector2(760, 1860), 220, 24],
		["cupuacuzal", "pequi_tree", Vector2(2260, 1860), 178, 20],
		["guaranazal", "coffee_bush", Vector2(1820, 1980), 92, 16],
		["bananal", "banana", Vector2(260, 960), 148, 16]
	]:
		var g_name: String = grove_cfg[0]
		var spr_k: String = grove_cfg[1]
		var origin: Vector2 = grove_cfg[2]
		for i in range(4):
			var foot := origin + Vector2((i % 2) * 165 + (i / 2) * 32, (i / 2) * 135 + 10 * sin(i * 1.8))
			var node := place(spr_k, foot, float(grove_cfg[3]) * (0.95 + 0.07 * (i % 3)), float(grove_cfg[4]))
			var ill := node.get_node("Illustration") as Sprite2D
			if ill and i % 2 == 1: ill.flip_h = true
			var key := g_name if i == 0 else "%s/%d" % [g_name, i]
			anchors[key] = foot + Vector2(0, 18)

	var wood_coords := {
		"wood_clareira": [Vector2(735, 548), "firewood", 34],
		"wood_norte": [Vector2(1140, 395), "firewood", 34],
		"wood_igarape": [Vector2(1910, 1185), "firewood", 34],
		"wood_mata_sul": [Vector2(740, 1340), "firewood", 34],
		"shelter_pile_1": [Vector2(860, 725), "shelter_bundle", 38],
		"shelter_pile_2": [Vector2(1440, 845), "shelter_bundle", 38],
		"shelter_pile_3": [Vector2(1720, 1410), "shelter_bundle", 38],
		"breu_tree_1": [Vector2(1370, 515), "breu_resin", 28],
		"breu_tree_2": [Vector2(1630, 1215), "breu_resin", 28],
		"clay_igarape_1": [Vector2(2055, 1365), "clay_lump", 28],
		"clay_igarape_2": [Vector2(2180, 1412), "clay_lump", 28],
		"clay_igarape_3": [Vector2(2215, 1460), "clay_lump", 28]
	}
	for wk: String in wood_coords:
		var wc: Array = wood_coords[wk]
		var sh: Sprite2D = art.ground_shadow(28, 9)
		sh.position = wc[0] - Vector2(0, 2)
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
		"herb_capim_2": [Vector2(1835, 660), "herb_cidreira"],
		"herb_pariri_1": [Vector2(2360, 575), "herb_alecrim"],
		"herb_pariri_2": [Vector2(1380, 1340), "herb_alecrim"]
	}
	for hk: String in herb_coords:
		var hc: Array = herb_coords[hk]
		var hsh: Sprite2D = art.ground_shadow(18, 6)
		hsh.position = hc[0] - Vector2(0, 2)
		soil_layer.add_child(hsh)
		herb_shadows[hk] = hsh
		var hspr: Sprite2D = art.sprite(hc[1], 30)
		hspr.position = hc[0]
		display.add_child(hspr)
		herbs_visuals[hk] = hspr
		anchors[hk] = hc[0]

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var forest_species := ["castanha_tree", "acai_tree", "pequi_tree", "banana", "mango", "acerola_tree"]

	# Moldura densa de dossel nas bordas norte, oeste e leste do mundo
	for i in range(28):
		var tx := 88.0 + i * 102.0 + rng.randf_range(-16.0, 16.0)
		var ty := rng.randf_range(155.0, 240.0)
		var tpos := Vector2(tx, ty)
		if _is_clear_for_scenery(tpos, 68.0, 48.0):
			plant_tree(forest_species[i % forest_species.size()], tpos, rng.randf_range(175.0, 242.0), 20.0)
	for i in range(13):
		var wpos := Vector2(82.0 + rng.randf_range(-12.0, 14.0), 260.0 + i * 148.0)
		if _is_clear_for_scenery(wpos, 64.0, 46.0):
			plant_tree(forest_species[i % 4], wpos, rng.randf_range(168.0, 224.0), 18.0)
		var epos := Vector2(WORLD_SIZE.x - 84.0 + rng.randf_range(-14.0, 12.0), 260.0 + i * 148.0)
		if _is_clear_for_scenery(epos, 64.0, 46.0):
			plant_tree(forest_species[(i + 2) % forest_species.size()], epos, rng.randf_range(168.0, 224.0), 18.0)

	# Árvores de mata fechada enquadrando todas as clareiras, trilhas e margens (sem cobrir pontos focais de interação)
	var placed_trees: Array[Vector2] = []
	for gy in range(290, 2060, 138):
		for gx in range(175, 2760, 152):
			var cand := Vector2(float(gx) + rng.randf_range(-46.0, 46.0), float(gy) + rng.randf_range(-42.0, 42.0))
			if not _is_clear_for_scenery(cand, 76.0, 60.0): continue
			# Manter linha visual livre logo abaixo das frentes de casa/fogueira/aldeia/pier
			if Rect2(260, 430, 320, 180).has_point(cand): continue
			if Rect2(2040, 460, 420, 290).has_point(cand): continue
			if Rect2(1980, 1180, 280, 220).has_point(cand): continue
			var too_close := false
			for pt: Vector2 in placed_trees:
				if cand.distance_to(pt) < 122.0:
					too_close = true
					break
			if too_close: continue
			var sp_g: String = forest_species[rng.randi_range(0, forest_species.size() - 1)]
			var h_g := rng.randf_range(165.0, 232.0)
			plant_tree(sp_g, cand, h_g, 19.0)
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
			var bk: String = bush_keys[(sx + sy) % bush_keys.size()]
			var bh := rng.randf_range(76.0, 112.0)
			var node := place(bk, bpos, bh, 0)
			if rng.randf() < 0.5:
				var ill := node.get_node("Illustration") as Sprite2D
				if ill: ill.flip_h = true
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

func plant_tree(key: String, pos: Vector2, height: float, trunk: float) -> void:
	var tex: Texture2D = art.textures[key]
	var size := tex.get_size() * height / tex.get_height()
	var canopy := Rect2(pos - Vector2(size.x / 2.0, size.y), size)
	var foot := Rect2(pos - Vector2(trunk * 1.6, trunk * 1.4), Vector2(trunk * 3.2, trunk * 2.2))
	for reserved in scenery_reservations:
		if canopy.intersects(reserved): return
	for corridor in road_corridors:
		if foot.intersects(corridor): return
	place(key, pos, height, trunk)

static func compute_plot_position(index: int) -> Vector2:
	var col := index % 4
	var row := index / 4
	return Vector2(458.0 + col * PLOT_STEP.x, 646.0 + row * PLOT_STEP.y)

func nearest(pos: Vector2, cursor: bool = false) -> String:
	var best := 76.0 if cursor else 68.0
	var target := ""
	for key: String in anchors:
		if key in HOME_INDOOR and not inside_building("home", pos): continue
		if visuals.has(key) and not visuals[key].visible: continue
		if key.begins_with("plot"):
			var pidx := key.trim_prefix("plot").to_int()
			if pidx < 0 or pidx >= plot_bases.size() or not plot_bases[pidx].visible:
				continue
		var dist := pos.distance_to(anchors[key])
		if cursor and residents.has(key):
			dist = minf(dist, pos.distance_to(anchors[key] - Vector2(0, 42)))
		if (herbs_visuals.has(key) or wood_visuals.has(key)) and dist > 44.0: continue
		if dist < best:
			best = dist
			target = key
	return target

func update_environment(survival: RefCounted, rod_tip_world: Vector2 = Vector2.ZERO) -> void:
	var now: float = float(survival.state.time)
	if pier_line and pier_bobber:
		var fishing: bool = survival.state.jobs.has("pier")
		pier_line.visible = fishing
		pier_bobber.visible = fishing
		if pier_ripple: pier_ripple.visible = false
		if fishing:
			var biting: bool = survival.can_tend("pier")
			var bob_y := (sin(now * 24.0) * 4.5 + 3.0) if biting else (sin(now * 3.2) * 2.0)
			var bob_pos := Vector2(104, -22 + bob_y)
			pier_bobber.position = bob_pos
			pier_bobber.color = Color("#ffde59") if biting else Color("#d8432e")
			var line_start := Vector2(40, -90)
			if rod_tip_world != Vector2.ZERO and visuals.has("pier"):
				line_start = (visuals["pier"] as Node2D).to_local(rod_tip_world)
			var mid_pt := line_start.lerp(bob_pos, 0.5) + Vector2(0, 12.0 + bob_y * 0.25)
			pier_line.points = PackedVector2Array([line_start, mid_pt, bob_pos])
			if pier_ripple:
				pier_ripple.visible = biting
				if biting:
					var pulse := fmod(now * 2.4, 1.0)
					pier_ripple.position = bob_pos + Vector2(0, 2)
					pier_ripple.scale = Vector2.ONE * (0.55 + pulse * 1.15)
					pier_ripple.modulate.a = 1.0 - pulse

	if book_glint:
		book_glint.visible = not bool(survival.state.get("book_found", false))
		if book_glint.visible:
			book_glint.scale = Vector2.ONE * (0.85 + 0.25 * sin(now * 5.0))

	for hk: String in herbs_visuals:
		var h_ready := now >= float(survival.state.herbs.get(hk, 0.0))
		herbs_visuals[hk].visible = h_ready
		herb_shadows[hk].visible = h_ready
	for wk: String in wood_visuals:
		var w_ready := now >= float(survival.state.woods.get(wk, 0.0))
		wood_visuals[wk].visible = w_ready
		wood_shadows[wk].visible = w_ready

	# Fogueiras pintadas de sobrevivência sem sombra redonda em volta
	var sh_st := int(survival.state.get("shelter_stage", 0))
	for fk: String in survival.state.campfires:
		if not visuals.has(fk): continue
		var built: bool = survival.campfire_built(fk)
		var lit: bool = survival.campfire_lit(fk)
		var fire_visible: bool = built or fk == "campfire" or sh_st >= 1
		visuals[fk].visible = fire_visible
		var ill := visuals[fk].get_node("Illustration") as Sprite2D
		ill.visible = built
		if built:
			var f_key := "campfire_lit" if lit else "campfire_unlit"
			var f_h := 56.0 if lit else 42.0
			if ill.texture != art.textures[f_key] or not is_equal_approx(ill.scale.y * ill.texture.get_height(), f_h):
				art.paint(ill, f_key, f_h)
			if lit:
				var ph := now * 11.0 + float(fk.hash() % 11)
				ill.modulate = Color(1.0 + 0.04 * sin(ph), 1.0 + 0.02 * cos(ph * 1.3), 1.0)
			else:
				ill.modulate = Color.WHITE
		if campfire_markers.has(fk):
			campfire_markers[fk].visible = fire_visible and not built
		if site_obstacles.has(fk):
			site_obstacles[fk].disabled = not built
		if campfire_glows.has(fk):
			var g: Sprite2D = campfire_glows[fk]
			g.visible = lit
			if lit:
				var flick := 1.0 + 0.06 * sin(now * 11.0 + float(fk.hash() % 7))
				g.scale = Vector2(3.2, 2.0) * flick
		if campfire_flames.has(fk):
			campfire_flames[fk].emitting = lit

func refresh(survival: RefCounted) -> void:
	var st := int(survival.state.get("shelter_stage", 0))
	if roofs.has("home"):
		var cabin_ill := roofs["home"].get_node("Illustration") as Sprite2D
		if st == 0:
			art.paint(cabin_ill, "cabin_ruin", 275)
			cabin_ill.modulate = Color.WHITE
		elif st == 1:
			art.paint(cabin_ill, "cabin_ruin", 275)
			cabin_ill.modulate = Color(1.06, 1.03, 0.96)
		elif st == 2:
			art.paint(cabin_ill, "cabin_restored", 282)
			cabin_ill.modulate = Color(0.96, 0.95, 0.92)
		else:
			art.paint(cabin_ill, "cabin_restored", 290)
			cabin_ill.modulate = Color.WHITE

	if interiors.has("home"):
		var room_spr := interiors["home"].get_node("RoomArt") as Sprite2D
		if room_spr:
			room_spr.modulate = [Color("#b5baa8"), Color("#dad6c6"), Color("#f5efe2"), Color.WHITE][clampi(st, 0, 3)]

	# Indoor stations only exist after shelter upgrades
	for k in ["mix", "stove", "pan"]:
		if visuals.has(k):
			var ok: bool = survival.station_built(k)
			visuals[k].visible = ok
			if site_obstacles.has(k):
				site_obstacles[k].disabled = not ok

	# Outdoor survival stations start unbuilt (hidden until book_found, then build_stake until built)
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

	# Plots only appear once Enxada is crafted
	var any_tilled := false
	for i in range(plants.size()):
		var unlocked: bool = survival.plot_unlocked(i)
		plot_bases[i].visible = unlocked
		beds[i].visible = unlocked
		plot_obstacles[i].disabled = not unlocked
		if not unlocked: continue
		var p: Dictionary = survival.state.plots[i]
		var stage := int(p.stage)
		if stage >= 1:
			any_tilled = true
		plants[i].visible = stage >= 2
		var surface: String = ["dry_bed", "tilled_bed", "tilled_bed", "wet_bed", "tilled_bed"][stage]
		var variation := (i + i / 4) % 4
		beds[i].texture = art.textures[surface + (str(variation) if variation > 0 else "")]
		beds[i].modulate = Color("#d8c2a6") if bool(p.get("fertilized", false)) else (Color(1, 1, 1, 0.72) if stage == 0 else Color.WHITE)
		seed_groups[i].visible = stage == 2
		if stage < 2: continue
		var crop_sprites := ["cassava", "herb_cidreira", "bean", "cassava"]
		var bud_sprites := ["rootbud", "seedling", "beanbud", "rootbud"]
		var key: String = crop_sprites[int(p.crop)] if stage >= 4 else bud_sprites[int(p.crop)]
		var height := 48.0
		if stage == 2:
			height = 12.0
		elif stage == 3:
			var gstage: int = survival.plot_growth_stage(p)
			height = [18.0, 28.0, 38.0][clampi(gstage - 1, 0, 2)]
		art.paint(plants[i], key, height)
	if worked_ground:
		worked_ground.visible = any_tilled

func face_speaker(key: String, where: Vector2) -> void:
	if residents.has(key):
		var portrait: Sprite2D = residents[key]
		portrait.flip_h = where.x < portrait.global_position.x
