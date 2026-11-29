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

	# 1. Tela inicial amazônica
	world.hud.show_title_screen(false)
	await create_timer(0.2).timeout
	await snap("tela")
	world.hud.enter_village(-1)
	await create_timer(0.2).timeout

	var survivor: CharacterBody2D = world.actors[1]

	# 2. Clareira da casa abandonada (Estágio 0 - Ruína) com Criança e fogueira acesa
	survivor.position = world.land.anchors["campfire"] + Vector2(-42, 18)
	world.farm.hands[1] = "Lenha"
	if not world.perform(1, "campfire", 0):
		fail("light campfire")
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("vila")

	# 3. Interior da casa abandonada e descoberta do Livro da Floresta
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

	# 5. Fauna perigosa, caça com arco e bosques de açaí/castanha
	world.hud.equip_tool(5)
	survivor.position = Vector2(1420, 1650)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("horta")

	# 6. Evolução do abrigo (Estágio 3 - Morada Restaurada) e fase Adulto (92 px) à noite junto à fogueira
	world.farm.state.shelter_stage = 3
	world.farm.state.age_stage = 2
	world.farm.state.time = 390.0 # Anoitecer na mata
	world.land.refresh(world.farm)
	survivor.position = world.land.anchors["campfire"] + Vector2(46, 16)
	world.camera.reset_smoothing()
	await create_timer(0.35).timeout
	await snap("refeicao")

	# 7. Livro da Floresta aberto (Receitas Amazônicas e Herbário)
	world.hud.toggle()
	world.hud.tabs.current_tab = 1
	await create_timer(0.2).timeout
	await snap("caderno")
	world.hud.tabs.current_tab = 0
	await create_timer(0.2).timeout
	await snap("personagens")
	world.hud.toggle()

	print("Percurso gráfico amazônico: ", "FALHOU" if failed else "OK")
	world.queue_free()
	await process_frame
	await create_timer(0.25).timeout
	quit(1 if failed else 0)
