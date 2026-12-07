extends Node

const RATE := 22050

var music := AudioStreamPlayer.new()
var day_amb := AudioStreamPlayer.new()
var night_amb := AudioStreamPlayer.new()
var rain_amb := AudioStreamPlayer.new()
var varzea_amb := AudioStreamPlayer.new()
var costa_amb := AudioStreamPlayer.new()

func _make_wav(samples: PackedByteArray) -> AudioStreamWAV:
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples.size() / 2
	wav.data = samples
	return wav

func _build_day_forest() -> AudioStreamWAV:
	var secs := 4.0
	var count := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 104729
	var lp1 := 0.0
	var lp2 := 0.0
	# Brisa na copa + murmúrio de igarapé + canto suave de aves florestais
	for i in range(count):
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.965 + n * 0.035
		lp2 = lp2 * 0.992 + lp1 * 0.008
		var breeze := (lp1 * 0.45 + lp2 * 0.85) * (0.72 + 0.28 * sin(TAU * t * 0.25))
		var bird := 0.0
		if t > 0.7 and t < 1.15:
			var bt := (t - 0.7) / 0.45
			var env := sin(PI * bt) * (0.6 + 0.4 * sin(TAU * bt * 6.0))
			bird = sin(TAU * t * (1980.0 + 320.0 * sin(TAU * bt * 3.0))) * env * 0.045
		elif t > 2.55 and t < 2.95:
			var bt2 := (t - 2.55) / 0.40
			var env2 := sin(PI * bt2)
			bird = sin(TAU * t * (2350.0 - 480.0 * bt2)) * env2 * 0.038
		var v := clampf((breeze * 0.28 + bird), -0.95, 0.95)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _make_wav(data)

func _build_night_forest() -> AudioStreamWAV:
	var secs := 3.0
	var count := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 204833
	var lp := 0.0
	# Ar noturno + grilos amazônicos + perereca/sapo + coruja distante
	for i in range(count):
		var t := float(i) / RATE
		lp = lp * 0.975 + rng.randf_range(-1.0, 1.0) * 0.025
		var chirp_gate := maxf(0.0, sin(TAU * t * 2.0))
		var pulse := 0.5 + 0.5 * sin(TAU * t * 28.0)
		var cricket := (sin(TAU * t * 4150.0) * 0.6 + sin(TAU * t * 4320.0) * 0.4) * chirp_gate * pulse * 0.042
		var frog := 0.0
		var ft := fmod(t, 1.5)
		if ft > 0.85 and ft < 1.02:
			var p := (ft - 0.85) / 0.17
			frog = sin(TAU * t * (540.0 + 180.0 * p)) * sin(PI * p) * 0.035
		var v := clampf(lp * 0.22 + cricket + frog, -0.95, 0.95)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _make_wav(data)

func _build_varzea_loop() -> AudioStreamWAV:
	var secs := 3.5
	var count := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 409211
	var lp := 0.0
	# Brisa aberta de várzea + canto de campo aberto + cigarra suave
	for i in range(count):
		var t := float(i) / RATE
		lp = lp * 0.972 + rng.randf_range(-1.0, 1.0) * 0.028
		var gust := (0.65 + 0.35 * sin(TAU * t * 0.35)) * lp * 0.32
		var bird := 0.0
		if t > 1.1 and t < 1.48:
			var bt := (t - 1.1) / 0.38
			bird = sin(TAU * t * (1620.0 + 260.0 * sin(TAU * bt * 4.0))) * sin(PI * bt) * 0.036
		var v := clampf(gust + bird, -0.95, 0.95)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _make_wav(data)

func _build_costa_loop() -> AudioStreamWAV:
	var secs := 4.0
	var count := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 518903
	var lp1 := 0.0
	var lp2 := 0.0
	# Marulhar suave da foz + brisa de coqueiros
	for i in range(count):
		var t := float(i) / RATE
		var n := rng.randf_range(-1.0, 1.0)
		lp1 = lp1 * 0.94 + n * 0.06
		lp2 = lp2 * 0.988 + lp1 * 0.012
		var wave_env := 0.45 + 0.55 * pow(0.5 + 0.5 * sin(TAU * t * 0.25), 1.6)
		var surf := (lp1 * 0.35 + lp2 * 0.75) * wave_env * 0.40
		var v := clampf(surf, -0.95, 0.95)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _make_wav(data)

func _build_rain_loop() -> AudioStreamWAV:
	var secs := 2.5
	var count := int(secs * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 309121
	var lp := 0.0
	var hp_prev := 0.0
	for i in range(count):
		var n := rng.randf_range(-1.0, 1.0)
		lp = lp * 0.84 + n * 0.16
		var patter := (lp - hp_prev) * 0.45 + lp * 0.65
		hp_prev = lp
		var v := clampf(patter * 0.42, -0.95, 0.95)
		data.encode_s16(i * 2, int(v * 32000.0))
	return _make_wav(data)

func _ready() -> void:
	for name: String in ["Música", "Ambiente", "Efeitos"]:
		if AudioServer.get_bus_index(name) >= 0: continue
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, name)
	music.bus = "Música"
	var loop: AudioStreamOggVorbis = preload("res://assets/terreiro.ogg")
	loop.loop = true
	music.stream = loop
	music.volume_db = -10.0
	add_child(music)

	for p: AudioStreamPlayer in [day_amb, night_amb, rain_amb, varzea_amb, costa_amb]:
		p.bus = "Ambiente"
		add_child(p)

	if AudioServer.get_driver_name() != "Dummy":
		day_amb.stream = _build_day_forest()
		night_amb.stream = _build_night_forest()
		rain_amb.stream = _build_rain_loop()
		varzea_amb.stream = _build_varzea_loop()
		costa_amb.stream = _build_costa_loop()
		day_amb.volume_db = -12.0
		night_amb.volume_db = -48.0
		rain_amb.volume_db = -48.0
		varzea_amb.volume_db = -48.0
		costa_amb.volume_db = -48.0
		music.play()
		day_amb.play()
		night_amb.play()
		rain_amb.play()
		varzea_amb.play()
		costa_amb.play()

func update_mood(season_idx: int, is_night: bool = false, is_raining: bool = false, in_home: bool = false, zone_id: String = "mata") -> void:
	var indoor_cut := -6.0 if in_home else 0.0
	if is_night:
		music.pitch_scale = 0.90
		music.volume_db = -11.5
	else:
		music.pitch_scale = 0.96 if season_idx == 0 else 1.02
		music.volume_db = -10.0
	var day_target := (-11.0 + indoor_cut) if (not is_night and zone_id == "mata") else -44.0
	var night_target := (-11.5 + indoor_cut) if is_night else -44.0
	var varzea_target := (-11.5 + indoor_cut) if (not is_night and zone_id == "varzea") else -44.0
	var costa_target := ((-10.5 if not is_night else -16.0) + indoor_cut) if zone_id == "costa" else -44.0
	var rain_target := (-10.0 + indoor_cut) if is_raining else -48.0
	day_amb.volume_db = move_toward(day_amb.volume_db, day_target, 0.9)
	night_amb.volume_db = move_toward(night_amb.volume_db, night_target, 0.9)
	varzea_amb.volume_db = move_toward(varzea_amb.volume_db, varzea_target, 0.9)
	costa_amb.volume_db = move_toward(costa_amb.volume_db, costa_target, 0.9)
	rain_amb.volume_db = move_toward(rain_amb.volume_db, rain_target, 1.2)

func _exit_tree() -> void:
	for p: AudioStreamPlayer in [music, day_amb, night_amb, rain_amb, varzea_amb, costa_amb]:
		p.stop()
		p.stream = null
