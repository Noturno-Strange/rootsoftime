extends CPUParticles2D

func _ready() -> void:
	amount = 140
	lifetime = 0.85
	preprocess = 0.85
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(830, 400)
	direction = Vector2(-0.18, 1)
	spread = 2
	initial_velocity_min = 340
	initial_velocity_max = 420
	gravity = Vector2(-16, 110)
	scale_amount_min = 0.85
	scale_amount_max = 1.15
	var img := Image.create_empty(3, 15, false, Image.FORMAT_RGBA8)
	for y in range(14):
		img.set_pixel(2 - int(y / 6.0), y, Color(0.76, 0.88, 0.94, 0.48))
	texture = ImageTexture.create_from_image(img)
	emitting = false
	local_coords = false

const CYCLE := 180.0
const CHEIA_RAIN_START := 105.0
const VAZANTE_RAIN_START := 152.0
const DAYS_PER_SEASON := 5
const DAY_START_MINUTE := 360
const MINUTES_PER_SECOND := 2.0
const SECONDS_PER_DAY := 1440.0 / MINUTES_PER_SECOND
const SEASONS := ["Cheia", "Vazante"]

static func rain_threshold(time: float) -> float:
	return CHEIA_RAIN_START if season_index(time) == 0 else VAZANTE_RAIN_START

static func seconds_until_rain(time: float) -> float:
	return maxf(0.0, rain_threshold(time) - fmod(time, CYCLE))

static func raining(time: float) -> bool:
	return seconds_until_rain(time) == 0.0

static func total_minutes(time: float) -> int:
	return int(DAY_START_MINUTE + time * MINUTES_PER_SECOND)

static func minute_of_day(time: float) -> int:
	return total_minutes(time) % 1440

static func day_index(time: float) -> int:
	return total_minutes(time) / 1440

static func season_index(time: float) -> int:
	return (day_index(time) / DAYS_PER_SEASON) % SEASONS.size()

static func season_name(time: float) -> String:
	return SEASONS[season_index(time)]

static func season_day(time: float) -> int:
	return (day_index(time) % DAYS_PER_SEASON) + 1

static func is_night(time: float) -> bool:
	var m := minute_of_day(time)
	return m >= 1110 or m < 330

static func climate_kind(time: float) -> String:
	if raining(time):
		return "Temporal da Cheia" if season_index(time) == 0 else "Chuva rápida"
	if is_night(time):
		return "Noite na mata"
	return "Mata úmida" if season_index(time) == 0 else "Sol da Vazante"
