extends SceneTree

const Art := preload("res://systems/art.gd")
const Layout := preload("res://systems/placement.gd")
const Survival := preload("res://systems/survival.gd")
const Wildlife := preload("res://systems/wildlife.gd")

var failures := 0
var checks := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", message)

func run() -> void:
	var wildlife := Wildlife.new()
	var display := Node2D.new()
	display.y_sort_enabled = true
	root.add_child(display)
	wildlife.build(display, Art.new())
	var farm := Survival.new()
	var distribution := {"mata": 0, "varzea": 0, "costa": 0}
	var layout := Layout.new()
	for animal: Dictionary in wildlife.entities:
		var home: Vector2 = animal.home
		var zone := layout.zone_for_point(home)
		distribution[zone] += 1
		check(not layout.in_water(home), "%s nasce em terra firme" % animal.id)
	check(distribution == {"mata": 14, "varzea": 11, "costa": 6}, "Fauna terrestre distribuída nas três zonas (%s)" % str(distribution))
	for af: Dictionary in wildlife.ambient_fauna:
		if af.mode in ["swim_arc", "underwater"] or str(af.species) == "Peixe-boi":
			check(layout.in_water(af.home), "%s aquático nasce na água" % str(af.species))
	layout.soil_layer.free()

	var boar: Dictionary = wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.species == "Javali").back()
	var paca: Dictionary = wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.species == "Paca")[0]
	var cutia: Dictionary = wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.species == "Cutia")[0]
	var jaguar: Dictionary = wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.species == "Onça-pintada")[0]
	paca.pos = Vector2(540, 620)
	cutia.pos = Vector2(580, 570)
	var origin := wildlife.hunt_target_center(paca) - Vector2(80, 0)
	wildlife.entities.assign([paca, cutia])

	check(not wildlife.shoot_arrow(1, origin, Vector2.RIGHT, farm).fired, "Sem arco não há disparo")
	farm.unlock_tool(4)
	var vitals := farm.ensure_peer(1)
	vitals.stamina = 2.0
	check(not wildlife.shoot_arrow(1, origin, Vector2.RIGHT, farm).fired and is_equal_approx(float(vitals.stamina), 2.0), "Sem vigor o disparo não é aceito")
	vitals.stamina = float(farm.max_stamina())
	var before := float(vitals.stamina)
	check(not wildlife.shoot_arrow(1, origin, Vector2(INF, 0), farm).fired and is_equal_approx(float(vitals.stamina), before), "Mira inválida não altera o estado")
	var missed := wildlife.shoot_arrow(1, origin + Vector2(45, 0), Vector2.LEFT, farm)
	check(missed.fired and not missed.hit and float(vitals.stamina) < before, "Disparo válido para longe do alvo erra e consome vigor")
	check(paca.hp_cur == paca.hp, "Alvo próximo atrás do atirador não é atingido")
	var precise := wildlife.shoot_arrow(1, origin, Vector2.RIGHT, farm)
	check(precise.hit and precise.killed and precise.end.x < float(paca.pos.x) and cutia.hp_cur == cutia.hp, "Acerto usa o corpo visível do primeiro animal na mira")
	check(farm.inventory_count(1, "Carne de caça") == 0, "O abate não concede carne na mochila")
	var key := str(precise.get("drop_id", ""))
	var drop: Dictionary = farm.state.get("hunting_drops", {}).get(key, {})
	check(not drop.is_empty() and drop.pos == paca.pos and int(drop.qty) == 1, "Uma porção de carne fica no chão com o abate da paca")
	wildlife.sync_drops(farm, display)
	var holder: Node2D = wildlife.drop_nodes.get(key)
	check(is_instance_valid(holder) and holder.position == paca.pos and holder.get_parent().y_sort_enabled, "Carne é desenhada no solo com ordenação em profundidade")
	check(wildlife.nearest_drop(farm, paca.pos) == key and "Carne de caça" in wildlife.drop_prompt(farm, key), "Drop próximo oferece a interação física")
	check(wildlife.collect_drop(farm, 2, key, origin).is_empty(), "Coleta distante é recusada")
	check(not wildlife.collect_drop(farm, 2, key, paca.pos).is_empty() and farm.inventory_count(2, "Carne de caça") == 1, "Companheiro próximo pode recolher a caça")
	check(wildlife.collect_drop(farm, 1, key, paca.pos).is_empty() and farm.inventory_count(1, "Carne de caça") == 0, "A mesma porção só é recolhida uma vez")
	wildlife.sync_drops(farm, display)
	check(not wildlife.drop_nodes.has(key), "O sprite some depois de recolher")

	wildlife.entities.assign([jaguar])
	var jaguar_origin := wildlife.hunt_target_center(jaguar) - Vector2(80, 0)
	var defense := wildlife.shoot_arrow(1, jaguar_origin, Vector2.RIGHT, farm)
	check(defense.hit and not defense.get("killed", false) and jaguar.hp_cur == jaguar.hp and farm.state.hunting_drops.is_empty(), "Na infância o tiro afasta a onça sem gerar carne")

	farm.state.age_stage = 2
	farm.state.hunt_xp = 7
	vitals.stamina = float(farm.max_stamina())
	wildlife.entities.assign([boar])
	var boar_origin := wildlife.hunt_target_center(boar) - Vector2(80, 0)
	var adult := wildlife.shoot_arrow(1, boar_origin, Vector2.RIGHT, farm)
	drop = farm.state.hunting_drops.get(adult.get("drop_id", ""), {})
	check(adult.get("killed", false) and not drop.is_empty() and drop.item == "Carne suína" and drop.qty == 2 and drop.special, "Caçador experiente deixa duas porções especiais de carne suína no chão")
	var repeated := wildlife.shoot_arrow(1, boar_origin, Vector2.RIGHT, farm)
	check(repeated.fired and not repeated.hit and farm.state.hunting_drops.size() == 1, "Presa abatida não pode conceder um segundo drop")
	display.queue_free()
	await process_frame
	print("%d verificações de caça, %d falhas." % [checks, failures])
	quit(1 if failures else 0)
