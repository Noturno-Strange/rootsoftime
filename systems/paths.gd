extends RefCounted

const STEP := 12
var grid := AStarGrid2D.new()
var grids: Dictionary = {}
var land_ref: RefCounted

func _build_zone_grid(region_rect: Rect2i, bounds_rect: Rect2, extra_rect: Rect2, colliders: Array[Rect2]) -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = region_rect
	g.cell_size = Vector2.ONE * STEP
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var x0 := region_rect.position.x
	var x1 := region_rect.end.x
	var y0 := region_rect.position.y
	var y1 := region_rect.end.y
	for x in range(x0, x1):
		for y in range(y0, y1):
			var pt := Vector2(x, y) * STEP
			if not bounds_rect.has_point(pt) and not (extra_rect.size.x > 0.0 and extra_rect.has_point(pt)):
				g.set_point_solid(Vector2i(x, y))
	for r: Rect2 in colliders:
		var rx0 := maxi(x0, ceili(r.position.x / STEP))
		var rx1 := mini(x1 - 1, floori(r.end.x / STEP))
		var ry0 := maxi(y0, ceili(r.position.y / STEP))
		var ry1 := mini(y1 - 1, floori(r.end.y / STEP))
		for x in range(rx0, rx1 + 1):
			for y in range(ry0, ry1 + 1):
				g.set_point_solid(Vector2i(x, y))
	return g

func build(land: RefCounted) -> void:
	land_ref = land
	var colliders: Array[Rect2] = []
	for entry: Node in land.display.find_children("*", "CollisionShape2D", true, false):
		var shape := entry as CollisionShape2D
		if not shape.shape is RectangleShape2D: continue
		var size: Vector2 = shape.shape.size
		colliders.append(Rect2(shape.global_position - size / 2.0, size).grow(8.0))

	var mata_ext := Vector2(maxf(land.WORLD_SIZE.x, land.HOME_FLOOR_RECT.end.x + 120.0), maxf(land.WORLD_SIZE.y, land.HOME_FLOOR_RECT.end.y + 120.0))
	grids["mata"] = _build_zone_grid(
		Rect2i(Vector2i.ZERO, Vector2i((mata_ext / STEP).ceil())),
		land.BOUNDS,
		land.HOME_FLOOR_RECT,
		colliders
	)
	grid = grids["mata"]

	var vrect: Rect2 = land.ZONE_RECTS["varzea"]
	grids["varzea"] = _build_zone_grid(
		Rect2i(Vector2i((vrect.position / STEP).floor()), Vector2i((vrect.size / STEP).ceil())),
		land.zone_bounds(vrect.get_center()),
		Rect2(),
		colliders
	)

	var crect: Rect2 = land.ZONE_RECTS["costa"]
	grids["costa"] = _build_zone_grid(
		Rect2i(Vector2i((crect.position / STEP).floor()), Vector2i((crect.size / STEP).ceil())),
		land.zone_bounds(crect.get_center()),
		Rect2(),
		colliders
	)

func _zone_of(pt: Vector2) -> String:
	if not land_ref:
		return "mata"
	var z: String = land_ref.zone_for_point(pt)
	return "mata" if z == "home" else z

func walkable_in(g: AStarGrid2D, point: Vector2) -> Vector2i:
	var cell := Vector2i((point / STEP).round())
	if g.is_in_boundsv(cell) and not g.is_point_solid(cell): return cell
	for radius in range(1, 10):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var p := cell + Vector2i(x, y)
				if g.is_in_boundsv(p) and not g.is_point_solid(p): return p
	return Vector2i(-1, -1)

func walkable(point: Vector2) -> Vector2i:
	var z := _zone_of(point)
	var g: AStarGrid2D = grids.get(z, grid)
	return walkable_in(g, point)

func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var z_from := _zone_of(from)
	var z_to := _zone_of(to)
	var target := to
	if z_from != z_to and land_ref:
		if z_from == "mata":
			target = land_ref.ZONE_EXITS["mata_to_varzea"].pos
		elif z_from == "varzea":
			target = land_ref.ZONE_EXITS["varzea_to_costa" if z_to == "costa" else "varzea_to_mata"].pos
		elif z_from == "costa":
			target = land_ref.ZONE_EXITS["costa_to_varzea"].pos
	var g: AStarGrid2D = grids.get(z_from, grid)
	var start := walkable_in(g, from)
	var end := walkable_in(g, target)
	if start.x < 0 or end.x < 0: return PackedVector2Array()
	return g.get_point_path(start, end)
