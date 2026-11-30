extends CanvasLayer

signal host_requested
signal join_requested(address: String)
signal leave_requested
signal settings_changed
signal chat_requested(message: String)
signal remap_requested
signal storage_take_requested(item_name: String)
signal manual_save_requested
signal new_game_requested
signal continue_game_requested
signal title_screen_requested
signal seed_picked(plot_key: String, crop_idx: int)
signal display_changed

const Survival = preload("res://systems/survival.gd")
const Weather = preload("res://systems/weather.gd")
const TOOL_NAMES := Survival.TOOL_NAMES
const TOOL_ICONS := Survival.TOOL_ICONS
const PORTRAITS := ["surv0_kid1", "surv1_kid1", "surv2_kid1", "surv3_kid1"]
const ADULT_PORTRAITS := ["surv0_adult1", "surv1_adult1", "surv2_adult1", "surv3_adult1"]
const NAMES := ["Aruã", "Tainá", "Cauê", "Iara"]
const SIZES := [Vector2i(960, 540), Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const SPEAKERS := {
	"healer": "Pajé Raoni",
	"elder": "Anciã Yara",
	"hunter_npc": "Caçador Cauã",
	"craftsman": "Artesão Iuri"
}

var art := preload("res://systems/art.gd").new()
const serif := preload("res://assets/lmromancaps10-regular.otf")
const reading_face := preload("res://assets/lmroman10-regular.otf")
const INK := Color("#2b241d")
const CREAM := Color("#efe0c4")

var base := Control.new()
var cover := Control.new()
var continue_btn: Button

var date_label: Label
var objective: Label
var hp_bar := ProgressBar.new()
var hunger_bar := ProgressBar.new()
var stamina_bar := ProgressBar.new()
var vitals_label: Label
var condition_label: Label
var destination: Label
var task_detail: Label

var carry_icon := TextureRect.new()
var carry: Label
var tool_icon := TextureRect.new()
var tool_label: Label
var news: Label
var hint: Label

var wheel_panel := Control.new()
var wheel_icons: Array[TextureRect] = []
var wheel_shadows: Array[TextureRect] = []
var wheel_motion: Tween
var wheel_actor: Node2D
var tool_id := 0
var seed_id := 0
var avatar := 0

var dialogue: PanelContainer
var portrait := TextureRect.new()
var speaker: Label
var speech: Label

var page: PanelContainer
var tabs := TabContainer.new()
var sections := TabContainer.new()
var spread_art := TextureRect.new()
var spread_caption: Label
var recipe_note: Label

var journey_summary: Label
var shelter_summary: Label
var compendium_list := VBoxContainer.new()

const RECIPES_PER_PAGE := 8
var catalog: Array[String] = []
var methods := {}
var recipe_filter := OptionButton.new()
var recipe_index: Array[String] = []
var current_recipe := 0
var dishes: Array[Button] = []
var page_text: Label
var back_page: Button
var next_page: Button

var address: LineEdit
var pin: LineEdit
var host_button: Button
var join_button: Button
var leave_button: Button
var info: Label
var chat_box := VBoxContainer.new()
var chat_lines: Label
var chat_entry: LineEdit

var cards: Array[Button] = []
var resolution := OptionButton.new()
var fullscreen := CheckButton.new()
var steady: CheckButton
var quiet: CheckButton
var levels: Dictionary = {}
var key_button: Button

var storage_page: PanelContainer
var storage_grid: GridContainer
var storage_empty_label: Label
var storage_count_label: Label

var seed_page: PanelContainer
var seed_grid: GridContainer
var seed_plot_key := ""
var message_until := 0

var sleep_curtain: ColorRect
var intro_layer: Control
var intro_title: Label
var intro_body: Label
var intro_next: Button
var intro_step := 0
const INTRO_SLIDES := [
	["Prólogo · I", "Sozinho na imensidão da Amazônia, você desperta em uma clareira silenciosa sob a copa das castanheiras.

O canto das aves e o murmúrio do igarapé anunciam o início da sua jornada."],
	["Prólogo · II", "Logo ao norte, tomada por cipós e raízes, surge uma antiga casa abandonada.

Lá dentro repousa o Livro da Floresta — cheio de saberes ancestrais sobre frutos, ervas medicinais e o domínio do fogo."],
	["Prólogo · III", "Você começa sem ferramentas prontas, apenas com as próprias mãos.

Colha frutos, acenda sua primeira fogueira antes do anoitecer, descanse na rede e reconstrua o abrigo passo a passo."]
]

func box(bg: Color, border: Color, margin: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(5)
	s.content_margin_left = margin
	s.content_margin_right = margin
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6
	s.shadow_color = Color(0.08, 0.08, 0.05, 0.25)
	s.shadow_size = 2
	return s

func label(parent: Control, value: String, size: int, ink: Color = INK, title: bool = false) -> Label:
	var l := Label.new()
	l.text = value
	l.add_theme_color_override("font_color", ink)
	l.add_theme_font_size_override("font_size", size)
	if title: l.add_theme_font_override("font", serif)
	parent.add_child(l)
	return l

func button(parent: Control, value: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.pressed.connect(callback)
	parent.add_child(b)
	return b

func parchment(pad_h: int = 18, pad_v: int = 11) -> StyleBoxTexture:
	var frame := StyleBoxTexture.new()
	frame.texture = preload("res://assets/binding.webp")
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		frame.set_texture_margin(side, 24)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		frame.set_content_margin(side, pad_h)
	for side in [SIDE_TOP, SIDE_BOTTOM]:
		frame.set_content_margin(side, pad_v)
	return frame

func panel(parent: Control, dark: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	if dark:
		p.add_theme_stylebox_override("panel", box(Color("#243625"), Color("#8e7a50"), 10))
	else:
		p.add_theme_stylebox_override("panel", parchment())
	parent.add_child(p)
	return p

func _style_bar(bar: ProgressBar, fill_col: Color) -> void:
	bar.custom_minimum_size = Vector2(96, 8)
	bar.max_value = 100
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", box(Color("#2a241b", 0.55), Color("#6d5a3e"), 0))
	bar.add_theme_stylebox_override("fill", box(fill_col, fill_col.lightened(0.2), 0))

func _ready() -> void:
	var theme := Theme.new()
	theme.default_font_size = 16
	theme.default_font = reading_face
	theme.set_font("font", "TabContainer", serif)
	theme.set_font("font", "Button", serif)
	var button_colors := {"normal": "#5a3d28", "hover": "#754f34", "pressed": "#2f5630"}
	for st: String in button_colors:
		theme.set_stylebox(st, "Button", box(Color(button_colors[st]), Color("#b8955d"), 10))
	var focus_frame := box(Color.TRANSPARENT, Color("#ffe39a"), 10)
	focus_frame.draw_center = false
	focus_frame.shadow_size = 0
	theme.set_stylebox("focus", "Button", focus_frame)
	base.theme = theme
	add_child(base)
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	build_wheel_feedback()

	# Top-left: Amazônia Almanac (Age, Season, Time, Weather)
	var almanac := panel(base)
	almanac.position = Vector2(16, 12)
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	almanac.add_child(top_row)
	label(top_row, "Roots of Time", 18, INK, true)
	date_label = label(top_row, "", 16, INK, true)
	objective = label(top_row, "", 14)

	# Below almanac: Survival Vitals & Goal Card
	var status_card := panel(base)
	status_card.position = Vector2(16, 68)
	var status_col := VBoxContainer.new()
	status_col.add_theme_constant_override("separation", 4)
	status_card.add_child(status_col)
	vitals_label = label(status_col, "", 14, Color("#5b331c"), true)
	var bars_row := HBoxContainer.new()
	bars_row.add_theme_constant_override("separation", 6)
	status_col.add_child(bars_row)
	_style_bar(hp_bar, Color("#b83b2b"))
	_style_bar(hunger_bar, Color("#c9822b"))
	_style_bar(stamina_bar, Color("#3f7a44"))
	bars_row.add_child(hp_bar)
	bars_row.add_child(hunger_bar)
	bars_row.add_child(stamina_bar)
	condition_label = label(status_col, "", 14, Color("#8c271e"), true)
	destination = label(status_col, "", 14, Color("#2f5630"))
	task_detail = label(status_col, "", 13)

	# Top-right: Forest Book button
	var tools := panel(base)
	tools.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tools.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tools.offset_right = -16
	tools.offset_top = 12
	var book_btn := button(tools, "Livro da Floresta · Esc", toggle)
	style_notebook_node(tools)
	book_btn.tooltip_text = "Abrir Livro da Floresta (Esc)"

	# Bottom-left: Basket + Equipped Tool + Eat shortcut
	var bottom_left := HBoxContainer.new()
	bottom_left.add_theme_constant_override("separation", 10)
	bottom_left.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	bottom_left.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom_left.offset_left = 16
	bottom_left.offset_bottom = -16
	base.add_child(bottom_left)

	var pouch := panel(bottom_left, true)
	var held_row := HBoxContainer.new()
	held_row.add_theme_constant_override("separation", 6)
	pouch.add_child(held_row)
	carry_icon.custom_minimum_size = Vector2(32, 28)
	carry_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	carry_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	held_row.add_child(carry_icon)
	carry = label(held_row, "", 15, CREAM)

	var tool_pill := panel(bottom_left, true)
	var tool_row := HBoxContainer.new()
	tool_row.add_theme_constant_override("separation", 6)
	tool_pill.add_child(tool_row)
	tool_icon.custom_minimum_size = Vector2(28, 28)
	tool_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tool_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tool_row.add_child(tool_icon)
	tool_label = label(tool_row, "", 15, CREAM)

	# Bottom-center contextual prompt
	var context := VBoxContainer.new()
	base.add_child(context)
	context.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	context.grow_horizontal = Control.GROW_DIRECTION_BOTH
	context.grow_vertical = Control.GROW_DIRECTION_BEGIN
	context.offset_bottom = -64
	news = label(context, "", 16, Color.WHITE)
	hint = label(context, "", 16, CREAM)
	hint.add_theme_stylebox_override("normal", box(Color("#243625"), Color("#b8955d"), 10))
	for l in [news, hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("#1e1a12"))
		l.add_theme_constant_override("outline_size", 5)

	build_dialogue()
	_build_forest_book()

	var update_hud_widgets := func() -> void:
		var modal := page.visible or storage_page.visible or seed_page.visible
		for widget in [almanac, status_card, tools, bottom_left, context]:
			widget.visible = not modal
	page.visibility_changed.connect(update_hud_widgets)
	storage_page.visibility_changed.connect(update_hud_widgets)
	seed_page.visibility_changed.connect(update_hud_widgets)

	_build_title_screen(theme)
	_build_intro_and_curtain(theme)

func _build_forest_book() -> void:
	page = panel(base)
	var binding := StyleBoxTexture.new()
	binding.texture = preload("res://assets/book.webp")
	for side in [SIDE_LEFT, SIDE_RIGHT]: binding.set_content_margin(side, 84)
	binding.set_content_margin(SIDE_TOP, 62)
	binding.set_content_margin(SIDE_BOTTOM, 58)
	page.add_theme_stylebox_override("panel", binding)
	page.custom_minimum_size = Vector2(1140, 560)
	page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	page.grow_vertical = Control.GROW_DIRECTION_BOTH

	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 72)
	page.add_child(spread)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 6)
	layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.custom_minimum_size.y = 420
	spread.add_child(layout)

	var illustration := VBoxContainer.new()
	illustration.alignment = BoxContainer.ALIGNMENT_CENTER
	illustration.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(illustration)
	spread_art.custom_minimum_size = Vector2(180, 160)
	spread_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	spread_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	illustration.add_child(spread_art)
	spread_caption = label(illustration, "Livro da Floresta", 24, INK, true)
	spread_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spread_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note = label(illustration, "", 16, INK)
	recipe_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	recipe_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	label(layout, "Livro da Floresta", 31, Color("#54311c"), true)
	var left_scroll := ScrollContainer.new()
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.custom_minimum_size = Vector2(440, 325)
	layout.add_child(left_scroll)
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.custom_minimum_size = Vector2(420, 290)
	left_scroll.add_child(tabs)

	var herb_tab := VBoxContainer.new()
	herb_tab.name = "Floresta"
	tabs.add_child(herb_tab)
	var cookbook := VBoxContainer.new()
	cookbook.name = "Receitas"
	tabs.add_child(cookbook)
	var shelter_tab := VBoxContainer.new()
	shelter_tab.name = "Jornada"
	tabs.add_child(shelter_tab)
	var session := VBoxContainer.new()
	session.name = "P2P Co-op"
	tabs.add_child(session)
	var options := VBoxContainer.new()
	options.name = "Opções"
	tabs.add_child(options)
	for tab in [herb_tab, cookbook, shelter_tab, session, options]:
		tab.add_theme_constant_override("separation", 6)
	tabs.add_theme_stylebox_override("panel", StyleBoxEmpty.new())

	tabs.tab_changed.connect(func(i: int) -> void:
		var arts := ["acai_bunch", "tacaca_bowl", "cabin_restored", "campfire_lit", "surv0_kid1"]
		var captions := ["Saberes da Amazônia", "Culinária e Curas", "Abrigo e Ciclo de Vida", "Sobrevivência P2P", "Opções"]
		spread_art.texture = art.textures[arts[clampi(i, 0, arts.size() - 1)]]
		spread_caption.text = captions[clampi(i, 0, captions.size() - 1)]
		recipe_note.visible = (i == 1)
		if i == 1: show_recipe(current_recipe)
		if i == 4: show_avatar(avatar))
	spread_art.texture = art.textures["acai_bunch"]

	# Tab 0: Floresta (Herbário & Fauna)
	label(herb_tab, "Herbário, Frutos e Fauna", 20, INK, true)
	label(herb_tab, "Cada espécie coletada ou avistada na Amazônia revela suas propriedades neste livro.", 15).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	herb_tab.add_child(compendium_list)

	# Tab 1: Receitas Amazônicas
	var index_header := HBoxContainer.new()
	cookbook.add_child(index_header)
	label(index_header, "Saberes:", 20, INK, true)
	index_header.add_child(recipe_filter)
	for category in ["Tudo", "Refeições", "Curas e Preparos"]:
		recipe_filter.add_item(category)
	var surv := Survival.new()
	var station_names := {
		"campfire": "Fogueira", "wash": "Tanque", "grater": "Ralador",
		"press": "Tipiti/Prensa", "sieve": "Peneira", "pan": "Chapa",
		"stove": "Fogão de barro", "oven": "Moquém/Forno"
	}
	catalog.assign(Survival.MEALS)
	for rem_k: String in Survival.REMEDIES:
		if not catalog.has(rem_k): catalog.append(rem_k)
	for st: String in surv.recipes:
		for ing: String in surv.recipes[st]:
			var prod: String = surv.recipes[st][ing][0]
			methods[prod] = [station_names[st], [ing]]
			if not catalog.has(prod): catalog.append(prod)
	for pair: String in Survival.BLENDS:
		var bprod: String = Survival.BLENDS[pair]
		methods[bprod] = ["Cuia de mistura", pair.split("|")]
		if not catalog.has(bprod): catalog.append(bprod)
	catalog.sort()
	recipe_index.assign(catalog)
	recipe_filter.item_selected.connect(func(category: int) -> void:
		recipe_index.clear()
		for rname in catalog:
			if category == 0 or (rname in Survival.MEALS) == (category == 1):
				recipe_index.append(rname)
		show_recipe(0))
	var plates := GridContainer.new()
	plates.columns = 2
	cookbook.add_child(plates)
	for i in range(RECIPES_PER_PAGE):
		var card := button(plates, "", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE) * RECIPES_PER_PAGE + i))
		card.custom_minimum_size = Vector2(174, 34)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		card.add_theme_constant_override("icon_max_width", 23)
		dishes.append(card)
	var pages := HBoxContainer.new()
	cookbook.add_child(pages)
	back_page = button(pages, "‹ Anterior", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE - 1) * RECIPES_PER_PAGE))
	page_text = label(pages, "", 16)
	next_page = button(pages, "Próxima ›", func() -> void: show_recipe((current_recipe / RECIPES_PER_PAGE + 1) * RECIPES_PER_PAGE))

	# Tab 2: Jornada (Ciclo de Vida, Abrigo e Controles)
	label(shelter_tab, "Crescimento e Abrigo", 20, INK, true)
	journey_summary = label(shelter_tab, "", 15)
	journey_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shelter_summary = label(shelter_tab, "", 15, Color("#4c321d"))
	shelter_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# Tab 3: Cooperativo P2P
	label(session, "Conexão Peer-to-Peer (até 4 pessoas)", 20, INK, true)
	var row := HBoxContainer.new()
	session.add_child(row)
	address = LineEdit.new()
	address.placeholder_text = "IP do par anfitrião"
	address.custom_minimum_size.x = 185
	row.add_child(address)
	host_button = button(row, "Hospedar P2P", func() -> void: host_requested.emit())
	join_button = button(row, "Conectar", func() -> void: join_requested.emit(address.text.strip_edges()))
	leave_button = button(row, "Desconectar", func() -> void: leave_requested.emit())
	pin = LineEdit.new()
	pin.placeholder_text = "Senha opcional da sessão"
	pin.secret = true
	pin.max_length = 48
	session.add_child(pin)
	info = label(session, "", 14)
	session.add_child(chat_box)
	chat_lines = label(chat_box, "", 14)
	chat_lines.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	chat_entry = LineEdit.new()
	chat_entry.placeholder_text = "Mensagem para o grupo · Enter"
	chat_entry.max_length = 120
	chat_box.add_child(chat_entry)
	chat_entry.text_submitted.connect(func(msg: String) -> void:
		chat_requested.emit(msg)
		chat_entry.clear())

	# Tab 4: Opções
	options.add_child(sections)
	sections.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var cast := section("Personagem")
	var screen := section("Tela")
	var audio := section("Som e controles")
	sections.tab_changed.connect(func(_i: int) -> void: show_avatar(avatar))
	label(cast, "Escolha seu sobrevivente", 20, INK, true)
	var choices := GridContainer.new()
	choices.columns = 2
	cast.add_child(choices)
	var group := ButtonGroup.new()
	for i in range(NAMES.size()):
		var cbtn := button(choices, NAMES[i], func() -> void: show_avatar(i); settings_changed.emit())
		cbtn.toggle_mode = true
		cbtn.button_group = group
		cbtn.custom_minimum_size = Vector2(174, 56)
		cbtn.expand_icon = true
		cbtn.icon = art.textures[PORTRAITS[i]]
		cbtn.add_theme_constant_override("icon_max_width", 24)
		cards.append(cbtn)
	label(screen, "Exibição", 20, INK, true)
	fullscreen.text = "Tela cheia"
	style_check(fullscreen)
	screen.add_child(fullscreen)
	fullscreen.toggled.connect(func(_on: bool) -> void: display_changed.emit())
	label(screen, "Resolução em janela", 16)
	screen.add_child(resolution)
	for dims: Vector2i in SIZES:
		resolution.add_item("%d × %d" % [dims.x, dims.y])
	resolution.item_selected.connect(func(_i: int) -> void: display_changed.emit())
	steady = CheckButton.new()
	steady.text = "Câmera sem suavização"
	quiet = CheckButton.new()
	quiet.text = "Silenciar o jogo"
	for chk in [steady, quiet]:
		style_check(chk)
		(audio if chk == quiet else screen).add_child(chk)
		chk.toggled.connect(func(_on: bool) -> void: settings_changed.emit())
	var volumes := GridContainer.new()
	volumes.columns = 2
	audio.add_child(volumes)
	for bus: String in ["Música", "Ambiente", "Efeitos"]:
		label(volumes, bus, 15)
		var vol := HSlider.new()
		vol.custom_minimum_size.x = 180
		vol.max_value = 1.0
		vol.step = 0.05
		vol.value = 0.8
		volumes.add_child(vol)
		levels[bus] = vol
		vol.value_changed.connect(func(_v: float) -> void: settings_changed.emit())
	key_button = button(audio, "Tecla de interação", func() -> void: remap_requested.emit())

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 6)
	layout.add_child(actions)
	button(actions, "Continuar", toggle)
	button(actions, "Salvar", func() -> void: manual_save_requested.emit())
	button(actions, "Nova jornada", func() -> void: new_game_requested.emit())
	button(actions, "Tela inicial", func() -> void: title_screen_requested.emit())
	button(actions, "Sair", exit_game)

	style_notebook()
	page.hide()
	build_storage(binding)
	build_seed_page(binding)

func _build_title_screen(theme: Theme) -> void:
	add_child(cover)
	cover.theme = theme
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scene := TextureRect.new()
	scene.texture = preload("res://assets/amazon_title.webp")
	scene.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scene.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	cover.add_child(scene)
	scene.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var menu_panel := PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", box(Color(0.11, 0.17, 0.11, 0.86), Color("#b8955d"), 22))
	menu_panel.position = Vector2(54, 92)
	menu_panel.custom_minimum_size = Vector2(356, 480)
	scene.add_child(menu_panel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	menu_panel.add_child(col)
	var t_lbl := label(col, "ROOTS OF TIME", 30, Color("#f6e4b8"), true)
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub_lbl := label(col, "Crônicas da Amazônia", 17, Color("#cfe3b5"), true)
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lore_lbl := label(col, "Uma criança na floresta, uma casa esquecida pelo tempo e um livro ancestral de receitas, ervas e vida.", 14, CREAM)
	lore_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lore_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var entries := [
		["Continuar jornada", func() -> void:
			var is_first := continue_btn != null and "Iniciar" in continue_btn.text
			continue_game_requested.emit()
			if is_first and "--test" not in OS.get_cmdline_user_args():
				show_intro()
			else:
				enter_village(-1)],
		["Nova jornada", func() -> void:
			new_game_requested.emit()
			if "--test" not in OS.get_cmdline_user_args():
				show_intro()
			else:
				enter_village(-1)],
		["Cooperativo P2P", func() -> void: enter_village(3)],
		["Personagem e Opções", func() -> void: sections.current_tab = 0; enter_village(4)],
		["Sair", exit_game]
	]
	for idx in range(entries.size()):
		var b := button(col, entries[idx][0], entries[idx][1])
		b.custom_minimum_size.y = 44
		b.add_theme_color_override("font_color", CREAM)
		if idx == 0:
			continue_btn = b

	cover.visible = "--test" not in OS.get_cmdline_user_args()
	base.visible = not cover.visible
	if cover.visible and continue_btn:
		continue_btn.grab_focus()

func _build_intro_and_curtain(theme: Theme) -> void:
	sleep_curtain = ColorRect.new()
	sleep_curtain.color = Color("#0c120d")
	sleep_curtain.modulate.a = 0.0
	sleep_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sleep_curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(sleep_curtain)

	intro_layer = Control.new()
	intro_layer.theme = theme
	intro_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.visible = false
	add_child(intro_layer)

	var bg := TextureRect.new()
	bg.texture = preload("res://assets/amazon_title.webp")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.add_child(bg)

	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.08, 0.05, 0.68)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_layer.add_child(shade)

	var card := panel(intro_layer)
	card.custom_minimum_size = Vector2(680, 310)
	card.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	card.add_child(col)
	intro_title = label(col, "Prólogo · I", 26, Color("#54311c"), true)
	intro_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_body = label(col, "", 18, INK)
	intro_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	intro_body.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	intro_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var skip_btn := button(row, "Pular", func() -> void: close_intro())
	skip_btn.custom_minimum_size = Vector2(130, 40)
	skip_btn.add_theme_color_override("font_color", CREAM)
	intro_next = button(row, "Continuar →", func() -> void: advance_intro())
	intro_next.custom_minimum_size = Vector2(210, 40)
	intro_next.add_theme_color_override("font_color", CREAM)

func show_intro() -> void:
	cover.hide()
	base.hide()
	intro_step = 0
	_render_intro_slide()
	intro_layer.show()
	intro_next.grab_focus()

func _render_intro_slide() -> void:
	var slide: Array = INTRO_SLIDES[clampi(intro_step, 0, INTRO_SLIDES.size() - 1)]
	intro_title.text = str(slide[0])
	intro_body.text = str(slide[1])
	intro_next.text = "Entrar na floresta" if intro_step >= INTRO_SLIDES.size() - 1 else "Continuar →"

func advance_intro() -> void:
	if not intro_layer or not intro_layer.visible: return
	if intro_step < INTRO_SLIDES.size() - 1:
		intro_step += 1
		_render_intro_slide()
	else:
		close_intro()

func close_intro() -> void:
	if intro_layer:
		intro_layer.hide()
	enter_village(-1)

func is_intro_open() -> bool:
	return intro_layer != null and intro_layer.visible

func fade_sleep(to_alpha: float, dur: float) -> Tween:
	var tw := create_tween()
	tw.tween_property(sleep_curtain, "modulate:a", to_alpha, dur)
	return tw

func show_title_screen(has_saved: bool = true) -> void:
	if intro_layer: intro_layer.hide()
	dialogue.hide()
	page.hide()
	storage_page.hide()
	seed_page.hide()
	wheel_panel.hide()
	base.hide()
	cover.show()
	if continue_btn:
		continue_btn.text = "Continuar jornada" if has_saved else "Iniciar na floresta"
		continue_btn.grab_focus()

func section(title: String) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.name = title
	column.add_theme_constant_override("separation", 8)
	sections.add_child(column)
	return column

func style_check(check: CheckButton) -> void:
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		check.add_theme_color_override(key, INK)

func show_avatar(index: int) -> void:
	avatar = clampi(index, 0, NAMES.size() - 1)
	for i in range(cards.size()):
		cards[i].set_pressed_no_signal(i == avatar)
	if tabs.current_tab == 4:
		spread_art.texture = art.textures[PORTRAITS[avatar]]
		spread_caption.text = NAMES[avatar]
		if sections.current_tab == 1:
			spread_art.texture = art.textures["cabin_restored"]
			spread_caption.text = "Exibição"
		elif sections.current_tab == 2:
			spread_art.texture = art.textures["campfire_lit"]
			spread_caption.text = "Som e controles"

func exit_game() -> void:
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	get_tree().quit()

func enter_village(tab: int) -> void:
	cover.hide()
	base.show()
	if tab >= 0:
		tabs.current_tab = tab
		page.show()

func toggle() -> void:
	dialogue.hide()
	page.visible = not page.visible
	if not page.visible:
		base.get_viewport().gui_release_focus()

func status(message: String) -> void:
	news.text = message
	message_until = Time.get_ticks_msec() + 3400

func _rebuild_compendium(discovered: Array) -> void:
	if compendium_list.get_meta("count", -1) == discovered.size():
		return
	compendium_list.set_meta("count", discovered.size())
	for c in compendium_list.get_children():
		compendium_list.remove_child(c)
		c.queue_free()
	for key: String in Survival.COMPENDIUM:
		var known := discovered.has(key)
		var entry_arr: Array = Survival.COMPENDIUM[key]
		var line := ("• %s (%s) — %s" % [key, entry_arr[0], entry_arr[1]]) if known else ("• ??? (%s) — Explore a mata para descobrir." % entry_arr[0])
		var l := label(compendium_list, line, 14, INK if known else Color("#6e614d"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func refresh(survival: RefCounted, me: int, target: String, key: String) -> void:
	var s: Dictionary = survival.state
	var v: Dictionary = survival.ensure_peer(me)
	var minutes := Weather.minute_of_day(s.time)
	var season := Weather.season_name(s.time)
	var sday := Weather.season_day(s.time)
	date_label.text = "%s · Dia %02d  ·  %02d:%02d" % [season, sday, (minutes / 60) % 24, minutes % 60]
	var clim := Weather.climate_kind(s.time)
	objective.text = "%s · %s · Abrigo: %s" % [clim, survival.life_stage_name(), Survival.SHELTER_STAGES[int(s.shelter_stage)]]

	var m_hp: int = survival.max_hp()
	var m_st: int = survival.max_stamina()
	hp_bar.max_value = m_hp
	hp_bar.value = float(v.hp)
	hunger_bar.max_value = 100
	hunger_bar.value = float(v.hunger)
	stamina_bar.max_value = m_st
	stamina_bar.value = float(v.stamina)
	vitals_label.text = "♥ %d/%d   Nutrição %d%%   ⚡ %d/%d" % [roundi(float(v.hp)), m_hp, roundi(float(v.hunger)), roundi(float(v.stamina)), m_st]

	var conds := PackedStringArray()
	if float(v.poison) > 0.0:
		conds.append("☠ VENENO (%ds) — tome chá antiveneno ou vá ao Pajé!" % ceili(float(v.poison)))
	if float(v.wound) > 0.0:
		conds.append("✚ Ferimento (%ds) — use copaíba ou descanse" % ceili(float(v.wound)))
	if float(v.hunger) < 22.0:
		conds.append("Fome intensa — asse ou prepare alimento!")
	condition_label.text = " · ".join(conds)
	condition_label.visible = not conds.is_empty()

	var item: String = survival.hands.get(me, "")
	var is_sp := bool(s.get("special_hands", {}).get(me, false))
	carry_icon.texture = art.textures.get(Survival.ICON.get(item, "tacaca_bowl") if item != "" else "basket")
	carry_icon.modulate = Color.WHITE if item != "" else Color(0.76, 0.72, 0.64, 0.72)
	var eat_tag := "  [R consumir]" if (Survival.MEAL_VALUES.has(item) or Survival.RAW_FOODS.has(item) or Survival.REMEDIES.has(item)) else ""
	carry.text = "Cesto · " + ((item + (" ★" if is_sp else "") + eat_tag) if item != "" else "vazio")

	if not survival.has_tool(tool_id):
		tool_id = 0
	tool_icon.texture = art.textures.get(TOOL_ICONS[clampi(tool_id, 0, TOOL_ICONS.size() - 1)])
	match tool_id:
		1: tool_label.text = "Cabaça · %d/%d" % [int(s.water), survival.water_capacity()]
		2: tool_label.text = "Mudas · %s [Q]" % Survival.CROPS[seed_id]
		3: tool_label.text = "Pesca · Nv.%d" % survival.fish_level()
		4: tool_label.text = "Arco · Caça Nv.%d [Clique]" % survival.hunt_level()
		_: tool_label.text = TOOL_NAMES[tool_id]

	hint.text = survival.prompt(me, target, tool_id, seed_id) if target != "" else ""
	var passive: bool = survival.hint_is_passive(me, target, tool_id)
	if not passive and not hint.text.is_empty():
		hint.text = "[%s]  %s" % [key, hint.text]
	var is_building_station: bool = Survival.BUILD_COSTS.has(target) and not survival.station_built(target)
	var applying_fertilizer := target.begins_with("plot") and item == "Adubo"
	var needed: int = -1 if is_building_station else survival.required_tool(target)
	if not passive and not applying_fertilizer and needed >= 0 and needed != tool_id and survival.has_tool(needed):
		hint.text = "[%d / Roda] Equipar %s · %s" % [needed + 1, TOOL_NAMES[needed], survival.prompt(me, target, tool_id, seed_id)]
	hint.visible = not hint.text.is_empty()

	task_detail.text = ""
	if s.jobs.has(target):
		var job: Dictionary = s.jobs[target]
		var left := maxi(0, ceili(float(job.ready) - float(s.time)))
		if survival.can_tend(target):
			task_detail.text = "%s · %s para qualidade Especial ★ (%d s)" % [job.product, "puxe agora" if target == "pier" else "vire/mexa agora", left]
		else:
			task_detail.text = ("%s · %d s" % [job.product, left]) if left > 0 else ("%s pronto para retirar" % job.product)
	task_detail.visible = task_detail.text != ""

	if Time.get_ticks_msec() > message_until:
		news.text = ""

	_rebuild_compendium(s.book)
	var tc_stage := int(s.get("tool_craft_stage", 0))
	var next_tool_txt := ("Próxima criação no Tronco: %s (%d/%d)" % [str(Survival.TOOL_CRAFT_STEPS[tc_stage].name), int(s.get("tool_craft_progress", 0)), int(Survival.TOOL_CRAFT_STEPS[tc_stage].cost)]) if tc_stage < Survival.TOOL_CRAFT_STEPS.size() else "Todas as ferramentas de sobrevivência construídas!"
	journey_summary.text = (
		"Fase atual: %s (Escala %.0f px)\n" % [survival.life_stage_name(), survival.life_scale()] +
		"Ferramentas construídas: %d / %d\n%s\n" % [s.get("unlocked_tools", [0]).size(), TOOL_NAMES.size(), next_tool_txt] +
		"Saberes registrados no Livro: %d / %d\n" % [s.book.size(), Survival.COMPENDIUM.size() + Survival.MEALS.size()] +
		"Habilidade de Caça: Nv. %d (XP %d)  ·  Pesca: Nv. %d (XP %d)" % [survival.hunt_level(), int(s.hunt_xp), survival.fish_level(), int(s.fish_xp)]
	)
	var sh_st := int(s.shelter_stage)
	var next_sh := ("Próxima etapa: %s (%d/%d materiais na bancada da casa)" % [Survival.SHELTER_STAGES[sh_st + 1], int(s.shelter_progress), Survival.SHELTER_COSTS[sh_st]]) if sh_st < Survival.SHELTER_COSTS.size() else "Morada Amazônica totalmente concluída!"
	var built_cnt := 0
	for bk: String in Survival.BUILD_COSTS:
		if survival.station_built(bk): built_cnt += 1
	shelter_summary.text = (
		"Estado do Abrigo: %s  ·  Estações construídas: %d / %d\n%s\n\n" % [Survival.SHELTER_STAGES[sh_st], built_cnt, Survival.BUILD_COSTS.size(), next_sh] +
		"Controles:\nWASD / Setas · Andar    Shift · Correr / Fugir\n" +
		"1–5 ou Roda · Equipar ferramentas construídas (5 = Arco indígena)\n" +
		"E / F · Construir, coletar e interagir    R · Consumir do cesto"
	)

func net_status(message: String, in_session: bool) -> void:
	pin.visible = not in_session
	chat_box.visible = in_session
	if not in_session: chat_lines.text = ""
	info.text = message
	host_button.visible = not in_session
	join_button.visible = not in_session
	address.visible = not in_session
	leave_button.visible = in_session

func equip_tool(index: int) -> void:
	tool_id = posmod(index, TOOL_NAMES.size())

func cycle_seed(direction: int) -> void:
	seed_id = posmod(seed_id + direction, Survival.CROPS.size())

func build_wheel_feedback() -> void:
	base.add_child(wheel_panel)
	wheel_panel.size = Vector2(148, 54)
	wheel_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in range(3):
		var shadow := TextureRect.new()
		shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shadow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shadow.size = Vector2.ONE * (46 if i == 1 else 30)
		shadow.modulate = Color(0.05, 0.04, 0.02, 0.72 if i == 1 else 0.45)
		wheel_panel.add_child(shadow)
		wheel_shadows.append(shadow)
		var icon := TextureRect.new()
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.size = Vector2.ONE * (46 if i == 1 else 30)
		icon.modulate = Color.WHITE if i == 1 else Color(1, 1, 1, 0.82)
		wheel_panel.add_child(icon)
		wheel_icons.append(icon)
	wheel_panel.hide()

func cycle_tool(direction: int, actor: Node2D, survival: RefCounted = null) -> void:
	if survival != null:
		var avail: Array[int] = []
		for ti in range(TOOL_NAMES.size()):
			if survival.has_tool(ti):
				avail.append(ti)
		if avail.size() <= 1:
			equip_tool(0)
			status("Construa ferramentas no Tronco de Criação junto ao abrigo!")
			return
		var cur_pos := avail.find(tool_id)
		if cur_pos < 0: cur_pos = 0
		equip_tool(avail[posmod(cur_pos + direction, avail.size())])
	else:
		equip_tool(posmod(tool_id + direction, TOOL_NAMES.size()))
	show_tool_wheel(direction, actor, survival)

func show_tool_wheel(direction: int, actor: Node2D, survival: RefCounted = null) -> void:
	wheel_actor = actor
	if wheel_motion: wheel_motion.kill()
	wheel_panel.modulate.a = 1.0
	wheel_panel.show()
	update_wheel_position()
	wheel_motion = create_tween().set_parallel(true)
	for i in range(wheel_icons.size()):
		var slot_tool := posmod(tool_id + i - 1, TOOL_NAMES.size())
		var tex: Texture2D = art.textures[TOOL_ICONS[slot_tool]]
		var unlocked_slot: bool = true if survival == null else bool(survival.has_tool(slot_tool))
		var icon := wheel_icons[i]
		var shadow := wheel_shadows[i]
		icon.texture = tex
		shadow.texture = tex
		icon.modulate = (Color.WHITE if i == 1 else Color(1, 1, 1, 0.82)) if unlocked_slot else Color(0.22, 0.22, 0.20, 0.35)
		var slot := Vector2(74 + (i - 1) * 44, 27) - icon.size / 2.0
		icon.position = slot + Vector2(direction * 16, 0)
		shadow.position = icon.position + Vector2(2, 2.5)
		wheel_motion.tween_property(icon, "position", slot, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		wheel_motion.tween_property(shadow, "position", slot + Vector2(2, 2.5), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	wheel_motion.chain().tween_interval(0.75)
	wheel_motion.chain().tween_property(wheel_panel, "modulate:a", 0.0, 0.18)
	wheel_motion.chain().tween_callback(wheel_panel.hide)

func _process(_delta: float) -> void:
	if wheel_panel.visible:
		update_wheel_position()

func update_wheel_position() -> void:
	if not is_instance_valid(wheel_actor) or page.visible or dialogue.visible or cover.visible or storage_page.visible or seed_page.visible:
		wheel_panel.hide()
		return
	var head := wheel_actor.get_global_transform_with_canvas() * Vector2(0, -86)
	wheel_panel.position = head - Vector2(wheel_panel.size.x / 2.0, wheel_panel.size.y + 4.0)

func build_seed_page(binding: StyleBoxTexture) -> void:
	seed_page = panel(base)
	seed_page.add_theme_stylebox_override("panel", binding)
	seed_page.custom_minimum_size = Vector2(1140, 560)
	seed_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	seed_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	seed_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 72)
	seed_page.add_child(spread)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)
	label(left, "Roçado Amazônico", 32, Color("#54311c"), true)
	label(left, "Escolha qual muda nativa plantar no roçado ao lado do abrigo. Regue com a cabaça d'água do igarapé ou aguarde a chuva da Cheia.", 16).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(left, "Voltar à floresta   [Esc]", close_seeds)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)
	label(right, "Mudas e Raízes", 24, Color("#54311c"), true)
	seed_grid = GridContainer.new()
	seed_grid.columns = 1
	seed_grid.add_theme_constant_override("v_separation", 8)
	right.add_child(seed_grid)
	style_notebook_node(seed_page)
	seed_page.hide()

func open_seeds(survival: RefCounted, plot_key: String) -> void:
	dialogue.hide()
	seed_plot_key = plot_key
	for child in seed_grid.get_children():
		seed_grid.remove_child(child)
		child.queue_free()
	for i in range(Survival.CROPS.size()):
		var crop_name: String = Survival.CROPS[i]
		var season_ok: bool = survival.crop_season_ok(i)
		var tag := "%s  ·  %d s%s" % [crop_name, int(Survival.GROW[i]), "" if season_ok else " (apenas na Vazante)"]
		var card := button(seed_grid, tag, func() -> void:
			seed_id = i
			var chosen_plot := seed_plot_key
			close_seeds()
			seed_picked.emit(chosen_plot, i))
		card.custom_minimum_size = Vector2(280, 42)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		card.icon = art.textures.get(Survival.ICON.get(crop_name, "roots"))
		card.add_theme_constant_override("icon_max_width", 28)
	style_notebook_node(seed_grid)
	seed_page.show()

func close_seeds() -> void:
	seed_page.hide()
	base.get_viewport().gui_release_focus()

func build_storage(binding: StyleBoxTexture) -> void:
	storage_page = panel(base)
	storage_page.add_theme_stylebox_override("panel", binding)
	storage_page.custom_minimum_size = Vector2(1140, 560)
	storage_page.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	storage_page.grow_horizontal = Control.GROW_DIRECTION_BOTH
	storage_page.grow_vertical = Control.GROW_DIRECTION_BOTH
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 72)
	storage_page.add_child(spread)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(left)
	label(left, "Cesto-Baú do Abrigo", 32, Color("#54311c"), true)
	label(left, "Guarde lenha, ervas medicinais, frutos e alimentos preparados para o grupo sobreviver às chuvas e noites na mata.", 16).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	storage_count_label = label(left, "", 16)
	button(left, "Voltar à floresta   [Esc]", close_storage)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	book_leaf(spread).add_child(right)
	label(right, "Recursos guardados", 24, Color("#54311c"), true)
	storage_empty_label = label(right, "O cesto-baú está vazio.", 16)
	storage_grid = GridContainer.new()
	storage_grid.columns = 2
	storage_grid.add_theme_constant_override("h_separation", 10)
	storage_grid.add_theme_constant_override("v_separation", 6)
	right.add_child(storage_grid)
	style_notebook_node(storage_page)
	storage_page.hide()

func open_storage(survival: RefCounted, me: int) -> void:
	dialogue.hide()
	refresh_storage(survival, me)
	storage_page.show()

func close_storage() -> void:
	storage_page.hide()
	base.get_viewport().gui_release_focus()

func refresh_storage(survival: RefCounted, me: int) -> void:
	var item: String = survival.hands.get(me, "")
	storage_count_label.text = "Total guardado: %d itens" % survival.state.storage.size()
	for child in storage_grid.get_children():
		storage_grid.remove_child(child)
		child.queue_free()
	var counts := {}
	var order: Array[String] = []
	for entry: String in survival.state.storage:
		if not counts.has(entry):
			counts[entry] = 0
			order.append(entry)
		counts[entry] = int(counts[entry]) + 1
	storage_empty_label.visible = order.is_empty()
	var special_map: Dictionary = survival.state.get("special_storage", {})
	for entry: String in order:
		var sp_cnt := int(special_map.get(entry, 0))
		var lbl := "%s  ×%d%s" % [entry, int(counts[entry]), (" (%d★)" % sp_cnt) if sp_cnt > 0 else ""]
		var card := button(storage_grid, lbl, func() -> void:
			storage_take_requested.emit(entry)
			close_storage())
		card.custom_minimum_size = Vector2(182, 36)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.expand_icon = true
		card.icon = art.textures.get(Survival.ICON.get(entry, "tacaca_bowl"))
		card.add_theme_constant_override("icon_max_width", 26)
		card.disabled = not item.is_empty()
	style_notebook_node(storage_grid)

func show_recipe(index: int) -> void:
	if recipe_index.is_empty(): return
	current_recipe = clampi(index, 0, recipe_index.size() - 1)
	var leaf := current_recipe / RECIPES_PER_PAGE
	for i in range(dishes.size()):
		var n := leaf * RECIPES_PER_PAGE + i
		dishes[i].visible = n < recipe_index.size()
		if dishes[i].visible:
			dishes[i].text = recipe_index[n]
			dishes[i].icon = art.textures.get(Survival.ICON.get(recipe_index[n], "tacaca_bowl"))
			dishes[i].add_theme_color_override("font_color", Color("#8a391b") if n == current_recipe else INK)
	page_text.text = "%d / %d" % [leaf + 1, ceili(recipe_index.size() / float(RECIPES_PER_PAGE))]
	back_page.disabled = leaf == 0
	next_page.disabled = (leaf + 1) * RECIPES_PER_PAGE >= recipe_index.size()
	var product := recipe_index[current_recipe]
	spread_art.texture = art.textures.get(Survival.ICON.get(product, "tacaca_bowl"))
	spread_caption.text = product
	recipe_note.text = "\n".join(recipe_steps(product))

func recipe_steps(product: String) -> PackedStringArray:
	var lines := PackedStringArray()
	if methods.has(product):
		var entry: Array = methods[product]
		for ingredient: String in entry[1]:
			lines.append_array(recipe_steps(ingredient))
		lines.append("%s · %s → %s" % [entry[0], " + ".join(entry[1]), product])
	if Survival.REMEDIES.has(product):
		lines.append("Uso medicinal: pressione [R] com o item no cesto.")
	elif Survival.MEAL_VALUES.has(product):
		var mv: Array = Survival.MEAL_VALUES[product]
		lines.append("Nutrição +%d · Vigor +%d · Saúde +%d" % [mv[0], mv[1], mv[2]])
	return lines

func style_notebook_node(container: Node) -> void:
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_RIGHT]: paper.set_content_margin(side, 6)
	for side in [SIDE_TOP, SIDE_BOTTOM]: paper.set_content_margin(side, 5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#8a4a27")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		underline.set_content_margin(side, paper.get_content_margin(side))
	for entry in container.find_children("*", "Button", true, false):
		var link := entry as Button
		link.add_theme_font_override("font", face)
		for st in ["normal", "disabled"]: link.add_theme_stylebox_override(st, paper)
		for st in ["focus", "hover", "pressed", "hover_pressed"]: link.add_theme_stylebox_override(st, underline)
		for st in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			link.add_theme_color_override(st, INK)
		link.add_theme_color_override("font_disabled_color", Color("#716048"))

func style_notebook() -> void:
	style_notebook_node(page)
	var face := FontVariation.new()
	face.base_font = reading_face
	face.variation_embolden = 0.65
	var paper := StyleBoxEmpty.new()
	for side in [SIDE_LEFT, SIDE_RIGHT]: paper.set_content_margin(side, 6)
	for side in [SIDE_TOP, SIDE_BOTTOM]: paper.set_content_margin(side, 5)
	var underline := StyleBoxFlat.new()
	underline.draw_center = false
	underline.border_width_bottom = 2
	underline.border_color = Color("#8a4a27")
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		underline.set_content_margin(side, paper.get_content_margin(side))
	for group in [tabs, sections]:
		group.add_theme_font_override("font", face)
		for st in ["tab_selected", "tab_hovered", "tab_focus"]: group.add_theme_stylebox_override(st, underline)
		group.add_theme_stylebox_override("tab_unselected", paper)
		for st in ["font_selected_color", "font_unselected_color", "font_hovered_color"]:
			group.add_theme_color_override(st, INK)

func book_leaf(spread: HBoxContainer) -> ScrollContainer:
	var leaf := ScrollContainer.new()
	leaf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	leaf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	leaf.custom_minimum_size.y = 405
	spread.add_child(leaf)
	return leaf

func build_dialogue() -> void:
	dialogue = panel(base)
	dialogue.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dialogue.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dialogue.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dialogue.offset_right = -16
	dialogue.offset_bottom = -16
	dialogue.custom_minimum_size.x = 328
	var lines := VBoxContainer.new()
	dialogue.add_child(lines)
	var heading := HBoxContainer.new()
	lines.add_child(heading)
	portrait.custom_minimum_size = Vector2(42, 44)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	heading.add_child(portrait)
	speaker = label(heading, "", 18, Color("#73341d"), true)
	speaker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close := button(heading, "×", close_dialogue)
	close.tooltip_text = "Fechar conversa (Esc)"
	speech = label(lines, "", 15)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue.hide()

func close_dialogue() -> void:
	dialogue.hide()
	base.get_viewport().gui_release_focus()

func show_dialogue(key: String, message: String) -> void:
	if not SPEAKERS.has(key): return
	var sprite_map := {"healer": "healer", "elder": "cook", "hunter_npc": "gardener", "craftsman": "weaver"}
	var src_key: String = sprite_map.get(key, "healer")
	var original: AtlasTexture = art.textures[src_key]
	var head := AtlasTexture.new()
	head.atlas = original.atlas
	var h := original.region.size.y * 0.34
	head.region = Rect2(original.region.position, Vector2(original.region.size.x, h))
	head.filter_clip = true
	portrait.texture = head
	speaker.text = SPEAKERS[key]
	speech.text = message.substr(message.find(" · ") + 3) if " · " in message else message
	news.text = ""
	dialogue.show()
	dialogue.move_to_front()
