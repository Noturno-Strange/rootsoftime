extends SceneTree

var world: Node
var failed := false

func _initialize() -> void:
	call_deferred("run")

func fail(reason: String) -> void:
	printerr("FALHA VISUAL: ", reason)
	failed = true

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var destination := OS.get_environment("ROOTS_VISUAL_DIR")
	if destination.is_empty():
		destination = "res://reports"
	var result := root.get_texture().get_image().save_jpg(destination.path_join(name + ".jpg"), 0.91)
	if result != OK:
		fail("snap " + name)
	await process_frame

func _wait_action_ready(peer_id: int = 1) -> void:
	while Time.get_ticks_msec() - int(world.last_actions.get(peer_id, -1000)) < 250:
		await process_frame

func run() -> void:
	world = preload("res://scenes/village.tscn").instantiate()
	world.test_mode = true
	root.add_child(world)
	await create_timer(0.3).timeout
	world.start_new_game()
	await create_timer(0.2).timeout

	# 1. Tela inicial estilo Memory Card PS1 (3 slots com retrato e tempo de jogo) + Seleção de Personagem
	world.hud.refresh_save_slots([
		{"exists": true, "slot": 0, "avatar": 0, "playtime": 862.0, "day": 2, "season": "Cheia", "age_stage": 0, "shelter_stage": 1, "book_count": 8},
		{"exists": false, "slot": 1},
		{"exists": false, "slot": 2}
	])
	world.hud.show_title_screen(true)
	await create_timer(0.2).timeout
	await snap("tela")
	world.hud.title_options.pressed.emit()
	if not world.hud.cover.visible or not world.hud.title_settings.visible:
		fail("opções abertas fora da partida")
	await snap("opcoes")
	world.hud.close_title_submenu()
	world.hud.title_records.pressed.emit()
	await snap("jornadas")
	world.hud.slot_buttons[1].pressed.emit()
	if not world.hud.char_cards[world.hud.char_chosen].has_focus():
		fail("foco no personagem selecionado")
	world.hud.close_title_submenu()
	if not world.hud.slot_buttons[1].has_focus():
		fail("retorno ao registro da jornada")
	world.hud.slot_buttons[1].pressed.emit()
	await create_timer(0.2).timeout
	await snap("selecao")
	world.hud.enter_village(-1)
	await create_timer(0.2).timeout

	var survivor: CharacterBody2D = world.actors[1]

	# 2. Clareira inicial selvagem (Ruína cheia de buracos/rachaduras -> fogueira montada e acesa livremente)
	world.farm.add_item(1, "Lenha", false, false, 4)
	if not world.perform_place_campfire(1, Vector2(548, 438)):
		fail("place free campfire")
	survivor.position = Vector2(548, 468)
	world.perform(1, "camp_1", 0)
	survivor.position = Vector2(468, 534)
	world.land.update_environment(world.farm)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("vila")

	survivor.position = world.land.anchors.mandioca_clareira + Vector2(-34, 18)
	world.camera.reset_smoothing()
	await create_timer(0.4).timeout
	await snap("mandioca_clareira")
	if not world.perform(1, "mandioca_clareira") or world.farm.inventory_count(1, "Mandioca") != 2:
		fail("colher mandioca da clareira")

	# 3. Interior da casa abandonada (apenas mesa antiga, Livro da Floresta e cama rústica)
	survivor.position = world.land.anchors["forest_book"] + Vector2(0, 18)
	world.camera.reset_smoothing()
	await create_timer(0.3).timeout
	await _wait_action_ready()
	if not world.perform(1, "forest_book", 0) or not bool(world.farm.state.book_found):
		fail("discover forest book")
	await snap("interior")

	# 4. Aldeia indígena e tratamento / conversa real com o Pajé Raoni
	survivor.position = world.land.anchors["healer"] + Vector2(-46, 12)
	world.farm.apply_hazard_hit(1, "Jararaca")
	world.farm.hands[1] = "Copaíba"
	world.camera.reset_smoothing()
	await create_timer(0.3).timeout
	await _wait_action_ready()
	if not world.perform(1, "healer", 0) or world.farm.is_poisoned(1) or not world.hud.dialogue.visible:
		fail("shaman cure")
	await create_timer(0.1).timeout
	await snap("conversa")
	world.hud.close_dialogue()

	# 5. Construir ferramentas (Vara + Arco Indígena) na Criação [B], testar pesca segurando vara e disparo com flecha
	for _step in range(world.farm.TOOL_CRAFT_STEPS.size()):
		var materials: Dictionary = world.farm.TOOL_CRAFT_STEPS[_step].materials
		for item: String in materials: world.farm.add_item(1, item, false, false, materials[item])
		world.farm.craft_tool_step(1)
	world.hud.equip_tool(3)
	survivor.position = world.land.anchors["pier"] + Vector2(-18, 0)
	await _wait_action_ready()
	world.perform(1, "pier", 3)
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	await snap("pesca")
	survivor.position = Vector2(8028, 850)
	world.fish_from_shore(1, 3)
	world.camera.reset_smoothing()
	await create_timer(0.32).timeout
	await snap("vara_margem")
	world.farm.add_item(1, "Cipó", false, false, 3)
	world.farm.add_item(1, "Barbante vegetal", false, false, 2)
	world.farm.craft_utensil(1, "fishing_net")
	world.hud.equip_tool(0)
	survivor.position = Vector2(9560, 588)
	world.camera.reset_smoothing()
	world.fish_from_shore(1, 0)
	await create_timer(0.24).timeout
	if survivor.activity != "net": fail("lançamento da rede")
	await snap("rede_margem")
	# 5A2. Nado na enseada do igarapé (submersão com shader de linha d'água e varal em terra firme ao fundo)
	survivor.position = Vector2(2680, 592)
	survivor.swimming = world.land.in_water(survivor.position)
	survivor.pose(Vector2(52, 0), 0.12, "")
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	await snap("nado")
	survivor.swimming = false
	survivor.pose(Vector2.ZERO, 0.05, "")
	# 5B. Ponte sobre o igarapé e saída da trilha sul até a borda da Zona 1 (sem portal)
	survivor.position = Vector2(2730, 554)
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	await snap("ponte_igarape")
	survivor.position = Vector2(1460, 2060)
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	await snap("trilha_borda")

	# 5C. Zona 2 — Várzea natural/selvagem + 3 estações artesanais integradas ao solo
	world.farm.add_item(1, "Argila", false, false, 8)
	world.farm.add_item(1, "Pedra", false, false, 8)
	world.farm.add_item(1, "Lenha", false, false, 8)
	world.farm.add_item(1, "Cipó", false, false, 4)
	world.farm.add_item(1, "Barbante vegetal", false, false, 3)
	world.perform_place_station(1, "panela_barro", Vector2(6820, 675), false)
	world.perform_place_station(1, "tipiti", Vector2(6995, 760), false)
	world.perform_place_station(1, "tacho_cobre", Vector2(7210, 790), true)
	survivor.position = Vector2(6920, 740)
	world.land.refresh(world.farm)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("horta")
	survivor.position = Vector2(6945, 1530)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("barreiro")
	survivor.position = world.land.anchors["boar_tracks"] + Vector2(0, 30)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await _wait_action_ready()
	if world.target != "boar_tracks" or not world.perform(1, "boar_tracks"):
		fail("examinar pegadas no barreiro")
	await snap("rastros")
	var tracks_time := float(world.farm.state.time)
	for minute in [870, 1260]:
		world.farm.state.time = preload("res://systems/weather.gd").time_at(1, minute)
		await create_timer(1.0).timeout
		while world.hud.toast_busy or Time.get_ticks_msec() < world.hud.message_until:
			await create_timer(0.2).timeout
		await snap("rastros_chuva" if minute == 870 else "rastros_noite")
	world.farm.state.time = tracks_time

	# 5D. Zona 3 — Foz dos Coqueirais & Margem costeira + Trapiche da Foz
	survivor.position = Vector2(11020, 755)
	world.land.refresh(world.farm)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("costa")

	# 6. Evolução completa da casa (Estágio 5: sem buracos/rachaduras) + Forno de barro posicionado pelo jogador
	world.farm.state.shelter_stage = 5
	world.farm.state.age_stage = 2
	world.farm.add_item(1, "Argila", false, false, 3)
	world.farm.add_item(1, "Pedra", false, false, 2)
	world.perform_place_station(1, "forno_lenha", Vector2(315, 505), false)
	world.farm.state.time = 390.0
	world.land.refresh(world.farm)
	world.land.update_environment(world.farm)
	survivor.position = Vector2(470, 520)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("refeicao")

	# 7. Painel estilizado da estação culinária (Pamonha) & Mochila Ilimitada
	world.farm.add_item(1, "Milho ralado", false, false, 4)
	world.farm.add_item(1, "Leite", false, false, 2)
	world.farm.add_item(1, "Açúcar mascavo", false, false, 2)
	world.farm.add_item(1, "Palha de milho", false, false, 2)
	world.farm.add_item(1, "Barbante vegetal", false, false, 2)
	world.hud.open_station_panel(world.farm, 1, "fogao_demo", "panela_barro")
	await create_timer(0.25).timeout
	await snap("caderno")
	world.hud.close_station_panel()

	# 8. Mochila da Floresta + Barra de Itens Usáveis visível + Utensílios + Carrossel
	world.farm.state.inventories[1] = world.farm._empty_inventory()
	for demo_item in ["Carne bovina", "Carne suína", "Carne de galinha", "Costela bovina", "Peixe moqueado", "Tigela de açaí", "Feijão", "Feijão-preto", "Feijão-verde", "Feijão-fradinho", "Camarão fresco", "Camarão seco"]:
		world.farm.add_item(1, demo_item, false, false)
	world.farm.assign_usable_slot(1, 0, 0)
	world.farm.assign_usable_slot(1, 1, 5)
	for ud_idx in range(mini(2, world.farm.utensil_defs().size())):
		var ud_d: Dictionary = world.farm.utensil_defs()[ud_idx]
		for mk: String in ud_d.get("cost", {}):
			world.farm.add_item(1, mk, false, false, int(ud_d.cost[mk]))
		world.farm.craft_utensil(1, str(ud_d.id))
	world.hud.open_inventory(world.farm, 1)
	world.hud.refresh(world.farm, 1, "", "E")
	await create_timer(0.25).timeout
	await snap("mochila")
	world.hud.close_inventory()
	world.hud.show_tool_wheel(0, survivor, world.farm, 1)
	await create_timer(0.22).timeout
	await snap("carrossel")
	world.hud.toggle_avatar_picker()
	await create_timer(0.2).timeout
	await snap("troca_personagem")
	world.hud.close_avatar_picker()
	world.hud.enter_village(2)
	world.hud.refresh(world.farm, 1, "", "E")
	await create_timer(0.2).timeout
	await snap("missoes")
	world.hud.toggle()

	survivor.position = world.land.anchors.costa_peixe + Vector2(-28, 12)
	world.farm.add_item(1, "Lenha", false, false, 4)
	world.farm.add_item(1, "Cipó", false, false, 2)
	await _wait_action_ready()
	if not world.perform(1, "costa_peixe", 0) or not world.farm.state.has("fish_pen"):
		fail("construção do pesqueiro")
	world.camera.reset_smoothing()
	await create_timer(0.4).timeout
	await snap("pesqueiro_foz")

	survivor.position = Vector2(4455, 741)
	world.farm.add_item(1, "Argila", false, false, 3)
	world.farm.add_item(1, "Pedra", false, false, 2)
	if not world.perform_place_station(1, "panela_barro", Vector2(4420, 1340)):
		fail("panela no interior")
	world.camera.reset_smoothing()
	await create_timer(0.4).timeout
	await snap("panela_interior")

	survivor.position = world.land.anchors.guaranazal + Vector2(218, -35)
	world.camera.reset_smoothing()
	await create_timer(0.5).timeout
	await snap("guaranazal_cupuacuzal")

	survivor.position = world.land.anchors.crop_arroz_1 + Vector2(-95, 35)
	world.camera.reset_smoothing()
	await create_timer(0.5).timeout
	await snap("cultivos_varzea")

	var prey: Dictionary = world.wildlife.entities.filter(func(animal: Dictionary) -> bool: return animal.id == "prey_1")[0]
	survivor.position = Vector2(prey.pos) + Vector2(-43, 0)
	world.farm.ensure_peer(1).stamina = world.farm.max_stamina()
	world.hud.equip_tool(4)
	var aim: Vector2 = world.wildlife.hunt_target_center(prey) - (survivor.position + world.ARROW_OFFSET)
	if not world.perform_hunt(1, aim) or world.farm.state.hunting_drops.is_empty():
		fail("abate deixa carne no cenário")
	else:
		world.camera.reset_smoothing()
		await create_timer(0.35).timeout
		await snap("carne_no_cenario")
		var drop: String = world.farm.state.hunting_drops.keys()[0]
		var portion: Dictionary = world.farm.state.hunting_drops[drop]
		survivor.position = Vector2(portion.pos) + Vector2(0, 16)
		var before: int = world.farm.inventory_total(1, portion.item)
		await _wait_action_ready()
		if not world.perform(1, drop) or world.farm.inventory_total(1, portion.item) != before + int(portion.qty):
			fail("recolher carne no cenário")

	print("Percurso gráfico amazônico: ", "FALHOU" if failed else "OK")
	world.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit(1 if failed else 0)
