extends SceneTree

# Execute a 1920×1080 com --test. --fotos captura pontos fixos; --filme
# usa o relógio de simulação do Movie Maker. O benchmark mede tempo real.
const OUT := "res://reports/validacao/"
const NAMES := ["clareira", "interior", "mata_igarape", "aldeia", "varzea", "foz"]
const POINTS := [
	Vector2(468, 534), Vector2(4668, 714), Vector2(2104, 1285),
	Vector2(2335, 558), Vector2(7920, 715), Vector2(11005, 748)
]
const KEYS := [KEY_RIGHT, KEY_LEFT, KEY_DOWN, KEY_UP]
const SEGMENT := 10.0
const DURATION := 60.0
var world: Node
var actor: CharacterBody2D
var held := -1
var samples := PackedFloat32Array()
var cpus := PackedFloat32Array()
var gpus := PackedFloat32Array()
var segments := PackedByteArray()
var physics := PackedFloat32Array()
var max_vram := 0
var walking := PackedFloat32Array([0.0, 0.0, 0.0, 0.0, 0.0, 0.0])

func _initialize() -> void:
	call_deferred("run")

func move_key(key: int) -> void:
	if key == held:
		return
	for value in [held, key]:
		if value >= 0:
			var event := InputEventKey.new()
			event.keycode = value
			event.physical_keycode = value
			event.pressed = value == key
			Input.parse_input_event(event)
	held = key

func set_point(index: int) -> void:
	move_key(-1)
	actor.position = POINTS[index]
	world.camera.position = actor.position + Vector2(36, -145)
	world.camera.reset_smoothing()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	var isolated_profile := "--perfil" in args and OS.get_user_data_dir().begins_with("/tmp/")
	if ("--test" not in args and not isolated_profile) or DisplayServer.get_name() == "headless":
		printerr("O percurso exige janela gráfica e --test, ou --perfil com user:// isolado em /tmp.")
		quit(2)
		return
	var movie := "--filme" in args
	var photos := "--fotos" in args
	var film_frames := OS.get_environment("ROOTS_FILM_FRAMES")
	if movie and not film_frames.is_empty() and not DirAccess.dir_exists_absolute(film_frames):
		printerr("Diretório de quadros inexistente: ", film_frames)
		quit(2)
		return
	seed(48137)
	world = preload("res://scenes/village.tscn").instantiate()
	root.add_child(world)
	await create_timer(0.5).timeout
	root.mode = Window.MODE_FULLSCREEN
	root.borderless = true
	root.size = Vector2i(1920, 1080)
	world.start_new_game()
	world.hud.enter_village(-1)
	actor = world.actors[1]
	await create_timer(3.0).timeout
	var pixels := root.get_texture().get_image().get_size()
	if pixels != Vector2i(1920, 1080):
		printerr("Resolução inesperada: ", pixels)
		quit(2)
		return
	if photos:
		for i in NAMES.size():
			set_point(i)
			await create_timer(1.5).timeout
			await RenderingServer.frame_post_draw
			if root.get_texture().get_image().save_png(OUT + NAMES[i] + ".png") != OK:
				quit(2)
				return
		quit()
		return
	if not movie:
		RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	await RenderingServer.frame_post_draw
	var section := -1
	var elapsed := 0.0
	var frame := 0
	var start := Time.get_ticks_usec()
	var previous := start
	var previous_position := actor.position
	while elapsed < DURATION:
		var i := mini(floori(elapsed / SEGMENT), NAMES.size() - 1)
		if section != i:
			set_point(i)
			previous_position = actor.position
			section = i
		var phase := floori(fmod(elapsed, SEGMENT) / 1.25)
		move_key(KEYS[phase % KEYS.size()])
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		walking[i] += actor.position.distance_to(previous_position)
		previous_position = actor.position
		if movie:
			if not film_frames.is_empty():
				var result := root.get_texture().get_image().save_jpg(film_frames.path_join("%05d.jpg" % frame), 0.94)
				if result != OK:
					printerr("Falha ao gravar quadro ", frame)
					quit(2)
					return
			frame += 1
			elapsed = float(frame) / 60.0
		else:
			samples.append((now - previous) / 1000.0)
			segments.append(i)
			physics.append(1000.0 * Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
			cpus.append(RenderingServer.viewport_get_measured_render_time_cpu(root.get_viewport_rid()))
			gpus.append(RenderingServer.viewport_get_measured_render_time_gpu(root.get_viewport_rid()))
			max_vram = maxi(max_vram, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)))
			elapsed = (now - start) / 1000000.0
		previous = now
	move_key(-1)
	if not movie:
		report()
	world.queue_free()
	await process_frame
	await process_frame
	quit()

func report() -> void:
	var csv := FileAccess.open(OUT + "quadros.csv", FileAccess.WRITE)
	csv.store_line("quadro,local,intervalo_ms,render_cpu_ms,render_gpu_ms,physics_monitor_ms")
	for i in samples.size():
		csv.store_line("%d,%s,%.3f,%.3f,%.3f,%.3f" % [i + 1, NAMES[segments[i]], samples[i], cpus[i], gpus[i], physics[i]])
	csv.close()
	var total := 0.0
	var slow := 0
	for ms in samples:
		total += ms
		if ms > 25.0:
			slow += 1
	samples.sort()
	var mean := total / samples.size()
	var p99 := samples[ceili(samples.size() * 0.99) - 1]
	var worst := samples[-1]
	var stats := {
		"distancias_px": Array(walking), "autosalvamento": not world.test_mode, "amostras": samples.size(), "segundos": total / 1000.0,
		"media_ms": mean, "p99_ms": p99, "max_ms": worst, "fps": 1000.0 / mean,
		"quadros_acima_25_ms": slow, "aprovado": mean <= 16.67 and p99 <= 16.67 and slow == 0,
		"vram_godot_pico_bytes": max_vram, "gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(), "ram_total_bytes": OS.get_memory_info().physical,
		"godot": Engine.get_version_info().string, "renderizador": RenderingServer.get_current_rendering_method(),
		"resolucao": str(root.size), "vsync": DisplayServer.window_get_vsync_mode()
	}
	if OS.get_name() == "Linux":
		var status := FileAccess.open("/proc/self/status", FileAccess.READ)
		if status:
			while not status.eof_reached():
				var line := status.get_line()
				if line.begins_with("VmHWM:"):
					stats["ram_rss_pico_kib"] = line.substr(6).to_int()
					break
	var output := FileAccess.open(OUT + "desempenho.json", FileAccess.WRITE)
	output.store_string(JSON.stringify(stats, "  ") + "\n")
	print(stats)
