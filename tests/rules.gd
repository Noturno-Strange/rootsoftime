extends SceneTree

const Survival = preload("res://systems/survival.gd")
const Save = preload("res://systems/save.gd")
const Weather = preload("res://systems/weather.gd")
const Layout = preload("res://systems/placement.gd")

var failures := 0
var checks := 0

func check(ok: bool, title: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FALHOU: ", title)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world := preload("res://scenes/village.tscn").instantiate()
	root.add_child(world)
	await physics_frame

	# 1. Prólogo de Sobrevivência Pura: nada pré-construído, sem arco inicial
	var s := Survival.new()
	check(s.life_stage() == 0 and s.life_stage_name() == "Criança" and is_equal_approx(s.life_scale(), 70.0), "Início na fase Criança (70 px)")
	check(not bool(s.state.book_found) and int(s.state.shelter_stage) == 0, "Casa abandonada inicia no estágio 0 sem Livro encontrado")
	check(s.has_tool(0) and not s.has_tool(1) and not s.has_tool(2) and not s.has_tool(3) and not s.has_tool(4) and Survival.TOOL_NAMES.size() == 5 and not "Enxada" in Survival.TOOL_NAMES, "Inicia apenas com Mãos/Cesto — sem arco pronto nem ferramentas")
	check(not s.campfire_built("campfire") and not s.campfire_built("camp_east"), "Fogueiras iniciam não construídas")
	for bk: String in Survival.BUILD_COSTS:
		check(not s.station_built(bk), "Estação externa inicia não construída: " + bk)
	check(not s.plot_unlocked(0) and s.state.storage.is_empty(), "Roçado inicia bloqueado e sem itens grátis")
	check(not bool(world.wildlife.shoot_arrow(1, Vector2(500, 500), Vector2.RIGHT, s).get("hit", false)), "Impede disparar flecha sem ter construído o arco indígena")

	# Encontrar o Livro da Floresta na casa abandonada habilita o aprendizado de criação
	var book_msg := s.act(1, "forest_book")
	check(bool(s.state.book_found) and "Livro da Floresta" in book_msg, "Encontrar o Livro da Floresta na casa abandonada")
	check(s.state.book.has("Copaíba") and s.state.book.has("Jararaca"), "Livro da Floresta registra saberes iniciais")

	# 2. Construir ferramentas progressivamente no Tronco de Criação (craft_bench)
	while int(s.state.tool_craft_stage) < Survival.TOOL_CRAFT_STEPS.size():
		s.hands[1] = "Material de abrigo"
		check(not s.act(1, "craft_bench").is_empty(), "Aplicar material no Tronco de Criação")
	check(s.has_tool(3) and s.has_tool(1) and s.has_tool(2) and s.has_tool(4), "Todas as 5 ferramentas (incluindo Arco indígena [5]) construídas fisicamente")
	check(s.plot_unlocked(0), "Roçado desbloqueado após preparar as Mudas nativas (sem enxada)")

	# 3. Clima Amazônico (Dia 1 seco, 1 pancada à tarde com aviso 30s a partir do Dia 2)
	check(Weather.season_name(0.0) == "Cheia", "Estação inicial é a Cheia Amazônica")
	check(not Weather.raining(Weather.time_at(0, 860)), "Dia 1 é seco para aprender a fogueira sem surpresa")
	check(Weather.rain_coming(Weather.time_at(1, 840) - 20.0) and Weather.climate_kind(Weather.time_at(1, 840) - 20.0) == "Chuva chegando...", "Aviso de chuva 30s antes da pancada da tarde")
	var vazante_time := float(Weather.DAYS_PER_SEASON) * Weather.SECONDS_PER_DAY + 10.0
	check(Weather.season_name(vazante_time) == "Vazante", "Transição para a estação da Vazante")

	# 4. Fogueiras: construir primeiro, acender, chuva da Cheia apagando, resina de breu e assados
	s.hands[1] = "Lenha"
	var build_fire_msg := s.act(1, "camp_east")
	check(s.campfire_built("camp_east") and not s.campfire_lit("camp_east") and "construída" in build_fire_msg, "Construir fogueira fisicamente antes de acender")
	s.hands[1] = "Lenha"
	var lit_msg := s.act(1, "camp_east")
	check(s.campfire_lit("camp_east") and "Fogueira acesa" in lit_msg, "Acender fogueira construída com Lenha")
	s.state.time = Weather.time_at(1, 850)
	check(Weather.raining(s.state.time), "Temporal da tarde da Cheia ativo no Dia 2")
	s.tick(1.0)
	check(not s.campfire_lit("camp_east"), "Chuva tropical apaga fogueira exposta sem resina")
	s.hands[1] = "Lenha"
	check("Chuva forte" in s.act(1, "camp_east") and not s.campfire_lit("camp_east"), "Impede acender só com lenha sob temporal")
	s.hands[1] = "Resina de breu"
	check("Resina" in s.act(1, "camp_east") and s.campfire_lit("camp_east"), "Resina de breu-branco acende e impermeabiliza fogueira na chuva")
	s.tick(5.0)
	check(s.campfire_lit("camp_east"), "Fogueira com resina permanece acesa durante o temporal")

	# Assar peixe na fogueira com mecânica 'No ponto ★'
	s.hands[1] = "Tambaqui"
	check("Assando" in s.act(1, "camp_east"), "Colocar Tambaqui para assar na fogueira")
	s.tick(1.8)
	check(s.can_tend("camp_east") and "No ponto" in s.act(1, "camp_east"), "Virar peixe na brasa no ponto certo")
	s.tick(3.0)
	check("★" in s.act(1, "camp_east") and s.hands[1] == "Peixe moqueado" and bool(s.state.special_hands.get(1, false)), "Retirar Peixe moqueado especial ★")

	# 5. Nutrição, Vigor, Veneno de Serpente/Lacraia e Cura com o Pajé na Aldeia Indígena
	var v := s.ensure_peer(1)
	v.hunger = 40.0
	check("comeu Peixe moqueado" in s.consume_hand(1) and float(v.hunger) > 85.0, "Consumir alimento preparado restaura Nutrição e Vigor")
	var bite_msg := s.apply_hazard_hit(1, "Jararaca")
	check("Picada de jararaca" in bite_msg and s.is_poisoned(1), "Picada de Jararaca aplica condição de Veneno")
	var hp_before_poison := float(v.hp)
	s.tick(4.0)
	check(float(v.hp) < hp_before_poison, "Veneno drena saúde ao longo do tempo")
	s.hands[1] = ""
	check(not s.act(1, "herb_copaiba_1").is_empty() and s.hands[1] == "Copaíba", "Colher Copaíba na mata")
	var paje_msg := s.act(1, "healer")
	check("Pajé Raoni" in paje_msg and not s.is_poisoned(1) and is_equal_approx(float(v.hp), float(s.max_hp())), "Pajé Raoni cura veneno e restaura saúde ao receber erva medicinal")
	s.hands[1] = "Andiroba"
	check("Antídoto" in s.act(1, "healer") and s.hands[1] == "Antídoto da floresta", "Pajé entrega Antídoto da Floresta quando o jogador está saudável")
	s.apply_hazard_hit(1, "Lacraia")
	check(s.is_poisoned(1) and not s.consume_hand(1).is_empty() and not s.is_poisoned(1), "Antídoto da Floresta portátil cura veneno de Lacraia em campo")

	# 6. Trocas na aldeia indígena e Restauração do Abrigo (0 -> 3) + Ciclo de Vida (0 -> 3)
	s.hands[1] = "Beiju de folha"
	check("material de abrigo" in s.act(1, "craftsman").to_lower() and s.hands[1] == "Material de abrigo", "Artesão indígena troca comida tradicional por Material de abrigo")
	for target_stage in [1, 2, 3]:
		while int(s.state.shelter_stage) < target_stage:
			s.hands[1] = "Material de abrigo"
			check(not s.act(1, "shelter_work").is_empty(), "Aplicar material na reforma do abrigo rumo ao estágio %d" % target_stage)
	check(int(s.state.shelter_stage) == 3, "Abrigo evoluiu até Morada Amazônica Completa (Estágio 3)")

	var growth_test := Survival.new()
	check(growth_test.life_stage() == 0, "Fase 0: Criança")
	growth_test.act(1, "forest_book")
	growth_test.state.shelter_stage = 1
	growth_test.act(1, "bed")
	check(growth_test.life_stage() == 0, "Dormir uma noite não envelhece a criança")
	growth_test.state.time = 3.5 * Weather.SECONDS_PER_DAY
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 1 and growth_test.life_stage_name() == "Jovem" and is_equal_approx(growth_test.life_scale(), 82.0), "Fase 1: Jovem (82 px)")
	growth_test.state.time = 7.5 * Weather.SECONDS_PER_DAY
	growth_test.state.shelter_stage = 2
	for lore_i in range(10): growth_test.state.book.append("Saber %d" % lore_i)
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 2 and growth_test.life_stage_name() == "Adulto" and is_equal_approx(growth_test.life_scale(), 92.0), "Fase 2: Adulto (92 px)")
	growth_test.state.time = 12.5 * Weather.SECONDS_PER_DAY
	growth_test.state.shelter_stage = 3
	growth_test._check_growth_milestone()
	check(growth_test.life_stage() == 3 and growth_test.life_stage_name() == "Ancião" and is_equal_approx(growth_test.life_scale(), 88.0), "Fase 3: Ancião (88 px)")

	# Identidade visual estável: mesmo sobrevivente em todas as fases, sem enxada
	var ActorScript := preload("res://systems/actor.gd")
	for ap in range(4):
		var probe = ActorScript.new()
		probe.setup(world.art)
		probe.appearance = ap
		for ls in range(4):
			probe.life_stage = ls
			for act_name in ["", "build", "seed", "harvest"]:
				probe.activity = act_name
				probe.action_time = 0.3 if act_name != "" else 0.0
				probe.pose(Vector2.ZERO, 0.016, "")
				var fk: String = probe.facing_key
				check(fk.begins_with("surv%d_" % ap) and not "hoe" in fk and ("kid" in fk) == (ls <= 1), "Personagem %d fase %d mantém identidade (%s)" % [ap, ls, fk])
		probe.free()
	check(not world.art.textures.has("hoe"), "Atlas sem sprite de enxada")
	check(world.art.textures.has("campfire_lit") and world.art.textures.has("campfire_unlit") and world.art.textures.has("arrow"), "Fogueiras limpas e flecha presentes no atlas")
	for npc_k: String in ["healer", "elder", "hunter_npc", "craftsman"]:
		check(world.art.textures.has(npc_k + "_portrait"), "Retrato dedicado de NPC presente: " + npc_k)
	world.hud.show_dialogue("healer", "Pajé Raoni · Teste RPG")
	check(world.hud.dialogue.visible and world.hud.portrait.texture == world.hud.art.textures["healer_portrait"] and "Curandeiro" in world.hud.speaker_role.text, "Diálogo estilo RPG exibe retrato e papel do Pajé")
	world.hud.close_dialogue()

	# Verificar corrida completa dos 4 personagens (criança e adulto), arco e pesca contínua
	var run_probe = ActorScript.new()
	run_probe.setup(world.art)
	for ap_run in [0, 1, 2, 3]:
		for ls_run in [0, 2]:
			run_probe.appearance = ap_run
			run_probe.life_stage = ls_run
			var seen_run := false
			for _rs in range(4):
				run_probe.pose(Vector2(240, 0), 0.12, "")
				if "_run" in run_probe.facing_key: seen_run = true
			check(seen_run and run_probe.facing_key.begins_with("surv%d_" % ap_run), "Corrida com passada ativa para sobrevivente %d fase %d (%s)" % [ap_run, ls_run, run_probe.facing_key])
			run_probe.activity = "hunt"
			run_probe.action_duration = 0.5
			run_probe.action_time = 0.35
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_bow" in run_probe.facing_key, "Animação de arco e flecha nativa para sobrevivente %d fase %d (%s)" % [ap_run, ls_run, run_probe.facing_key])
			run_probe.action_time = 0.0
			run_probe.activity = ""
			run_probe.fishing_active = true
			run_probe.fishing_biting = false
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_fish2" in run_probe.facing_key, "Pesca mantém personagem segurando vara (%s)" % run_probe.facing_key)
			run_probe.fishing_biting = true
			run_probe.pose(Vector2.ZERO, 0.016, "")
			check("_fish3" in run_probe.facing_key, "Fisgada muda vara para posição de puxar (%s)" % run_probe.facing_key)
			run_probe.fishing_active = false
			run_probe.fishing_biting = false
	run_probe.free()

	# Verificar alinhamento da porta da cabana e troca rápida de personagem em jogo
	check(absf((Layout.SITES.home[0].x + float(world.land.doorways.home)) - Layout.HOME_PORCH.x) <= 2.0, "Entrada da cabana alinhada exatamente com os degraus/porta")
	check(not world.land.visuals["campfire"].has_node("Shadow"), "Fogueira sem sombra circular genérica em volta")
	world.hud.toggle_avatar_picker()
	check(world.hud.avatar_picker.visible, "Seletor rápido de personagem abre em jogo sem voltar ao menu")
	world.hud.picker_cards[2].pressed.emit()
	check(not world.hud.avatar_picker.visible and world.actors[1].appearance == 2 and int(world.farm.state.avatar) == 2, "Troca de personagem em jogo atualiza sobrevivente imediatamente")

	# 7. Remoção das estações legadas, Forno de barro (Argila), Cuia d'água e hidratação no riacho/lago
	for legacy_k: String in ["storage", "wash", "grater", "press", "sieve", "compost"]:
		check(not Layout.SITES.has(legacy_k) and not Survival.BUILD_COSTS.has(legacy_k), "Estação legada removida do cenário e construções: " + legacy_k)
	check(Layout.SITES.has("oven") and Survival.BUILD_COSTS.has("oven"), "Forno de barro mantido no cenário e construções")
	check(Survival.TOOL_ICONS[1] == "water_gourd" and world.art.textures.has("water_gourd"), "Ferramenta de água usa ícone próprio da cuia amazônica (sem regador)")

	var cook := Survival.new()
	cook.act(1, "forest_book")
	cook.state.shelter_stage = 2
	cook.hands[1] = "Mandioca"
	check(cook.act(1, "oven").is_empty(), "Impede usar Forno de barro antes de construí-lo com argila")
	for _clay in range(2):
		cook.hands[1] = "Argila"
		cook.act(1, "oven")
	check(cook.station_built("oven"), "Forno de barro construído fisicamente com 2× Argila")
	cook.hands[1] = "Mandioca"
	check(not cook.act(1, "oven").is_empty(), "Assar Mandioca no Forno de barro para obter Farinha d'água")
	cook.tick(5.0)
	check(not cook.act(1, "oven").is_empty() and cook.hands[1] == "Farinha d'água", "Farinha d'água pronta direto no Forno de barro")
	cook.act(1, "mix")
	cook.hands[1] = "Açaí"
	cook.act(1, "mix")
	check(cook.hands[1] == "Tigela de açaí", "Misturar Farinha d'água + Açaí na cuia")
	cook.hands[1] = "Mandioca"
	check(not cook.act(1, "stove").is_empty(), "Ferver Tucupi no fogão de barro")
	cook.tick(6.0)
	cook.act(1, "stove")
	check(cook.hands[1] == "Tucupi fervido", "Tucupi fervido pronto")
	cook.act(1, "mix")
	cook.hands[1] = "Jambu"
	cook.act(1, "mix")
	check(cook.hands[1] == "Base de tacacá", "Misturar Tucupi + Jambu na cuia")
	cook.act(1, "oven")
	cook.tick(7.0)
	cook.act(1, "oven")
	check(cook.hands[1] == "Tacacá", "Tacacá amazônico pronto no Forno de barro")

	# Hidratação no riacho (com mãos livres), no lago (pier com Cabaça) e consumo da Cabaça
	var sip := Survival.new()
	var sv := sip.ensure_peer(1)
	sv.stamina = 20.0
	sv.hp = 60.0
	check("água fresca" in sip.act(1, "stream_water", 0) and float(sv.stamina) > 40.0 and float(sv.hp) > 65.0, "Beber água fresca direto no riacho com mãos livres restaura vigor e saúde")
	sip.unlock_tool(1)
	sip.state.water = 0
	check("abastecida" in sip.act(1, "pier", 1) and int(sip.state.water) == sip.water_capacity(), "Pegar água no lago (trapiche) abastece a Cabaça d'água")
	sv.stamina = 18.0
	check("cabaça" in sip.drink_from_gourd(1) and int(sip.state.water) == sip.water_capacity() - 1 and float(sv.stamina) > 40.0, "Beber da Cabaça d'água consome dose e restaura vigor")

	# 8. Fauna Animada (Onça 4 quadros), Fuga na Infância e Caça após construir o Arco
	check(world.wildlife.entities.size() >= 8, "Fauna amazônica instanciada no mundo")
	var jaguar_idx := -1
	var prey_idx := -1
	for i in range(world.wildlife.entities.size()):
		if world.wildlife.entities[i].species == "Onça-pintada": jaguar_idx = i
		if world.wildlife.entities[i].species == "Cutia": prey_idx = i
	check(jaguar_idx >= 0 and prey_idx >= 0, "Onça-pintada e Cutia presentes na floresta")

	# Verificar transição real de quadros de caminhada da onça-pintada (onca_0..onca_3)
	var seen_jaguar_frames := {}
	world.actors[1].position = Vector2(1320, 1520)
	for step_i in range(18):
		world.farm.tick(0.12)
		world.wildlife.tick(0.12, world.farm, world.actors, world.land.anchors, Callable(world.land, "inside_building"))
		seen_jaguar_frames[world.wildlife.entities[jaguar_idx].frame_key] = true
	check(seen_jaguar_frames.size() >= 3, "Onça-pintada alterna quadros reais de caminhada ao se mover")

	var child_surv := Survival.new()
	child_surv.unlock_tool(4) # Após construir o arco na fase Criança
	var j_pos: Vector2 = world.wildlife.entities[jaguar_idx].pos
	var child_shot: Dictionary = world.wildlife.shoot_arrow(1, j_pos - Vector2(60, 0), Vector2.RIGHT, child_surv)
	check(bool(child_shot.hit) and "forte demais para uma criança" in str(child_shot.message), "Criança mesmo com arco não abate onça de frente — precisa fugir para a fogueira")
	var p_pos: Vector2 = world.wildlife.entities[prey_idx].pos
	var hunt_shot: Dictionary = world.wildlife.shoot_arrow(1, p_pos - Vector2(50, 0), Vector2.RIGHT, child_surv)
	check(bool(hunt_shot.get("killed", false)) and child_surv.hands.get(1, "") == "Carne de caça" and int(child_surv.state.hunt_xp) > 0, "Caça com arco construído obtém Carne de caça e evolui XP de caça")

	# 9. Pesca no Igarapé (exige Vara construída) e Coleta de Biodiversidade
	var angler := Survival.new()
	check(angler.act(1, "pier", 3).is_empty(), "Impede pescar antes de construir a Vara de pesca")
	angler.unlock_tool(3)
	check(angler.act(1, "pier", 0).is_empty() and not angler.act(1, "pier", 3).is_empty(), "Pesca no igarapé exige Vara de pesca equipada")
	angler.tick(5.0)
	check(not angler.act(1, "pier", 3).is_empty() and angler.hands[1] in Survival.FISH_SPECIES, "Peixe amazônico capturado no igarapé")
	for grove_k in ["acaizal", "castanhal", "cupuacuzal", "guaranazal"]:
		angler.hands[1] = ""
		check(not angler.act(1, grove_k).is_empty(), "Coleta nativa em " + grove_k)

	# 10. Acessibilidade de todas as âncoras no mapa, Ícones e Salvamento Atômico v14
	for k: String in world.land.anchors:
		var origin: Vector2 = Layout.HOME_ENTRY if k in Layout.HOME_INDOOR else Layout.SPAWN
		var route: PackedVector2Array = world.paths.route(origin, world.land.anchors[k])
		check(not route.is_empty() and route[-1].distance_to(world.land.anchors[k]) < 68.0, "Rota acessível até " + k)

	for item_name: String in Survival.ICON:
		var icon_k: String = Survival.ICON[item_name]
		check(world.art.textures.has(icon_k) and world.art.textures[icon_k].get_width() > 0, "Ícone válido para " + item_name)

	s.hands[1] = "Tacacá"
	s.state.special_hands[1] = true
	check(Save.write(s), "Gravação atômica de floresta.save (v14)")
	var recovered := Save.recover(Survival.new().state)
	check(int(recovered.shelter_stage) == 3 and recovered.storage.has("Tacacá") and int(recovered.special_storage.get("Tacacá", 0)) == 1, "Recuperação preserva abrigo, ferramentas, itens e qualidade ★")
	check(Save.write(s), "Rotação de backup .bak")
	var corrupt := FileAccess.open(Save.slot_path(), FileAccess.WRITE)
	corrupt.store_var({"version": 0})
	corrupt.close()
	check(int(Save.recover(Survival.new().state).shelter_stage) == 3, "Recuperação automática pelo .bak após corrupção")

	# 11. Fome mais lenta (~0,12/s) e desmaio real ao zerar fome + vida
	var hunger_test := Survival.new()
	hunger_test.tick(10.0)
	var hv := hunger_test.ensure_peer(1)
	check(absf(float(hv.hunger) - 98.8) < 0.05, "Fome da criança cai a ~0,12/s (~14 min de 100 a 0)")
	hv.hunger = 0.0
	hv.hp = 1.5
	hunger_test.hands[1] = "Açaí"
	var f_evs: Array = hunger_test.tick(2.0)
	check(f_evs.size() == 1 and "fome" in str(f_evs[0].message) and hunger_test.hands.get(1, "") == "", "Fome zerada provoca desmaio ao amanhecer e perde item da mão")

	# 12. Roteiro jogado dos primeiros 15 minutos (Passos 1-12) + Onça respeitando luz da fogueira
	var rt := preload("res://scenes/village.tscn").instantiate()
	root.add_child(rt)
	await physics_frame
	rt.update_goal(1)
	check("Livro da Floresta" in rt.hud.destination.text, "Roteiro Passo 1: objetivo inicial aponta para a casa/Livro")
	check(not rt.farm.act(1, "forest_book").is_empty(), "Roteiro Passo 2: pega o Livro da Floresta")
	rt.update_goal(1)
	check("Açaí" in rt.hud.destination.text and "[R]" in rt.hud.destination.text, "Roteiro Passo 3a: orienta colher Açaí e ensinar tecla [R]")
	check(not rt.farm.act(1, "acaizal").is_empty() and rt.farm.hands[1] == "Açaí", "Roteiro Passo 3b: colhe Açaí")
	rt.update_goal(1)
	check("[R]" in rt.hud.destination.text, "Roteiro Passo 3c: destaca [R] para comer com Açaí na mão")
	check(not rt.farm.consume_hand(1).is_empty(), "Roteiro Passo 3d: come Açaí com [R]")
	rt.update_goal(1)
	check("fogueira" in rt.hud.destination.text.to_lower(), "Roteiro Passo 4-5: orienta construir fogueira")
	rt.farm.act(1, "wood_clareira")
	check("construída" in rt.farm.act(1, "campfire"), "Roteiro Passo 5: constrói fogueira")
	rt.farm.hands[1] = "Lenha"
	check("acesa" in rt.farm.act(1, "campfire"), "Roteiro Passo 6: acende fogueira")
	rt.update_goal(1)
	check("Castanha" in rt.hud.destination.text, "Roteiro Passo 7a: orienta primeira receita (Castanha torrada)")
	rt.farm.act(1, "castanhal")
	check("Assando" in rt.farm.act(1, "campfire"), "Roteiro Passo 7b: coloca castanha na fogueira")
	rt.farm.tick(4.0)
	check("Castanha torrada" in rt.farm.act(1, "campfire"), "Roteiro Passo 7c: retira Castanha torrada")
	rt.farm.consume_hand(1)
	rt.update_goal(1)
	check("Cabaça" in rt.hud.destination.text, "Roteiro Passo 8a: orienta construir primeira ferramenta (Cabaça d'água)")
	rt.farm.hands[1] = "Material de abrigo"
	check("Cabaça" in rt.farm.act(1, "craft_bench") and rt.farm.has_tool(1), "Roteiro Passo 8b: constrói Cabaça d'água")
	# Passo 9-10: Noite e onça respeitando a luz da fogueira
	rt.farm.state.time = Weather.time_at(0, 1140) # 19:00
	rt.farm.state.campfires["campfire"].fuel = 120.0
	rt.farm.state.campfires["campfire"].lit = true
	rt.actors[1].position = rt.land.anchors["campfire"] + Vector2(24, 0)
	for ent: Dictionary in rt.wildlife.entities:
		if ent.species == "Onça-pintada":
			ent.pos = rt.land.anchors["campfire"] + Vector2(110, 0)
	var night_hp := float(rt.farm.ensure_peer(1).hp)
	for _st in range(8):
		rt.wildlife.tick(0.15, rt.farm, rt.actors, rt.land.anchors, Callable(rt.land, "inside_building"))
	check(is_equal_approx(float(rt.farm.ensure_peer(1).hp), night_hp), "Roteiro Passo 10: onça-pintada respeita a luz da fogueira acesa e não morde")
	rt.update_goal(1)
	check("dormir" in rt.hud.destination.text.to_lower(), "Roteiro Passo 11a: noite orienta dormir na cama do abrigo")
	check("Bom dia" in rt.farm.act(1, "bed") and rt.farm.life_stage() == 0, "Roteiro Passo 11b: dorme até Dia 2 mantendo o mesmo personagem Criança")
	rt.update_goal(1)
	check("Abrigo Coberto" in rt.hud.destination.text, "Roteiro Passo 12a: Dia 2 orienta cobrir o telhado (Abrigo Coberto)")
	for _m in range(2):
		rt.farm.hands[1] = "Material de abrigo"
		rt.farm.act(1, "shelter_work")
	check(int(rt.farm.state.shelter_stage) == 1, "Roteiro Passo 12b: abrigo evolui para Abrigo Coberto — fim do trecho inicial")
	rt.queue_free()

	# 13. Inventário Empilhável (Mochila da Floresta 12 espaços × 12) + Carrossel acima da cabeça
	var bag := Survival.new()
	check(not bag.act(1, "wood_clareira").is_empty(), "Mochila: coleta 1ª lenha")
	check(not bag.act(1, "wood_norte").is_empty(), "Mochila: coleta 2ª lenha sem precisar esvaziar a mão")
	check(not bag.act(1, "acaizal").is_empty(), "Mochila: coleta Açaí mesmo já carregando Lenha")
	check(not bag.act(1, "herb_copaiba_1").is_empty(), "Mochila: coleta Copaíba na mesma viagem")
	check(bag.inventory_count(1, "Lenha") == 2 and bag.inventory_count(1, "Açaí") == 1 and bag.inventory_count(1, "Copaíba") == 1, "Mochila empilha 2× Lenha + Açaí + Copaíba simultaneamente")
	var centries: Array[Dictionary] = bag.carousel_entries(1)
	check(centries.size() == 4, "Carrossel acima da cabeça reúne ferramenta inicial + 3 pilhas da mochila")
	bag.swap_inventory_slots(1, 0, 5)
	check(str(bag.ensure_inventory(1)[5].item) == "Lenha" and int(bag.ensure_inventory(1)[5].count) == 2, "Trocar/mover pilha de espaço na mochila")
	bag.sort_inventory(1)
	check(int(bag.ensure_inventory(1)[0].count) > 0 and int(bag.ensure_inventory(1)[1].count) > 0 and int(bag.ensure_inventory(1)[2].count) > 0, "Organizar (agrupar) compacta itens no início da mochila")
	check("comeu açaí" in bag.consume_hand(1).to_lower() and bag.inventory_count(1, "Açaí") == 0, "Tecla [R] consome alimento da mochila mesmo com outro item ativo")
	check("Descartou" in bag.drop_inventory_slot(1, 1) or "Descartou" in bag.drop_inventory_slot(1, 0), "Descartar 1 unidade da mochila funciona")
	check(Save.write(bag), "Gravação atômica v14 preserva mochila empilhável")
	var rec_bag := Survival.new()
	rec_bag.state = Save.recover(rec_bag.state)
	check(rec_bag.inventory_count(1) == bag.inventory_count(1), "Recuperação de save v14 restaura itens da mochila")

	# 14. Bananeiras colhíveis (Banana-da-terra + assada), Argila no igarapé -> Forno de barro e Cartão de Memória PS1 (3 slots)
	var nat := Survival.new()
	nat.act(1, "forest_book")
	check(not nat.act(1, "bananal").is_empty() and nat.inventory_count(1, "Banana-da-terra") == 1, "Bananeiras da mata permitem colher Banana-da-terra")
	nat.hands[1] = "Lenha"
	nat.act(1, "campfire")
	nat.hands[1] = "Lenha"
	nat.act(1, "campfire")
	nat.select_inventory_slot(1, 0)
	check("Assando" in nat.act(1, "campfire"), "Assar Banana-da-terra na fogueira simples")
	nat.tick(4.0)
	check("Banana assada" in nat.act(1, "campfire"), "Retirar Banana assada pronta da fogueira")
	check(not nat.act(1, "clay_igarape_1").is_empty() and nat.inventory_count(1, "Argila") == 1, "Colher Argila na margem do igarapé")
	check(not nat.act(1, "clay_igarape_2").is_empty() and nat.inventory_count(1, "Argila") == 2, "Empilhar 2× Argila na mochila")
	nat.select_inventory_slot(1, nat.selected_slot_of(1))
	for si in range(Survival.INV_SLOTS):
		if str(nat.ensure_inventory(1)[si].item) == "Argila":
			nat.select_inventory_slot(1, si)
			break
	check("Construindo" in nat.act(1, "oven"), "Aplicar 1ª Argila no Forno de barro")
	check("Construído" in nat.act(1, "oven") and nat.station_built("oven"), "Construir Forno de barro com 2× Argila do igarapé")
	nat.state.avatar = 1
	nat.state.playtime = 325.0
	check(Save.write(nat, 1), "Gravar jornada no Slot 2 do Cartão de Memória")
	var sum2 := Save.slot_summary(1, Survival.new().state)
	check(bool(sum2.exists) and int(sum2.avatar) == 1 and int(sum2.playtime) >= 325, "Resumo do Slot 2 exibe personagem (Tainá) e tempo de jogo")
	Save.erase_save(1)
	check(not Save.has_save(1), "Apagar Slot 2 limpa o registro do Cartão de Memória")

	# 15. Interação real com o Pajé Raoni (abre diálogo RPG ao curar/entregar erva, oculta dica inferior e vira NPC)
	world.actors[1].position = world.land.anchors["healer"] + Vector2(-46, 12)
	world.farm.apply_hazard_hit(1, "Jararaca")
	world.farm.hands[1] = "Copaíba"
	world.hud.close_dialogue()
	check(world.perform(1, "healer", 0) and not world.farm.is_poisoned(1), "Executar interação real com o Pajé Raoni cura veneno")
	world.hud.refresh(world.farm, 1, "healer", "E")
	check(world.hud.dialogue.visible and world.hud.portrait.texture == world.hud.art.textures["healer_portrait"] and not world.hud.hint.visible, "Cura do Pajé abre diálogo RPG com retrato e oculta dica inferior")
	check(world.land.residents["healer"].flip_h, "Pajé Raoni vira o rosto em direção ao jogador à esquerda")
	world.hud.close_dialogue()
	check(world.land.nearest(world.land.anchors["healer"] - Vector2(0, 42), true) == "healer", "Clique sobre o corpo/rosto do Pajé seleciona o NPC")

	# 16. Nova HUD de 4 barras vitais (Saúde, Vigor, Hidratação, Nutrição) e barra rápida inferior de 8 espaços
	check(world.hud.water_bar != null and world.hud.hotbar_slots.size() == 8, "HUD inicializa barra de hidratação e barra rápida de 8 espaços")
	for _add_i in range(4):
		world.farm.add_item(1, "Lenha", false, true)
	world.hud.refresh(world.farm, 1, "", "E")
	check(world.hud.hotbar_icons[5].visible and world.hud.hotbar_counts[5].text == "4", "Coletar itens atualiza ícone e contador no espaço rápido [6] da barra inferior")

	print("%d verificações amazônicas, %d falhas." % [checks, failures])
	await create_timer(0.25).timeout
	world.queue_free()
	await process_frame
	quit(1 if failures else 0)
