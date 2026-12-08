extends CPUParticles2D

func _ready() -> void:
	amount = 240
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
	var img := Image.create_empty(3, 18, false, Image.FORMAT_RGBA8)
	for y in range(17):
		img.set_pixel(2 - clampi(int(y / 6.0), 0, 2), y, Color(0.82, 0.92, 0.98, 0.64))
	texture = ImageTexture.create_from_image(img)
	emitting = false
	local_coords = false

# Uma pancada de chuva por dia, à tarde (minutos do dia). O Dia 1 é seco para o jogador aprender a fogueira.
const RAIN_WINDOWS := [[840, 960], [900, 940]]
const RAIN_WARNING := 30.0
const DAYS_PER_MONTH := 30
const DAYS_PER_SEASON := 30
const DAY_START_MINUTE := 360
const MINUTES_PER_SECOND := 2.0
const SECONDS_PER_DAY := 1440.0 / MINUTES_PER_SECOND
const SEASONS := ["Cheia", "Vazante"]
const MONTHS := ["Jan", "Fev", "Mar", "Abr", "Mai", "Jun", "Jul", "Ago", "Set", "Out", "Nov", "Dez"]

static func time_at(day: int, minute: int) -> float:
	return (float(day) * 1440.0 + float(minute) - DAY_START_MINUTE) / MINUTES_PER_SECOND

static func rain_window(day: int) -> Array:
	if day <= 0: return []
	return RAIN_WINDOWS[int(day / DAYS_PER_SEASON) % SEASONS.size()]

static func seconds_until_rain(time: float) -> float:
	if raining(time): return 0.0
	var day := day_index(time)
	for d in range(day, day + 3):
		var w: Array = rain_window(d)
		if w.is_empty(): continue
		var start := time_at(d, int(w[0]))
		if start > time: return start - time
	return SECONDS_PER_DAY

static func raining(time: float) -> bool:
	var w: Array = rain_window(day_index(time))
	if w.is_empty(): return false
	var m := minute_of_day(time)
	return m >= int(w[0]) and m < int(w[1])

static func rain_coming(time: float) -> bool:
	var left := seconds_until_rain(time)
	return left > 0.0 and left <= RAIN_WARNING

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

static func month_index(time: float) -> int:
	return (day_index(time) / DAYS_PER_MONTH) % MONTHS.size()

static func month_number(time: float) -> int:
	return month_index(time) + 1

static func month_name(time: float) -> String:
	return MONTHS[month_index(time)]

static func day_of_month(time: float) -> int:
	return (day_index(time) % DAYS_PER_MONTH) + 1

static func year_number(time: float) -> int:
	return (day_index(time) / (DAYS_PER_MONTH * MONTHS.size())) + 1

static func season_day(time: float) -> int:
	return day_of_month(time)

static func is_night(time: float) -> bool:
	var m := minute_of_day(time)
	return m >= 1110 or m < 330

static func climate_kind(time: float) -> String:
	if raining(time):
		return "Temporal da Cheia" if season_index(time) == 0 else "Chuva rápida"
	if rain_coming(time):
		return "Chuva chegando..."
	if is_night(time):
		return "Noite na mata"
	return "Mata úmida" if season_index(time) == 0 else "Sol da Vazante"
