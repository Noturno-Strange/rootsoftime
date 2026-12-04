extends RefCounted

const Survival = preload("res://systems/survival.gd")

const ANIM_FRAMES := {
	"javali": ["javali_0", "javali_1", "javali_2", "javali_1"],
	"onca": ["onca_0", "onca_1", "onca_2", "onca_3"],
	"cutia": ["cutia_0", "cutia_1", "cutia_2", "cutia_3"],
	"mutum": ["mutum_0", "mutum_1", "mutum_2", "mutum_3"],
	"jararaca": ["jararaca_0", "jararaca_1", "jararaca_2", "jararaca_1"],
	"lacraia": ["lacraia_0", "lacraia_1", "lacraia_2", "lacraia_1"]
}

const SPAWNS := [
	{"id": "snake_1", "species": "Jararaca", "anim": "jararaca", "height": 32.0, "home": Vector2(1280, 620), "radius": 110.0, "speed": 68.0, "hostile": true, "hp": 2},
	{"id": "snake_2", "species": "Jararaca", "anim": "jararaca", "height": 32.0, "home": Vector2(880, 1460), "radius": 120.0, "speed": 72.0, "hostile": true, "hp": 2},
	{"id": "centipede_1", "species": "Lacraia", "anim": "lacraia", "height": 26.0, "home": Vector2(1560, 960), "radius": 95.0, "speed": 78.0, "hostile": true, "hp": 1},
	{"id": "centipede_2", "species": "Lacraia", "anim": "lacraia", "height": 26.0, "home": Vector2(1980, 1520), "radius": 105.0, "speed": 80.0, "hostile": true, "hp": 1},
	{"id": "jaguar_1", "species": "Onça-pintada", "anim": "onca", "height": 66.0, "home": Vector2(1420, 1520), "radius": 240.0, "speed": 134.0, "hostile": true, "hp": 4},
	{"id": "prey_1", "species": "Cutia", "anim": "cutia", "height": 31.0, "home": Vector2(980, 920), "radius": 150.0, "speed": 96.0, "hostile": false, "hp": 1},
	{"id": "prey_2", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(1740, 1080), "radius": 140.0, "speed": 92.0, "hostile": false, "hp": 1},
	{"id": "prey_3", "species": "Paca", "anim": "cutia", "height": 34.0, "home": Vector2(620, 1280), "radius": 145.0, "speed": 98.0, "hostile": false, "hp": 1},
	{"id": "prey_varzea_1", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(6650, 620), "radius": 145.0, "speed": 90.0, "hostile": false, "hp": 1},
	{"id": "prey_varzea_2", "species": "Cutia", "anim": "cutia", "height": 32.0, "home": Vector2(7380, 1460), "radius": 150.0, "speed": 94.0, "hostile": false, "hp": 1},
	{"id": "prey_varzea_3", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(7720, 740), "radius": 140.0, "speed": 90.0, "hostile": false, "hp": 1},
	{"id": "prey_costa_1", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(10180, 820), "radius": 145.0, "speed": 92.0, "hostile": false, "hp": 1},
	{"id": "javali_1", "species": "Javali", "anim": "javali", "height": 45.0, "home": Vector2(6907, 1395), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"},
	{"id": "javali_2", "species": "Javali", "anim": "javali", "height": 42.0, "home": Vector2(6980, 1357), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"},
	{"id": "javali_3", "species": "Javali", "anim": "javali", "height": 37.0, "home": Vector2(7020, 1428), "radius": 72.0, "speed": 85.0, "hostile": false, "hp": 2, "meat": "Carne suína"}
]

# Trechos pelo pasto e borda da mata, terminando no ponto de lama de cada animal.
const BOAR_ROUTE := [
	Vector2(12, -75), Vector2(84, -106), Vector2(156, -65),
	Vector2(151, 29), Vector2(80, 85), Vector2(14, 63), Vector2.ZERO
]
const BOAR_QUIET_TIME := 1.4

const OBSERVATION_SECONDS := 2.0
const OBSERVATION_DISTANCE := 210.0
const FLEE_DISTANCE := 135.0

const RESPAWN_TIME := 38.0
const SAFE_ZONES := [
	[Vector2(450, 520), 210.0],  # Clareira imediata do abrigo
	[Vector2(2220, 520), 290.0]  # Aldeia indígena protegida
]

var entities: Array[Dictionary] = []
var nodes: Dictionary = {}
var alert_badges: Dictionary = {}
var ambient_layer: Node2D
var ambient_motes: Array[CPUParticles2D] = []
var flying_birds: Array[Dictionary] = []
var butterflies: Array[Dictionary] = []
var art_ref: RefCounted

static func clamp_to_zone(pt: Vector2, home: Vector2) -> Vector2:
	if home.x >= 9600.0:
		return pt.clamp(Vector2(9690, 140), Vector2(11000, 1360))
	if home.x >= 6000.0:
		return pt.clamp(Vector2(6090, 160), Vector2(8020, 1690))
	return pt.clamp(Vector2(110, 210), Vector2(2760, 2060))

func build(display: Node2D, art: RefCounted) -> void:
	art_ref = art
	for k: String in nodes:
		if is_instance_valid(nodes[k]):
			nodes[k].queue_free()
	if is_instance_valid(ambient_layer):
		ambient_layer.queue_free()
	entities.clear()
	nodes.clear()
	alert_badges.clear()
	flying_birds.clear()
	butterflies.clear()
	ambient_motes.clear()

	ambient_layer = Node2D.new()
	ambient_layer.z_index = 45
	display.add_child(ambient_layer)
	_build_ambient_life()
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
		var sh_w := float(cfg.height) * (1.55 if cfg.anim == "onca" else 1.05)
		holder.add_child(art.ground_shadow(sh_w, maxf(8.0, float(cfg.height) * 0.28)))
		var first_frame: String = ANIM_FRAMES[cfg.anim][0]
		var spr: Sprite2D = art.sprite(first_frame, float(cfg.height))
		spr.name = "Sprite"
		ent["frame_key"] = first_frame
		if cfg.species == "Paca":
			spr.modulate = Color("#9e724d")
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

func _build_ambient_life() -> void:
	for mote_pos: Vector2 in [
		Vector2(450, 500), Vector2(1280, 820), Vector2(2150, 520),
		Vector2(6980, 740), Vector2(7420, 1080), Vector2(10280, 720)
	]:
		var motes := CPUParticles2D.new()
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

func tick_ambient(_dt: float, now: float) -> void:
	var WeatherCls := preload("res://systems/weather.gd")
	var night := WeatherCls.is_night(now)
	var rain := WeatherCls.raining(now)
	for m: CPUParticles2D in ambient_motes:
		if not is_instance_valid(m): continue
		m.emitting = not rain
		if night:
			m.scale_amount_min = 2.0
			m.scale_amount_max = 3.6
			m.color = Color(0.78, 1.0, 0.46, 0.72 + 0.18 * sin(now * 3.0))
		else:
			m.scale_amount_min = 1.2
			m.scale_amount_max = 2.4
			m.color = Color("#fff3b0", 0.34)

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
	var is_night := preload("res://systems/weather.gd").is_night(now)
	var detect_mult := 0.75 if survival.life_stage() == 3 else 1.0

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

		if ent.anim == "javali" and survival.state.book_found and not "Javali" in survival.state.book:
			var previous: Dictionary = ent.get("observers", {})
			var watching := {}
			for peer: int in actors:
				var observer = actors[peer]
				var distance: float = pos.distance_to(observer.position)
				if distance <= FLEE_DISTANCE or distance > OBSERVATION_DISTANCE or observer.velocity.length() > 5.0 or observer.sleeping:
					continue
				var duration := float(previous.get(peer, 0.0)) + dt
				if duration >= OBSERVATION_SECONDS:
					survival.discover("Javali")
					events.append({"kind": "sighting", "peer": peer, "pos": pos})
					break
				watching[peer] = duration
			ent.observers = watching
		else:
			ent.erase("observers")

		var target_vel := Vector2.ZERO
		var alert_now := false

		if bool(ent.hostile):
			var season_mult := 1.0
			if str(ent.species) in ["Jararaca", "Lacraia"]:
				season_mult = 1.12 if preload("res://systems/weather.gd").season_index(now) == 0 else 0.88
			var aggro_range := (235.0 if ent.species == "Onça-pintada" else 125.0) * (1.22 if is_night else 1.0) * detect_mult * season_mult
			if _in_safe_zone(pos, survival, anchors):
				ent.windup = 0.0
				target_vel = (home - pos).normalized() * float(ent.speed) * 1.25
			elif nearest_peer != -1 and is_night and ent.species == "Onça-pintada" and str(survival.hands.get(nearest_peer, "")) == "Resina de breu" and nearest_dist < 105.0:
				ent.windup = 0.0
				alert_now = true
				target_vel = (pos - nearest_pos).normalized() * float(ent.speed) * 0.72
			elif nearest_peer != -1 and nearest_dist < aggro_range and not _in_safe_zone(nearest_pos, survival, anchors):
				alert_now = true
				var chase_dir := (nearest_pos - pos).normalized()
				var bite_reach := 40.0 if ent.species == "Onça-pintada" else 30.0
				if float(ent.get("windup", 0.0)) > 0.0:
					ent.windup = maxf(0.0, float(ent.windup) - dt)
					target_vel = -chase_dir * float(ent.speed) * 0.25
					if float(ent.windup) <= 0.0:
						if nearest_dist <= bite_reach * 1.45:
							ent.cooldown = 3.2
							var msg: String = survival.apply_hazard_hit(nearest_peer, str(ent.species))
							events.append({"kind": "bite", "peer": nearest_peer, "species": ent.species, "pos": pos, "message": msg})
						else:
							ent.cooldown = 1.2
							events.append({"kind": "dodge", "peer": nearest_peer, "species": ent.species, "pos": pos})
				else:
					if pos.distance_to(home) < float(ent.radius) * 1.65:
						target_vel = chase_dir * float(ent.speed)
					else:
						target_vel = (home - pos).normalized() * float(ent.speed) * 0.8
					if nearest_dist <= bite_reach and float(ent.cooldown) <= 0.0:
						ent.windup = 0.55 if ent.species == "Onça-pintada" else 0.48
						events.append({"kind": "telegraph", "peer": nearest_peer, "species": ent.species, "pos": pos})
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

		ent.vel = target_vel
		ent.pos = clamp_to_zone(pos + target_vel * dt, home)
		if target_vel.length() > 5.0:
			ent.anim_phase = float(ent.anim_phase) + target_vel.length() * dt * 0.115
		if not ent.alert and alert_now:
			events.append({"kind": "alert", "species": ent.species, "pos": ent.pos})
		ent.alert = alert_now

	tick_ambient(dt, now)
	sync_visuals(now)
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

func shoot_arrow(shooter_id: int, origin: Vector2, aim_dir: Vector2, survival: RefCounted) -> Dictionary:
	if not survival.has_tool(4):
		return {"hit": false, "end": origin, "message": "Construa primeiro o Arco indígena na Criação [B]!"}
	var dir := aim_dir.normalized() if aim_dir.length() > 0.05 else Vector2.RIGHT
	var max_range := 230.0 + float(survival.hunt_level() - 1) * 45.0
	var power := 1 + (1 if survival.life_stage() >= 1 else 0) + (1 if survival.hunt_level() >= 3 else 0)
	var best_idx := -1
	var best_dist := max_range
	var now := float(survival.state.time)

	for i in range(entities.size()):
		var ent: Dictionary = entities[i]
		if float(ent.respawn_at) > now: continue
		var to_ent: Vector2 = Vector2(ent.pos) - origin
		var d := to_ent.length()
		if d > best_dist or d < 8.0: continue
		var align := dir.dot(to_ent / d)
		if align < 0.55 and d > 52.0: continue
		best_dist = d
		best_idx = i

	survival.spend_stamina(shooter_id, 6.0)
	if best_idx < 0:
		return {"hit": false, "end": origin + dir * max_range, "message": "Flecha disparada na mata."}

	var target_ent: Dictionary = entities[best_idx]
	var hit_pos: Vector2 = target_ent.pos
	target_ent["hit_flash"] = 0.18
	if target_ent.species == "Onça-pintada" and survival.life_stage() == 0:
		target_ent.pos = Vector2(target_ent.pos) + dir * 48.0
		target_ent.cooldown = 2.0
		target_ent.windup = 0.0
		survival.discover("Onça-pintada")
		return {
			"hit": true,
			"end": hit_pos,
			"message": "A onça é forte demais para uma criança! Ela recuou — corra para a fogueira!"
		}

	target_ent.hp_cur = int(target_ent.hp_cur) - power
	if int(target_ent.hp_cur) > 0:
		target_ent.pos = Vector2(target_ent.pos) + dir * 28.0
		return {"hit": true, "end": hit_pos, "message": "%s atingida! Mais um disparo firme!" % target_ent.species}

	target_ent.respawn_at = now + RESPAWN_TIME
	target_ent.alert = false
	target_ent.windup = 0.0
	var rested_bonus := 1 if survival.is_rested() else 0
	survival.state.hunt_xp = int(survival.state.get("hunt_xp", 0)) + (3 if bool(target_ent.hostile) else 2) + rested_bonus
	survival.discover(str(target_ent.species))
	var gained := ""
	var meat := str(target_ent.get("meat", "Carne de caça"))
	if not bool(target_ent.hostile):
		if survival.has_space_for(shooter_id, meat, survival.hunt_level() >= 2):
			survival.add_item(shooter_id, meat, survival.hunt_level() >= 2, true)
			gained = " · %s coletada!" % meat
		else:
			survival.state.storage.append(meat)
			gained = " · %s guardada no abrigo!" % meat
	sync_visuals(now)
	return {
		"hit": true,
		"end": hit_pos,
		"killed": true,
		"message": ("Perigo afastado (%s)!" if bool(target_ent.hostile) else "Caça bem-sucedida (%s)!" ) % target_ent.species + gained
	}

func serialize_net() -> Array:
	var out := []
	for ent: Dictionary in entities:
		out.append([ent.pos, ent.vel, float(ent.respawn_at), bool(ent.alert), float(ent.anim_phase)])
	return out

func apply_net(snapshot: Array, now: float) -> void:
	for i in range(mini(entities.size(), snapshot.size())):
		var row: Array = snapshot[i]
		var ent := entities[i]
		var position: Vector2 = row[0]
		var respawned := float(ent.respawn_at) > 0.0 and float(row[2]) <= now and float(ent.respawn_at) != float(row[2])
		if ent.anim == "javali":
			if not ent.has("net_pos") or Vector2(ent.pos).distance_to(position) > 150.0 or respawned:
				ent.pos = position
				ent.vel = row[1]
				if row.size() > 4: ent.anim_phase = row[4]
			ent.net_pos = position
			ent.net_vel = row[1]
			ent.net_prediction = 0.0
		else:
			ent.pos = position
			ent.vel = row[1]
			if row.size() > 4: ent.anim_phase = row[4]
		ent.respawn_at = row[2]
		ent.alert = row[3]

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

func sync_visuals(now: float) -> void:
	for ent: Dictionary in entities:
		var holder: Node2D = nodes.get(ent.id)
		if not holder: continue
		var alive := float(ent.respawn_at) <= now
		holder.visible = alive
		if not alive: continue
		holder.position = ent.pos
		var spr := holder.get_node("Sprite") as Sprite2D
		var vel: Vector2 = ent.vel
		var boar: bool = ent.anim == "javali"
		if absf(vel.x) > (9.0 if boar else 3.0):
			spr.flip_h = vel.x < 0.0
		var moving := vel.length() > 5.0
		if boar:
			moving = vel.length() > (6.0 if ent.get("walking", false) else 13.0)
			ent.walking = moving
		var seq: Array = ANIM_FRAMES[ent.anim]
		var frame_idx := int(ent.anim_phase) % seq.size() if moving else 0
		var desired_key: String = "javali_3" if ent.anim == "javali" and not moving else seq[frame_idx]
		if ent.get("frame_key", "") != desired_key and art_ref != null:
			var height := float(ent.height)
			if boar:
				var reference: Texture2D = art_ref.textures["javali_0"]
				var frame: Texture2D = art_ref.textures[desired_key]
				height *= float(frame.get_height()) / float(reference.get_height())
			art_ref.paint(spr, desired_key, height)
			ent["frame_key"] = desired_key
		spr.position.y = -absf(sin(float(ent.anim_phase) * PI * 0.5)) * 1.2 if moving and not boar else 0.0
		var base_tint := Color("#9e724d") if str(ent.species) == "Paca" else Color.WHITE
		if float(ent.get("hit_flash", 0.0)) > 0.0:
			spr.modulate = Color(1.5, 1.4, 1.15)
		elif float(ent.get("windup", 0.0)) > 0.0:
			spr.modulate = Color(1.35, 0.72, 0.62)
		else:
			spr.modulate = base_tint
		var badge: Label = alert_badges.get(ent.id)
		if badge:
			badge.visible = bool(ent.alert)
			badge.text = "!!" if float(ent.get("windup", 0.0)) > 0.0 else "!"
