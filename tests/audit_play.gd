extends SceneTree

var w: Node
var a: CharacterBody2D
var failures: int = 0

func _initialize() -> void:
	call_deferred("run")

func key(code: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = down
	Input.parse_input_event(ev)
	Input.flush_buffered_events()

func tap(code: Key) -> void:
	key(code, true)
	key(code, false)
	await process_frame

func check(ok: bool, label: String) -> void:
	print("OK " if ok else "FALHA ", label)
	if not ok: failures += 1

func pause(seconds: float) -> void:
	await create_timer(seconds).timeout

func warp(pt: Vector2) -> void:
	a.position = pt
	a.velocity = Vector2.ZERO
	await pause(0.24)

func approach(site: String) -> void:
	await warp(Vector2(w.land.anchors[site]) + Vector2(0, 24))
	check(w.target == site, "alvo " + site + " (observado " + w.target + ")")

func act(site: String, code: Key = KEY_E) -> void:
	await approach(site)
	await tap(code)

func select(item: String) -> void:
	var i: int = w.farm._find_inv_slot_for(w.farm.ensure_inventory(1), item, false)
	w.hud.inventory_select_requested.emit(i)

func count(item: String) -> int:
	return w.farm.inventory_count(1, item)

func run() -> void:
	if not OS.get_user_data_dir().begins_with("/tmp/"):
		printerr("Execute com XDG_DATA_HOME em um diretório temporário exclusivo.")
		quit(2)
		return
	w = preload("res://scenes/village.tscn").instantiate()
	root.add_child(w)
	await pause(0.3)
	w.start_new_game()
	w.hud.enter_village(-1)
	a = w.actors[1]
	var start := a.position
	key(KEY_D, true)
	await pause(0.4)
	key(KEY_D, false)
	var walking := a.position.x - start.x
	check(walking > 10, "D move %.1f px" % walking)
	start = a.position
	key(KEY_SHIFT, true)
	key(KEY_RIGHT, true)
	await pause(0.4)
	key(KEY_RIGHT, false)
	key(KEY_SHIFT, false)
	check(a.position.x - start.x > walking * 1.15, "seta + Shift corre %.1f px" % (a.position.x - start.x))
	var door_x: float = w.land.SITES.home[0].x + w.land.doorways.home
	await warp(Vector2(door_x, 408))
	key(KEY_W, true)
	await pause(0.56)
	key(KEY_W, false)
	await pause(0.35)
	check(w.land.inside_building("home", a.position), "entrada pela porta")
	await act("forest_book", KEY_SPACE)
	check(w.farm.state.book_found, "Espaço descobre o Livro")
	if not w.farm.state.book_found: await act("forest_book")
	var saved: Dictionary = w.Save.recover(w.Survival.new().state)
	check(saved.book_found, "checkpoint do Livro gravado com a descoberta")
	await tap(KEY_J)
	check(w.hud.page.visible, "J abre o Livro")
	if w.hud.page.visible: await tap(KEY_J)
	check(not w.hud.page.visible, "volta ao cenário")
	await warp(Vector2(4600, 767))
	key(KEY_S, true)
	await pause(0.65)
	key(KEY_S, false)
	await pause(0.35)
	check(not w.land.inside_building("home", a.position), "saída pela porta")
	await tap(KEY_I)
	check(w.hud.inventory_page.visible, "I abre mochila")
	await tap(KEY_I)
	await tap(KEY_B)
	check(w.hud.workshop_page.visible, "B abre construção")
	start = a.position
	key(KEY_D, true)
	await pause(0.5)
	key(KEY_D, false)
	check(a.position.distance_to(start) < 10, "posição na oficina: desvio %.1f px" % a.position.distance_to(start))
	await tap(KEY_B)
	await act("mandioca_clareira", KEY_F)
	check(count("Mandioca") == 2, "F colhe duas mandiocas")
	for site: String in ["wood_clareira", "wood_norte", "wood_igarape", "wood_mata_sul", "cipo_clareira", "pedra_clareira", "costa_coco_1"]:
		await act(site)
	check(count("Coco") >= 1 and count("Lenha") >= 3 and count("Pedra") >= 1 and count("Cipó") >= 1, "insumos coletados no mapa")
	select("Cipó")
	await approach("craft_bench")
	var before_collision := a.position.y
	key(KEY_UP, true)
	await pause(0.85)
	key(KEY_UP, false)
	check(a.position.y < before_collision - 10.0 and a.position.y >= w.land.SITES.craft_bench[0].y, "tronco bloqueia travessia frontal")
	await act("craft_bench")
	check(count("Barbante vegetal") == 2, "torcer cipó no tronco")
	select("")
	await act("craft_bench")
	check(w.farm.has_tool(1), "cuia física no tronco")
	await act("craft_bench")
	check(w.farm.has_tool(3), "vara física no tronco")
	await tap(KEY_3)
	check(w.hud.tool_id == 3, "tecla 3 seleciona vara")
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	root.push_input(wheel, true)
	check(w.hud.tool_id != 3, "roda muda ferramenta")
	await tap(KEY_3)
	await act("pier")
	var job: Dictionary = w.farm.state.jobs.get(w.farm.fishing_job_key(1), {})
	check(not job.is_empty(), "vara lançada no trapiche")
	if not job.is_empty():
		await pause(maxf(0.3, float(job.ready) - float(w.farm.state.time) + 0.25))
		await tap(KEY_E)
	var fish_count := 0
	for species: String in w.farm.FISH_SPECIES: fish_count += count(species)
	check(fish_count > 0, "peixe recolhido")
	await tap(KEY_1)
	await warp(Vector2(548, 468))
	await tap(KEY_B)
	w.enter_placement_mode("campfire")
	check(w.placement_active, "prévia da fogueira ativa")
	w.placement_pos = Vector2(548, 438)
	await tap(KEY_SPACE)
	var built: bool = w.farm.state.campfires.has("camp_1")
	check(built, "erguer fogueira no chão com lenha coletada")
	if built:
		select("")
		await act("camp_1")
		check(w.farm.campfire_lit("camp_1"), "acender fogueira")
		select("Mandioca")
		await act("camp_1")
		check(w.farm.state.jobs.has("camp_1"), "mandioca sobre o fogo")
		await pause(4.5)
		await tap(KEY_E)
		check(count("Macaxeira assada") == 1, "retirar macaxeira assada")
		select("Macaxeira assada")
		var nutrition: float = w.farm.ensure_peer(1).hunger
		await tap(KEY_R)
		check(count("Macaxeira assada") == 0 and float(w.farm.ensure_peer(1).hunger) >= nutrition, "R consome e recupera nutrição")
	for site: String in ["shelter_pile_1", "shelter_pile_2"]: await act(site)
	select("Material de abrigo")
	await act("shelter_work")
	select("Material de abrigo")
	await act("shelter_work")
	check(w.farm.state.shelter_stage >= 1, "estrutura escorada")
	await act("herb_copaiba_1")
	var snake: Dictionary = w.wildlife.entities[0]
	for animal: Dictionary in w.wildlife.entities:
		if str(animal.species) == "Jararaca":
			snake = animal
			break
	await warp(snake.pos)
	await pause(2.5)
	check(w.farm.is_poisoned(1), "bote da jararaca aplica veneno")
	select("Copaíba")
	await act("healer")
	check(not w.farm.is_poisoned(1) and w.hud.dialogue.visible and int(w.farm.state.shaman_heals) > 0, "erva entregue e tratamento pelo Pajé")
	await tap(KEY_ESCAPE)
	for site: String in ["varzea_pedra", "wood_clareira", "wood_norte", "pedra_trilha"]:
		await act(site)
	select("")
	await act("craft_bench")
	check(w.farm.has_tool(4), "arco fabricado · " + w.hud.news.text)
	await tap(KEY_4)
	await warp(Vector2(1200, 720))
	await pause(0.5)
	var stamina: float = w.farm.ensure_peer(1).stamina
	var shot := InputEventMouseButton.new()
	shot.position = root.get_visible_rect().size * 0.5
	shot.button_index = MOUSE_BUTTON_LEFT
	shot.pressed = true
	root.push_input(shot, true)
	check(float(w.farm.ensure_peer(1).stamina) < stamina, "clique esquerdo dispara arco e consome vigor")
	await tap(KEY_1)
	for wave in range(4):
		for site: String in ["pedra_clareira", "pedra_abrigo", "pedra_trilha", "pedra_igarape_1", "pedra_igarape_2", "varzea_pedra", "varzea_pedra_oeste", "costa_sal"]:
			await act(site)
		select("Pedra")
		while count("Pedra") > 0 and int(w.farm.state.shelter_stage) < 5:
			var before := count("Pedra")
			await act("shelter_work")
			if count("Pedra") == before: break
		if int(w.farm.state.shelter_stage) == 5: break
		await pause(22.5)
	check(w.farm.state.shelter_stage == 5, "cinco etapas de restauração concluídas com materiais colhidos")
	# Repetir a troca de jornada com uma fogueira que já teve um indicador de receita.
	check(not w.indicators.is_empty(), "indicador presente antes da troca de jornada")
	w.start_new_game()
	await pause(0.3)
	check(w.indicators.is_empty(), "indicadores da jornada anterior liberados")
	w.queue_free()
	await process_frame
	await process_frame
	print("TOTAL FALHAS ", failures)
	quit(1 if failures else 0)
