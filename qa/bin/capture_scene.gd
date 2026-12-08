extends SceneTree

## Captura pontos fixos do cenário lateral para inspeção artística.
## Uso: xvfb-run -a godot --path . --script res://qa/bin/capture_scene.gd -- --out reports/art_baseline

var world: Node
var out_dir := "res://reports/art_baseline"

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
	call_deferred("run")

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var path := ProjectSettings.globalize_path(out_dir.path_join(name + ".jpg"))
	var img := root.get_texture().get_image()
	img.save_jpg(path, 0.92)
	print("SNAP ", path, " ", img.get_width(), "x", img.get_height())
	await process_frame

func go(pos: Vector2) -> void:
	var actor: CharacterBody2D = world.actors[1]
	actor.velocity = Vector2.ZERO
	actor.position = pos
	await process_frame
	world.camera.reset_smoothing()
	await create_timer(0.4).timeout
	world.land.update_parallax(world.camera.get_screen_center_position().x, world.land.zone_for_point(pos))

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	world = preload("res://scenes/village.tscn").instantiate()
	world.test_mode = true
	root.add_child(world)
	await create_timer(0.5).timeout
	world.start_new_game()
	world.hud.enter_village(-1)
	await create_timer(0.4).timeout
	if world.hud.base:
		world.hud.base.visible = false
	if world.hud.cover:
		world.hud.cover.visible = false

	var points := [
		["mata_0600", Vector2(620, 560)],
		["mata_1500", Vector2(1500, 560)],
		["mata_2300", Vector2(2300, 560)],
		["mata_2700_ponte", Vector2(2700, 560)],
		["mata_3400_aldeia", Vector2(3400, 560)],
		["mata_4300", Vector2(4300, 560)],
		["mata_5000", Vector2(5000, 560)],
		["varzea_6300", Vector2(6300, 560)],
		["varzea_7300", Vector2(7300, 560)],
		["varzea_8400", Vector2(8400, 560)],
		["varzea_9300", Vector2(9300, 560)],
		["varzea_10100", Vector2(10100, 560)],
		["costa_11400", Vector2(11400, 560)],
		["costa_12200", Vector2(12200, 560)],
		["costa_13100", Vector2(13100, 560)],
		["costa_14000_foz", Vector2(14000, 560)],
		["costa_14600", Vector2(14600, 560)],
	]
	for p: Array in points:
		await go(p[1])
		await snap(p[0])
	quit(0)
