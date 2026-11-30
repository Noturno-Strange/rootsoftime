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
	var result := root.get_texture().get_image().save_jpg("res://reports/" + name + ".jpg", 0.91)
	if result != OK:
		fail("snap " + name)

func run() -> void:
	world = preload("res://scenes/village.tscn").instantiate()
	root.add_child(world)
	await create_timer(0.4).timeout

	# 1. Tela inicial estilo Memory Card PS1 (3 slots com retrato e tempo de jogo) + Seleção de Personagem
	world.hud.refresh_save_slots([
		{"exists": true, "slot": 0, "avatar": 0, "playtime": 862.0, "day": 2, "season": "Cheia", "age_stage": 0, "shelter_stage": 1, "book_count": 8},
		{"exists": false, "slot": 1},
		{"exists": false, "slot": 2}
	])
	world.hud.show_title_screen(true)
	await create_timer(0.2).timeout
	await snap("tela")
	world.hud.open_char_select(1)
	await create_timer(0.2).timeout
	await snap("selecao")
	world.hud.enter_village(-1)
	await create_timer(0.2).timeout

	var survivor: CharacterBody2D = world.actors[1]

	# 2. Clareira inicial selvagem (Ruína Abandonada, sem estações pré-prontas) -> construir e acender fogueira
	survivor.position = world.land.anchors["campfire"] + Vector2(-42, 18)
	world.farm.hands[1] = "Lenha"
	if not world.perform(1, "campfire", 0):
		fail("build campfire")
	await create_timer(0.25).timeout
	world.farm.hands[1] = "Lenha"
	if not world.perform(1, "campfire", 0):
		fail("light campfire")
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("vila")

	# 3. Interior da casa abandonada (apenas mesa antiga, Livro da Floresta e cama rústica)
	survivor.position = world.land.anchors["forest_book"] + Vector2(0, 18)
	world.camera.reset_smoothing()
	await create_timer(0.3).timeout
	if not world.perform(1, "forest_book", 0) or not bool(world.farm.state.book_found):
		fail("discover forest book")
	await snap("interior")

	# 4. Aldeia indígena e tratamento / conversa com o Pajé Raoni
	survivor.position = world.land.anchors["healer"] + Vector2(-46, 12)
	world.farm.apply_hazard_hit(1, "Jararaca")
	world.camera.reset_smoothing()
	await create_timer(0.3).timeout
	world.hud.show_dialogue("healer", "Pajé Raoni · Traga copaíba e andiroba da mata para curarmos a peçonha da jararaca.")
	await snap("conversa")
	world.hud.close_dialogue()
	world.farm.hands[1] = "Copaíba"
	if not world.perform(1, "healer", 0) or world.farm.is_poisoned(1):
		fail("shaman cure")

	# 5. Construir ferramentas (Vara + Arco Indígena), testar pesca segurando vara e disparo com flecha
	for _step in range(4):
		world.farm.hands[1] = "Material de abrigo"
		world.farm._handle_craft_bench(1)
		world.farm.hands[1] = "Resina de breu"
		world.farm._handle_craft_bench(1)
	world.hud.equip_tool(3)
	survivor.position = world.land.anchors["pier"] + Vector2(-18, 0)
	world.perform(1, "pier", 3)
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	await snap("pesca")
	world.hud.equip_tool(4)
	survivor.position = Vector2(1305, 1520)
	world.camera.reset_smoothing()
	await create_timer(0.25).timeout
	world.perform_hunt(1, Vector2.RIGHT)
	await create_timer(0.12).timeout
	await snap("horta")

	# 6. Evolução construída do abrigo (Estágio 3), estações construídas e fase Adulto (92 px) à noite
	world.farm.state.shelter_stage = 3
	world.farm.state.age_stage = 2
	for bk: String in world.farm.BUILD_COSTS:
		world.farm.state.built_stations[bk] = 2
	world.farm.state.time = 390.0
	world.land.refresh(world.farm)
	world.land.update_environment(world.farm)
	survivor.position = world.land.anchors["campfire"] + Vector2(46, 16)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("refeicao")

	# 7. Livro da Floresta aberto (Jornada de Criação e Receitas Amazônicas)
	world.hud.toggle()
	world.hud.tabs.current_tab = 2
	await create_timer(0.2).timeout
	await snap("personagens")
	world.hud.tabs.current_tab = 1
	await create_timer(0.2).timeout
	await snap("caderno")
	world.hud.toggle()

	# 8. Mochila da Floresta (Inventário nas folhas do livro) + Carrossel de ícones acima da cabeça
	for demo_item in ["Lenha", "Lenha", "Lenha", "Açaí", "Açaí", "Castanha-do-pará", "Material de abrigo", "Material de abrigo", "Copaíba", "Tacacá"]:
		world.farm.add_item(1, demo_item, demo_item == "Tacacá", false)
	world.hud.open_inventory(world.farm, 1)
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

	print("Percurso gráfico amazônico: ", "FALHOU" if failed else "OK")
	world.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit(1 if failed else 0)
