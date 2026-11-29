extends CPUParticles2D

func _ready() -> void:
	amount = 130
	lifetime = 0.9
	preprocess = 0.9
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(830,400)
	direction = Vector2(-0.18,1)
	spread = 2
	initial_velocity_min = 330
	initial_velocity_max = 400
	gravity = Vector2(-14,100)
	scale_amount_min = 0.8
	scale_amount_max = 1.1
	var img := Image.create_empty(3,15,false,Image.FORMAT_RGBA8)
	for y in range(14):
		img.set_pixel(2-int(y/6.0),y,Color(0.78,0.88,0.96,0.45))
	texture = ImageTexture.create_from_image(img)
	emitting = false
	local_coords = false

const CYCLE := 240.0
const RAIN_START := 181.0
const DAYS_PER_SEASON := 7
const DAY_START_MINUTE := 390
const MINUTES_PER_SECOND := 0.8
const SECONDS_PER_DAY := 1440.0 / MINUTES_PER_SECOND
const SCHOOL_BELL_MINUTE := 420
const SCHOOL_DISMISS_MINUTE := 720
const SEASONS := ["Verão", "Outono", "Inverno", "Primavera"]
const FESTIVALS := ["Feira Rural", "Festa da Colheita", "Festa Junina", "Festa das Flores"]

static func seconds_until_rain(time: float) -> float:
	return maxf(0.0, RAIN_START - fmod(time, CYCLE))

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

static func climate_kind(time: float) -> String:
	if raining(time): return "Chuva"
	var s := season_index(time)
	var d := season_day(time)
	if s == 2: return "Frio"
	if s == 0 and d >= 5: return "Estiagem"
	return "Sol"

static func festival_name(time: float) -> String:
	if season_day(time) == 5:
		return FESTIVALS[season_index(time)]
	return ""
