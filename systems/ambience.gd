extends Node

var music := AudioStreamPlayer.new()

func _ready() -> void:
	for name: String in ["Música","Ambiente","Efeitos"]:
		if AudioServer.get_bus_index(name) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count-1,name)
	music.bus = "Música"
	var loop: AudioStreamOggVorbis = preload("res://assets/terreiro.ogg")
	loop.loop = true
	music.stream = loop
	music.volume_db = -9
	add_child(music)
	if AudioServer.get_driver_name() != "Dummy": music.play()

func update_mood(season_idx: int, festival: String) -> void:
	if not festival.is_empty():
		music.pitch_scale = 1.07
		music.volume_db = -7.5
	else:
		music.pitch_scale = [1.0, 0.96, 0.92, 1.03][clampi(season_idx, 0, 3)]
		music.volume_db = -9.0

func _exit_tree() -> void:
	music.stop()
	music.stream = null
