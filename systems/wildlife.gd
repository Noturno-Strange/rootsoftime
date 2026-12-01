extends RefCounted

const Survival = preload("res://systems/survival.gd")

const ANIM_FRAMES := {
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
	{"id": "prey_costa_1", "species": "Mutum", "anim": "mutum", "height": 36.0, "home": Vector2(10180, 820), "radius": 145.0, "speed": 92.0, "hostile": false, "hp": 1}
]

const RESPAWN_TIME := 38.0
const SAFE_ZONES := [
	[Vector2(450, 520), 210.0],  # Clareira imediata do abrigo
	[Vector2(2220, 520), 290.0]  # Aldeia indígena protegida
]

var entities: Array[Dictionary] = []
var nodes: Dictionary = {}
var alert_badges: Dictionary = {}
var ambient_layer: Node2D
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
		ent["alert"] = false
		ent["anim_phase"] = 0.0
		ent["frame_key"] = ""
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
	var bird_cfgs := [
		{"origin": Vector2(540, 480), "rx": 360.0, "ry": 210.0, "speed": 0.42, "phase": 0.2, "color": Color("#d93829"), "accent": Color("#f5c23b")}, # Arara vermelha (Zona 1 clareira)
		{"origin": Vector2(1580, 920), "rx": 480.0, "ry": 260.0, "speed": 0.36, "phase": 1.8, "color": Color("#2a7fd4"), "accent": Color("#ffd34d")}, # Arara azul (Zona 1 mata)
		{"origin": Vector2(2360, 1180), "rx": 240.0, "ry": 310.0, "speed": 0.34, "phase": 2.9, "color": Color("#f4f6f0"), "accent": Color("#f0ba54")}, # Garça branca (Igarapé)
		{"origin": Vector2(6980, 740), "rx": 420.0, "ry": 250.0, "speed": 0.40, "phase": 0.9, "color": Color("#2a7fd4"), "accent": Color("#ffd34d")}, # Arara (Zona 2)
		{"origin": Vector2(7860, 880), "rx": 260.0, "ry": 340.0, "speed": 0.35, "phase": 3.4, "color": Color("#f4f6f0"), "accent": Color("#f0ba54")}, # Garça (Riacho Zona 2)
		{"origin": Vector2(10280, 720), "rx": 320.0, "ry": 220.0, "speed": 0.38, "phase": 1.3, "color": Color("#d93829"), "accent": Color("#f5c23b")}, # Arara (Zona 3)
		{"origin": Vector2(10780, 760), "rx": 220.0, "ry": 280.0, "speed": 0.32, "phase": 4.1, "color": Color("#f4f6f0"), "accent": Color("#f0ba54")}  # Garça (Foz Zona 3)
	]
	for bcfg: Dictionary in bird_cfgs:
		var root := Node2D.new()
		ambient_layer.add_child(root)
		var gshadow := Polygon2D.new()
		gshadow.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(0, -3.5), Vector2(9, 0), Vector2(0, 3.5)])
		gshadow.color = Color(0.08, 0.12, 0.06, 0.28)
		gshadow.position = Vector2(12, 74)
		root.add_child(gshadow)
		var bird_body := Node2D.new()
		root.add_child(bird_body)
		var w_l := Polygon2D.new()
		w_l.polygon = PackedVector2Array([Vector2(0, -2), Vector2(-14, -7), Vector2(-17, -1), Vector2(-3, 2)])
		w_l.color = bcfg.color
		bird_body.add_child(w_l)
		var w_r := Polygon2D.new()
		w_r.polygon = PackedVector2Array([Vector2(0, -2), Vector2(14, -7), Vector2(17, -1), Vector2(3, 2)])
		w_r.color = bcfg.color
		bird_body.add_child(w_r)
		var torso := Polygon2D.new()
		torso.polygon = PackedVector2Array([Vector2(-3, -6), Vector2(3, -6), Vector2(4, 2), Vector2(0, 9), Vector2(-4, 2)])
		torso.color = bcfg.accent
		bird_body.add_child(torso)
		flying_birds.append({"cfg": bcfg, "root": root, "body": bird_body, "wl": w_l, "wr": w_r, "last_pos": bcfg.origin})

	var fly_spots := [
		Vector2(480, 520), Vector2(720, 495), Vector2(1980, 1240), Vector2(2180, 590),
		Vector2(6620, 590), Vector2(7150, 740), Vector2(7460, 440), Vector2(7680, 1020),
		Vector2(10180, 620), Vector2(10460, 780)
	]
	var fly_colors := [Color("#40c4ff"), Color("#ffe066"), Color("#ff9c54"), Color("#8ef59a")]
	for fi in range(fly_spots.size()):
		var bf := Node2D.new()
		bf.position = fly_spots[fi]
		ambient_layer.add_child(bf)
		var wing_l := Polygon2D.new()
		wing_l.polygon = PackedVector2Array([Vector2(0, 0), Vector2(-5.5, -3.5), Vector2(-4.5, 3.0)])
		wing_l.color = fly_colors[fi % fly_colors.size()]
		bf.add_child(wing_l)
		var wing_r := Polygon2D.new()
		wing_r.polygon = PackedVector2Array([Vector2(0, 0), Vector2(5.5, -3.5), Vector2(4.5, 3.0)])
		wing_r.color = fly_colors[fi % fly_colors.size()]
		bf.add_child(wing_r)
		butterflies.append({"node": bf, "wl": wing_l, "wr": wing_r, "home": fly_spots[fi], "phase": float(fi) * 1.17})

func tick_ambient(_dt: float, now: float) -> void:
	for b: Dictionary in flying_birds:
		var cfg: Dictionary = b.cfg
		var th := now * float(cfg.speed) + float(cfg.phase)
		var npos: Vector2 = cfg.origin + Vector2(cos(th) * float(cfg.rx), sin(th * 1.35) * float(cfg.ry))
		var vel := npos - Vector2(b.last_pos)
		b.last_pos = npos
		var root: Node2D = b.root
		root.position = npos
		var body: Node2D = b.body
		if vel.length() > 0.05:
			body.rotation = vel.angle() + PI * 0.5
		var flap := sin(now * 9.5 + float(cfg.phase))
		(b.wl as Polygon2D).scale.x = 0.65 + 0.45 * flap
		(b.wr as Polygon2D).scale.x = 0.65 + 0.45 * flap
	for f: Dictionary in butterflies:
		var ph := now * 1.6 + float(f.phase)
		var fnode: Node2D = f.node
		fnode.position = Vector2(f.home) + Vector2(cos(ph) * 34.0 + sin(ph * 2.1) * 12.0, sin(ph * 1.4) * 22.0 - 12.0)
		var flutter := 0.35 + 0.65 * absf(sin(now * 13.0 + float(f.phase)))
		(f.wl as Polygon2D).scale.x = flutter
		(f.wr as Polygon2D).scale.x = flutter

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
			ent.alert = false
			continue
		if int(ent.hp_cur) <= 0:
			ent.hp_cur = int(ent.hp)
			ent.pos = ent.home
		ent.cooldown = maxf(0.0, float(ent.cooldown) - dt)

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

		var target_vel := Vector2.ZERO
		var alert_now := false

		if bool(ent.hostile):
			var aggro_range := (235.0 if ent.species == "Onça-pintada" else 125.0) * (1.22 if is_night else 1.0) * detect_mult
			if _in_safe_zone(pos, survival, anchors):
				target_vel = (home - pos).normalized() * float(ent.speed) * 1.25
			elif nearest_peer != -1 and nearest_dist < aggro_range and not _in_safe_zone(nearest_pos, survival, anchors):
				alert_now = true
				var chase_dir := (nearest_pos - pos).normalized()
				if pos.distance_to(home) < float(ent.radius) * 1.65:
					target_vel = chase_dir * float(ent.speed)
				else:
					target_vel = (home - pos).normalized() * float(ent.speed) * 0.8
				var bite_reach := 40.0 if ent.species == "Onça-pintada" else 30.0
				if nearest_dist <= bite_reach and float(ent.cooldown) <= 0.0:
					ent.cooldown = 3.2
					var msg: String = survival.apply_hazard_hit(nearest_peer, str(ent.species))
					events.append({"kind": "bite", "peer": nearest_peer, "species": ent.species, "pos": pos, "message": msg})
			else:
				var phase := now * 0.65 + float(id_str.hash() % 17)
				var patrol := home + Vector2(cos(phase), sin(phase * 0.8)) * (float(ent.radius) * 0.45)
				if pos.distance_to(patrol) > 8.0:
					target_vel = (patrol - pos).normalized() * float(ent.speed) * 0.42
		else:
			var spook_range := 135.0 * detect_mult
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

func shoot_arrow(shooter_id: int, origin: Vector2, aim_dir: Vector2, survival: RefCounted) -> Dictionary:
	if not survival.has_tool(4):
		return {"hit": false, "end": origin, "message": "Construa primeiro o Arco indígena na bancada de criação!"}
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
	if target_ent.species == "Onça-pintada" and survival.life_stage() == 0:
		target_ent.pos = Vector2(target_ent.pos) + dir * 48.0
		target_ent.cooldown = 2.0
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
	survival.state.hunt_xp = int(survival.state.get("hunt_xp", 0)) + (3 if bool(target_ent.hostile) else 2)
	survival.discover(str(target_ent.species))
	var gained := ""
	if not bool(target_ent.hostile):
		if survival.has_space_for(shooter_id, "Carne de caça", survival.hunt_level() >= 2):
			survival.add_item(shooter_id, "Carne de caça", survival.hunt_level() >= 2, true)
			gained = " · Carne de caça coletada!"
		else:
			survival.state.storage.append("Carne de caça")
			gained = " · Carne de caça guardada no abrigo!"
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
		entities[i].pos = row[0]
		entities[i].vel = row[1]
		entities[i].respawn_at = row[2]
		entities[i].alert = row[3]
		if row.size() > 4:
			entities[i].anim_phase = row[4]
	sync_visuals(now)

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
		if absf(vel.x) > 3.0:
			spr.flip_h = vel.x < 0.0
		var moving := vel.length() > 5.0
		var seq: Array = ANIM_FRAMES[ent.anim]
		var frame_idx := int(ent.anim_phase) % seq.size() if moving else 0
		var desired_key: String = seq[frame_idx]
		if ent.get("frame_key", "") != desired_key and art_ref != null:
			art_ref.paint(spr, desired_key, float(ent.height))
			ent["frame_key"] = desired_key
		spr.position.y = -absf(sin(float(ent.anim_phase) * PI * 0.5)) * 1.2 if moving else 0.0
		var badge: Label = alert_badges.get(ent.id)
		if badge:
			badge.visible = bool(ent.alert)
