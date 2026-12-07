extends RefCounted
var clips: Dictionary = {}

const KEYS := ["wood","grain","water","meal","bird","frog","coin","mill","step","unlock","care","voice","harvest","seed","sizzle","herb","heal","tool","blocked","fish","confirm","fail","discover","chop","animal","faint","festival","bell","fire","hiss","bow","hurt"]
const FREQS := {"wood":165.0,"grain":430.0,"water":780.0,"meal":530.0,"bird":2100.0,"frog":520.0,"coin":1080.0,"mill":95.0,"step":72.0,"unlock":392.0,"care":440.0,"voice":235.0,"harvest":540.0,"seed":620.0,"sizzle":880.0,"herb":660.0,"heal":330.0,"tool":740.0,"blocked":140.0,"fish":490.0,"confirm":523.25,"fail":165.0,"discover":587.33,"chop":145.0,"animal":310.0,"faint":220.0,"festival":523.25,"bell":698.46,"fire":280.0,"hiss":1650.0,"bow":360.0,"hurt":190.0}

func _init() -> void:
	for key: String in KEYS:
		var data := PackedByteArray()
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		var duration := 0.16 if key in ["tool","step","blocked","chop","bow"] else (0.95 if key == "bell" else (0.55 if key in ["unlock","heal","discover","festival","faint"] else 0.36))
		var samples := int(22050 * duration)
		data.resize(samples * 2)
		var f: float = FREQS[key]
		for i in range(samples):
			var t := float(i) / 22050.0
			var tone := sin(TAU * (f * t + sin(t * 28.0) * 0.65)) + sin(TAU * f * 1.5 * t) * 0.3
			var noise := rng.randf_range(-0.45, 0.45) if key in ["water","grain","seed","fish"] else 0.0
			if key == "bell":
				var strike := fmod(t, 0.42)
				tone = (sin(TAU * f * strike) + 0.52 * sin(TAU * f * 2.01 * strike) + 0.25 * sin(TAU * f * 2.98 * strike)) * exp(-strike * 5.2)
			elif key == "fire":
				tone = rng.randf_range(-0.85, 0.85) * exp(-fmod(t, 0.06) * 24.0) + 0.35 * sin(TAU * 185.0 * t)
			elif key == "hiss":
				tone = rng.randf_range(-0.9, 0.9) * (0.6 + 0.4 * sin(t * 48.0)) + 0.25 * sin(TAU * 1950.0 * t)
			elif key == "bow":
				tone = sin(TAU * (480.0 * exp(-t * 9.0)) * t) * 0.85 + rng.randf_range(-0.35, 0.35) * exp(-t * 26.0)
			elif key == "hurt":
				tone = sin(TAU * maxf(110.0, 290.0 - t * 420.0) * t) + rng.randf_range(-0.3, 0.3) * exp(-t * 18.0)
			elif key == "coin":
				tone = sin(TAU * (987.77 if t < 0.085 else 1480.0) * t) + 0.3 * sin(TAU * (1975.5 if t >= 0.085 else 1318.5) * t)
			elif key == "step":
				tone = rng.randf_range(-0.55, 0.55) * exp(-t * 36.0) + 0.25 * sin(TAU * 92.0 * t) * exp(-t * 28.0)
			elif key == "mill":
				tone = rng.randf_range(-0.8, 0.8) * (0.5 + 0.5 * cos(t * 51.0)) + 0.3 * sin(TAU * 85.0 * t)
			elif key == "chop":
				tone = sin(TAU * (145.0 * exp(-t * 14.0)) * t) * 0.8 + rng.randf_range(-0.45, 0.45) * exp(-t * 24.0)
			elif key == "seed":
				tone = sin(TAU * (620.0 + 180.0 * sin(t * 45.0)) * t) * exp(-fmod(t, 0.07) * 18.0) * 0.6
			elif key == "fish":
				tone = sin(TAU * (380.0 + 260.0 * sin(t * 16.0)) * t) * exp(-t * 6.0) + 0.35 * sin(TAU * 920.0 * t) * exp(-t * 12.0)
			elif key == "frog":
				var chirp := fmod(t, 0.16)
				tone = sin(TAU * (520.0 + 210.0 * chirp / 0.16) * t) * sin(PI * clampf(chirp / 0.16, 0.0, 1.0)) * 0.72
			elif key == "animal":
				tone = sin(TAU * (f + 90.0 * sin(t * 14.0)) * t) * (0.7 + 0.3 * sin(t * 30.0))
			elif key == "fail":
				tone = sin(TAU * (196.0 if t < 0.14 else 146.83) * t) + 0.3 * sin(TAU * 98.0 * t)
			elif key == "faint":
				tone = sin(TAU * maxf(95.0, 260.0 - t * 280.0) * t)
			elif key == "sizzle":
				tone = rng.randf_range(-0.65, 0.65) * (0.6 + 0.4 * sin(t * 60.0)) + 0.35 * sin(TAU * 720.0 * t) * exp(-t * 10.0)
			elif key == "tool":
				tone = sin(TAU * (740.0 if t < 0.04 else 980.0) * t) * exp(-t * 28.0)
			elif key == "blocked":
				tone = (sin(TAU * 150.0 * t) + 0.5 * sin(TAU * 112.0 * t)) * exp(-t * 24.0)
			elif key in ["unlock","care","harvest","herb","heal","confirm","discover","festival"]:
				var ratio := [1.0, 1.25, 1.5, 2.0][mini(3, int(t * (9.0 if key in ["unlock","heal","discover","festival"] else 10.0)))] as float
				tone = sin(TAU * f * ratio * t) * exp(-fmod(t, 0.11) * 10.0) + 0.28 * sin(TAU * f * 2.0 * t)
			elif key == "voice":
				tone = 0.6 * sin(TAU * (f * t + 0.2 * sin(t * 22.0))) * (1.0 + sin(t * 40.0)) * 0.5
			var decay := 18.0 if key in ["tool","blocked","step","chop","bow"] else (1.8 if key == "bell" else 10.5)
			var value := (tone + noise) * exp(-t * decay) * minf(t * 220.0, 1.0) * 0.36
			data.encode_s16(i * 2, clampi(roundi(value * 23000.0), -32768, 32767))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = 22050
		wav.data = data
		clips[key] = wav

func play(world: Node2D, pos: Vector2, key: String, volume: float) -> void:
	if not clips.has(key): key = "wood"
	var sound := AudioStreamPlayer2D.new()
	sound.position = pos
	sound.bus = "Ambiente" if key in ["bird", "frog"] else "Efeitos"
	sound.stream = clips[key]
	sound.volume_db = volume
	sound.pitch_scale = randf_range(0.94, 1.06)
	sound.max_distance = 650
	world.add_child(sound)
	sound.finished.connect(sound.queue_free)
	sound.play()
