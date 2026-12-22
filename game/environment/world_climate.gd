class_name WorldClimate
extends Node3D

signal landscape_status(message: String)

const LANDSCAPES := {"tokyo": "东京", "forest": "秋日森林", "lake": "山间湖泊"}
const WEATHER := {"clear": "晴", "cloudy": "阴", "rain": "雨", "snow": "雪", "fog": "雾"}
const MODES := {"real": "跟随本地时间", "running": "独立流逝", "manual": "手动设时", "frozen": "冻结"}
const OFFLINE := {"pause": "暂停", "advance": "继续流逝", "real": "恢复为电脑时间"}
const MINUTES_IN_DAY := 1440.0
const WEATHER_PERIOD := 84.0

var sources := {"tokyo": "res://environment/tokyo.gd", "forest": "res://environment/nature_view.gd", "lake": "res://environment/nature_view.gd"}
var landscape_id := "tokyo"
var weather_id := "clear"
var intensity := 0.65
var snow_size := 1.0
var natural_weather := false
var time_mode := "frozen"
var offline_mode := "pause"
var minute := 1300.0
var rate := 1.0
var transitioning := false
var transition_seconds := 0.82

var _room: PrototypeRoom
var _audio: HomeAudio
var _environment: Environment
var _sky: ShaderMaterial
var _landscape: Node3D
var _sun: DirectionalLight3D
var _rain: CPUParticles3D
var _snow: CPUParticles3D
var _old_curtains := false
var _weather_elapsed := 0.0
var _last_tick := 0
var _last_interval := -1


func initialize(room: PrototypeRoom, audio: HomeAudio, environment: Environment, sky: ShaderMaterial) -> void:
	_room = room
	_audio = audio
	_environment = environment
	_sky = sky
	_sun = DirectionalLight3D.new()
	_sun.name = "Daylight"
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 45.0
	_sun.light_angular_distance = 0.65
	add_child(_sun)
	_rain = _precipitation(false)
	_snow = _precipitation(true)
	load_landscape_now("tokyo")
	_last_tick = Time.get_ticks_msec()
	apply_weather()


func _process(_delta: float) -> void:
	if _room == null:
		return
	var now := Time.get_ticks_msec()
	var seconds := clampf((now - _last_tick) / 1000.0, 0.0, 300.0)
	_last_tick = now
	if time_mode == "real":
		minute = real_minute()
	elif time_mode == "running":
		minute = fposmod(minute + seconds * rate, MINUTES_IN_DAY)
	if natural_weather:
		_weather_elapsed += seconds
		if _weather_elapsed >= WEATHER_PERIOD:
			_weather_elapsed = fmod(_weather_elapsed, WEATHER_PERIOD)
			var options := ["clear", "cloudy", "rain", "fog", "snow"]
			var next := (options.find(weather_id) + 1) % options.size()
			weather_id = options[next]
			apply_weather()
	if int(minute) != _last_interval:
		apply_light()
		_room.evaluate_light_schedule(minute)


static func real_minute() -> float:
	var hour := Time.get_time_dict_from_system()
	return hour["hour"] * 60.0 + hour["minute"] + hour["second"] / 60.0


static func after_offline(minutes: float, rule: String, speed: float, saved_at: float, now: float, local_minutes: float) -> float:
	if rule == "real":
		return local_minutes
	var elapsed := clampf(now - saved_at, 0, 30 * 86400) if saved_at > 0.0 else 0.0
	return fposmod(minutes + (elapsed * speed if rule == "advance" else 0.0), MINUTES_IN_DAY)


func capture_state() -> Dictionary:
	return {"landscape": landscape_id, "weather": weather_id, "intensity": intensity, "snow_size": snow_size, "natural": natural_weather,
		"time_mode": time_mode, "offline_mode": offline_mode, "minute": minute, "rate": rate,
		"saved_at": Time.get_unix_time_from_system()}


func restore_state(state: Dictionary, apply_offline := true) -> void:
	var selected := _known(LANDSCAPES, state.get("landscape"), "tokyo")
	if landscape_id != selected:
		load_landscape_now(selected)
	weather_id = _known(WEATHER, state.get("weather"), "clear")
	intensity = _bounded(state.get("intensity"), 0.65, 0.0, 1.0)
	set_snow_size(_bounded(state.get("snow_size"), 1.0, 0.45, 2.4))
	natural_weather = state.get("natural") == true
	time_mode = _known(MODES, state.get("time_mode"), "frozen")
	offline_mode = _known(OFFLINE, state.get("offline_mode"), "pause")
	rate = _bounded(state.get("rate"), 1.0, 0.05, 60.0)
	minute = _bounded(state.get("minute"), 1300.0, 0.0, 1439.999)
	if apply_offline:
		minute = after_offline(minute, offline_mode, rate, _bounded(state.get("saved_at"), 0.0, 0.0, 5e9), Time.get_unix_time_from_system(), real_minute())
	apply_weather()


func set_snow_size(value: float) -> void:
	snow_size = clampf(value, 0.45, 2.4)
	_snow.scale_amount_min = 0.48 * snow_size
	_snow.scale_amount_max = snow_size


func _known(options: Dictionary, value: Variant, fallback: String) -> String:
	return value if value is String and options.has(value) else fallback


func _bounded(value: Variant, fallback: float, low: float, high: float) -> float:
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), low, high)
	return fallback


func saved_curtains() -> bool:
	return _old_curtains if transitioning else _room.curtains_closed


func switch_landscape(id: String) -> bool:
	if transitioning or not LANDSCAPES.has(id):
		return false
	if landscape_id == id:
		return true
	transitioning = true
	_old_curtains = _room.curtains_closed
	landscape_status.emit("正在切换景观…")
	await _curtain(true)
	var ok := load_landscape_now(id)
	if ok:
		_old_curtains = false
	await _curtain(_old_curtains)
	transitioning = false
	landscape_status.emit(LANDSCAPES[id] if ok else "景观加载失败，已保留原景观。")
	return ok


func _curtain(closed: bool) -> void:
	var motion := _room.set_curtains(closed, transition_seconds > 0, transition_seconds)
	if motion != null:
		await motion.finished
	else:
		await get_tree().process_frame


func load_landscape_now(id: String) -> bool:
	if not LANDSCAPES.has(id):
		return false
	var path: String = sources.get(id, "")
	if not ResourceLoader.exists(path):
		return false
	var builder := load(path) as Script
	if builder == null or not builder.can_instantiate():
		return false
	var next := builder.new() as Node3D
	if next == null:
		return false
	if next is NatureView:
		next.lakeside = id == "lake"
	next.name = "Outdoor_" + id
	next.visible = false
	add_child(next)
	if next.get_child_count() == 0:
		next.free()
		return false
	var previous := _landscape
	for mesh: GeometryInstance3D in next.find_children("*", "GeometryInstance3D", true, false):
		mesh.layers = 2
	_landscape = next
	landscape_id = id
	if previous != null:
		previous.visible = false
		previous.queue_free()
	next.visible = true
	_audio.set_landscape(id)
	apply_light()
	return true


func apply_light() -> void:
	_last_interval = int(minute)
	var altitude := sin((minute - 360.0) / MINUTES_IN_DAY * TAU)
	var daylight := smoothstep(-0.13, 0.38, altitude)
	var twilight := maxf(0.0, 1.0 - absf(altitude - 0.05) / 0.25)
	var cover := 0.0 if weather_id == "clear" else intensity
	var direct := daylight * (1.0 - cover * 0.74)
	_sun.visible = direct > 0.015
	_sun.rotation_degrees = Vector3(-18.0 - maxf(0.0, altitude) * 49.0, lerpf(170.0, 216.0, minute / MINUTES_IN_DAY), 0)
	_sun.light_color = Color("f5efde").lerp(Color("ffd2a0"), twilight * 0.7)
	_sun.light_energy = direct * 0.93
	_environment.ambient_light_color = Color("9aabcc").lerp(Color("c2d1e7"), daylight).lerp(Color("ffc5a2"), twilight * 0.40)
	_environment.ambient_light_energy = lerpf(0.14, 0.64, daylight) * (1.0 - cover * 0.19)
	_environment.fog_light_color = Color("243451").lerp(Color("afbbcb"), daylight)
	_sky.set_shader_parameter("daylight", daylight)
	_sky.set_shader_parameter("twilight", twilight)
	_sky.set_shader_parameter("cloud_cover", cover)
	_room.set_daylight(direct)
	_audio.set_daylight(daylight)
	if _landscape != null:
		_landscape.call("set_daylight", daylight)
		if _landscape is TokyoPrototype:
			_landscape.set_wetness(intensity if weather_id == "rain" else 0.0)


func apply_weather() -> void:
	var significant := intensity > 0.0 and weather_id != "clear"
	_rain.emitting = significant and weather_id == "rain"
	_snow.emitting = significant and weather_id == "snow"
	_rain.visible = _rain.emitting
	_snow.visible = _snow.emitting
	_rain.amount = maxi(1, roundi(900 * intensity))
	_snow.amount = maxi(1, roundi(440 * intensity))
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_enabled = true
	_environment.fog_depth_begin = 5.9 + 3.0 * (1.0 - intensity)
	_environment.fog_depth_end = lerpf(85.0, 21.0, intensity) if weather_id == "fog" else lerpf(280.0, 96.0, intensity if significant else 0.0)
	_environment.fog_density = maxf(0.09, intensity * 0.76) if weather_id == "fog" else 0.10
	_environment.fog_sky_affect = 0.23 if weather_id == "fog" else 0.0
	_room.set_weather(weather_id, intensity)
	_audio.set_weather(weather_id, intensity)
	apply_light()


func _precipitation(snow: bool) -> CPUParticles3D:
	var particles := CPUParticles3D.new()
	particles.layers = 2
	particles.position = Vector3(0, 4.16, -8.0)
	particles.emitting = false
	particles.lifetime = 4.4 if snow else 1.35
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(13.2, 0.7, 3.95)
	particles.direction = Vector3(0.18, -1.0, 0)
	particles.spread = 6.0 if snow else 3.0
	particles.initial_velocity_min = 1.2 if snow else 6.0
	particles.initial_velocity_max = 2.1 if snow else 10.2
	particles.gravity = Vector3(0.11, -0.08, 0) if snow else Vector3(0.3, -0.40, 0)
	particles.fixed_fps = 30
	if snow:
		var flake := SphereMesh.new()
		flake.radius = 0.012
		flake.height = 0.024
		flake.radial_segments = 6
		flake.rings = 2
		flake.material = HavenGeometry.surface(Color("d4dce7"), 1.0)
		particles.mesh = flake
		particles.scale_amount_min = 0.48
		particles.scale_amount_max = 1.0
	else:
		var streak := QuadMesh.new()
		streak.size = Vector2(0.012, 0.20)
		var streak_finish := ShaderMaterial.new()
		streak_finish.shader = preload("res://assets/materials/rain_streak.gdshader")
		streak.material = streak_finish
		particles.mesh = streak
		particles.scale_amount_min = 0.44
		particles.scale_amount_max = 1.14
		particles.angle_min = -12.5
		particles.angle_max = -6.0
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(particles)
	return particles
