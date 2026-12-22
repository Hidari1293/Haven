class_name HomeAudio
extends Node3D

const TRACK_LIMIT := 32 * 1024 * 1024
const DEFAULT_MUSIC := "res://assets/after_the_last_train.wav"
const OUTDOOR_BEDS := {
	"tokyo": "res://assets/city_at_night.wav",
	"forest": "res://assets/woodland_ambience.wav",
	"lake": "res://assets/lakeside_ambience.wav",
	"rain": "res://assets/rain_ambience.wav",
	"wind": "res://assets/weather_wind.wav",
}
const WINDOW_TAPS := "res://assets/window_patter.wav"
const WINDOW_SECONDS := 0.56
const CLOSED_HZ := 1230.0
const OPEN_HZ := 8500.0
const FLOOR_STEP := "res://assets/step_oak.wav"
const RUG_STEP := "res://assets/step_rug.wav"

class WindowField:
	var left: AudioStreamPlayer3D
	var right: AudioStreamPlayer3D
	var bedroom: AudioStreamPlayer3D
	var opening: AudioStreamPlayer3D


var music: AudioStreamPlayer3D
var footstep: AudioStreamPlayer3D
var track_file := ""
var track_label := "末班车之后"
var source_missing := false
var use_floor_speakers := false
var _nearfields: Array[AudioStreamPlayer3D] = []
var _speakers: Array[AudioStreamPlayer3D] = []
var _paused_position := 0.0
var _city_filter: AudioEffectLowPassFilter
var _floor_step: AudioStream
var _rug_step: AudioStream
var _outdoors: Dictionary[String, WindowField] = {}
var _patter: Array[AudioStreamPlayer3D] = []
var _landscape := "tokyo"
var _weather := "clear"
var _weather_intensity := 0.0
var _window_open := false
var _aperture := 0.0
var _window_rail: AudioStreamPlayer3D
var _daylight := 0.0


func _ready() -> void:
	_create_bus(&"Haven Music")
	_create_bus(&"Haven City")
	_create_bus(&"Haven Objects")
	_setup_windows()
	music = _source("RecordAudio", Vector3(-4.16, 0.93, -1.80), &"Haven Music", 2.8)
	music.max_distance = 12.5
	music.volume_db = -4.0
	for index in range(LivingRoomProps.SPEAKERS.size()):
		var speaker := _source("FloorSpeakerAudio%d" % index, LivingRoomProps.SPEAKERS[index] + Vector3(0, 0.76, -0.18), &"Haven Music", 2.0)
		speaker.volume_db = -11.0
		speaker.max_distance = 16.0
		_speakers.append(speaker)
	_set_track(_looping(_load_audio(DEFAULT_MUSIC)), "", "末班车之后")
	footstep = _source("Footstep", Vector3.ZERO, &"Haven Objects", 0.85)
	footstep.volume_db = -10.0
	_floor_step = _footfall_set("oak", FLOOR_STEP)
	_rug_step = _footfall_set("rug", RUG_STEP)


func _footfall_set(surface: String, fallback: String) -> AudioStream:
	var collection := AudioStreamRandomizer.new()
	collection.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	collection.random_pitch = 1.08
	collection.random_volume_offset_db = 1.7
	for index in range(1, 5):
		var sound := _load_audio("res://assets/footfall_%s_%d.wav" % [surface, index])
		if sound != null:
			collection.add_stream(collection.streams_count, sound)
	return collection if collection.streams_count > 0 else _load_audio(fallback)


func _create_bus(bus_name: StringName) -> int:
	var existing := AudioServer.get_bus_index(bus_name)
	if existing >= 0:
		return existing
	AudioServer.add_bus()
	var index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(index, bus_name)
	return index


func _source(label: String, location: Vector3, output_bus: StringName, distance: float) -> AudioStreamPlayer3D:
	var source := AudioStreamPlayer3D.new()
	source.name = label
	source.position = location
	source.bus = output_bus
	source.unit_size = distance
	source.attenuation_filter_cutoff_hz = 6800.0
	add_child(source)
	return source


func _load_audio(path: String) -> AudioStream:
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


func _looping(source: AudioStream) -> AudioStream:
	if source == null:
		return null
	var stream := source.duplicate() as AudioStream
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.loop = true
	return stream


func set_window(open: bool, by_hand := false) -> void:
	if by_hand and open != _window_open:
		var path := "res://assets/window_open.wav" if open else "res://assets/window_close.wav"
		_window_rail.stream = _load_audio(path)
		if _window_rail.stream != null:
			_window_rail.play()
	elif not by_hand:
		_window_rail.stop()
		_aperture = 1.0 if open else 0.0
	_window_open = open


func set_daylight(value: float) -> void:
	_daylight = clampf(value, 0.0, 1.0)


func set_landscape(id: String) -> void:
	_landscape = id if id in ["tokyo", "forest", "lake"] else "tokyo"


func set_weather(id: String, strength: float) -> void:
	_weather = id
	_weather_intensity = clampf(strength, 0.0, 1.0)


func _window_filter(bus_name: StringName) -> AudioEffectLowPassFilter:
	var index := _create_bus(bus_name)
	AudioServer.set_bus_send(index, &"Haven City")
	var low_pass: AudioEffectLowPassFilter
	if AudioServer.get_bus_effect_count(index) > 0:
		low_pass = AudioServer.get_bus_effect(index, 0) as AudioEffectLowPassFilter
	if low_pass == null:
		low_pass = AudioEffectLowPassFilter.new()
		AudioServer.add_bus_effect(index, low_pass)
	low_pass.cutoff_hz = CLOSED_HZ
	return low_pass


func _setup_windows() -> void:
	# One opening in the living room. The bedroom glass always stays closed.
	_window_rail = _source("SlidingRail", Vector3(0.15, 1.2, -2.95), &"Haven Objects", 1.1)
	_window_rail.volume_db = -9.0
	_window_rail.max_db = 0.0
	_city_filter = _window_filter(&"Haven Living Window")
	_window_filter(&"Haven Closed Windows")
	for id: String in OUTDOOR_BEDS:
		var stream := _looping(_load_audio(OUTDOOR_BEDS[id]))
		var field := WindowField.new()
		field.left = _source(id + "Left", Vector3(-2.8, 1.35, -4.95), &"Haven Closed Windows", 4.0)
		field.right = _source(id + "Right", Vector3(2.8, 1.35, -4.95), &"Haven Closed Windows", 4.0)
		field.bedroom = _source(id + "Bedroom", Vector3(7.75, 1.35, -5.2), &"Haven Closed Windows", 3.9)
		field.opening = _source(id + "Gap", Vector3(0.62, 1.35, -4.6), &"Haven Living Window", 3.45)
		for source: AudioStreamPlayer3D in [field.left, field.right, field.bedroom, field.opening]:
			source.stream = stream
			source.volume_db = -80.0
			source.max_db = 0.0
		field.opening.panning_strength = 0.72
		field.right.pitch_scale = 1.028
		field.bedroom.pitch_scale = 0.976
		_outdoors[id] = field
	# Direct impacts vibrate the glass itself. Offset each pane's loop so drops
	# can be located along the window, even behind the closed panes.
	var taps := _looping(_load_audio(WINDOW_TAPS))
	for x: float in [-3.62, -1.21, 1.21, 3.62, 6.19, 9.31]:
		var i := _patter.size()
		var pane := _source("Pane%d" % i, Vector3(x, 1.45, -3.02), &"Haven City", 1.57)
		pane.stream = taps
		pane.volume_db = -80.0
		pane.max_db = 0.0
		pane.pitch_scale = 0.91 + 0.037 * i
		pane.attenuation_filter_cutoff_hz = 3250.0
		_patter.append(pane)


func _fade(source: AudioStreamPlayer3D, target: float, blend: float, offset: float) -> void:
	if source.stream == null:
		return
	if not source.playing:
		if target <= 0.0001:
			return
		source.play(fmod(Time.get_ticks_msec() * 0.001 + offset, source.stream.get_length()))
	var gain := lerpf(source.volume_linear, target, blend)
	if gain <= 0.0001:
		source.stop()
		source.volume_db = -80.0
	elif not is_equal_approx(source.volume_linear, target):
		source.volume_linear = gain


func _outdoor_gain(id: String) -> float:
	if id == "rain":
		return 0.15 * _weather_intensity if _weather == "rain" else 0.0
	if id == "wind":
		match _weather:
			"cloudy", "snow": return 0.12 * _weather_intensity
			"fog": return 0.045 * _weather_intensity
			"rain": return 0.065 * _weather_intensity * _weather_intensity
		return 0.0
	if id != _landscape:
		return 0.0
	match id:
		"forest": return lerpf(0.070, 0.20, _daylight)
		"lake": return lerpf(0.095, 0.15, _daylight)
	return lerpf(0.090, 0.145, _daylight)


func _process(delta: float) -> void:
	# Treble comes through as soon as there is a gap. The wider street sound
	# follows as the window opens. Weather changes fade in linear amplitude.
	_aperture = move_toward(_aperture, 1.0 if _window_open else 0.0, delta / WINDOW_SECONDS)
	var cutoff := lerpf(CLOSED_HZ, OPEN_HZ, minf(1.0, _aperture * 6.0))
	if not is_equal_approx(cutoff, _city_filter.cutoff_hz):
		_city_filter.cutoff_hz = cutoff
	var listener := get_viewport().get_camera_3d()
	var bedroom := smoothstep(4.3, 5.7, listener.global_position.x) if listener != null else 0.0
	var studio := smoothstep(6.95,8.45,-listener.global_position.x) if listener != null else 0.0
	for monitor in _nearfields:
		monitor.volume_db = linear_to_db(maxf(0.0001,studio*0.2985))
	for i in mini(2,_speakers.size()):
		_speakers[i].volume_db = -11.0 - studio*15.0
	var living_gain := lerpf(1.0, 0.14, bedroom) * lerpf(1.0,0.18,studio)
	var bedroom_gain := lerpf(0.14, 1.0, bedroom)
	var blend := 1.0 - exp(-6.0 * delta)
	for id: String in _outdoors:
		var gain := _outdoor_gain(id)
		var field := _outdoors[id]
		_fade(field.left, gain * living_gain * 0.85, blend, 0.0)
		_fade(field.right, gain * living_gain * 0.85, blend, 7.24)
		_fade(field.bedroom, gain * bedroom_gain, blend, 4.24)
		_fade(field.opening, gain * living_gain * 2.97 * _aperture, blend, 12.19)
	var rain := _weather_intensity if _weather == "rain" else 0.0
	var patter_gain := 0.19 * pow(rain, 0.64)
	var shift := 1.16 * smoothstep(0.0, 1.0, _aperture)
	_patter[2].position.x = 1.21 + shift
	_window_rail.position.x = 0.15 + shift
	for i in range(_patter.size()):
		var exposure := living_gain if i < 4 else bedroom_gain
		_fade(_patter[i], patter_gain * exposure, blend, 5.17 * i)


func step(point: Vector3, on_rug: bool) -> void:
	var stream := _rug_step if on_rug else _floor_step
	if stream == null:
		return
	footstep.position = point
	if footstep.stream != stream:
		footstep.stream = stream
	footstep.play()


func playing() -> bool:
	return music.playing


func record_position() -> float:
	return music.get_playback_position() if music.playing else _paused_position


func toggle_record() -> void:
	if music.stream == null:
		return
	if music.playing:
		_paused_position = music.get_playback_position()
		music.stop()
	else:
		music.play(_paused_position)
	_sync_speakers()


func set_floor_speakers(enabled: bool) -> void:
	use_floor_speakers = enabled
	_sync_speakers()


func bind_floor_speakers(props: LivingRoomProps) -> void:
	for index in range(_speakers.size()):
		_speakers[index].reparent(props.get_node("FloorSpeaker%d" % index), false)
		_speakers[index].position = Vector3(0, 0.76, -0.18)


func bind_monitors(monitors: Array[Node3D]) -> void:
	for monitor in monitors:
		var source := _source("Nearfield",Vector3(0,0,-0.15),&"Haven Music",1.2)
		source.reparent(monitor,false)
		source.volume_db = -80.0
		_nearfields.append(source)
		source.max_distance = 5.3
		source.emission_angle_enabled = true
		source.emission_angle_degrees = 55
		source.emission_angle_filter_attenuation_db = -12
		_speakers.append(source)


func add_speaker(body: StaticBody3D) -> void:
	var source := _source("Catalog speaker", Vector3.ZERO, &"Haven Music", 1.6)
	source.reparent(body, false)
	source.position = Vector3(0, 0.54, -0.10)
	source.volume_db = -12.0
	source.max_distance = 14.0
	_speakers.append(source)
	_sync_speakers()


func remove_speaker(body: StaticBody3D) -> void:
	for index in range(_speakers.size() - 1, 1, -1):
		if _speakers[index].get_parent() == body:
			_speakers.remove_at(index)


func _sync_speakers() -> void:
	var turntable := music.get_parent() as Node3D
	music.volume_db = -80.0 if use_floor_speakers or not turntable.is_visible_in_tree() else -4.0
	for speaker in _speakers:
		if not use_floor_speakers or not speaker.is_visible_in_tree() or music.stream == null or not music.playing:
			speaker.stop()
			continue
		if speaker.stream != music.stream or not speaker.playing:
			speaker.stream = music.stream
			speaker.play(music.get_playback_position())


func set_mix(music_level: float, city_level: float) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(&"Haven Music"), linear_to_db(maxf(0.001, music_level)))
	var environment_bus := AudioServer.get_bus_index(&"Haven City")
	AudioServer.set_bus_mute(environment_bus, city_level <= 0.0)
	AudioServer.set_bus_volume_db(environment_bus, linear_to_db(maxf(0.001, city_level)))


func restore_record(profile: String, file: String, label: String, position: float, resume: bool) -> void:
	if not file.is_empty():
		track_file = file
		track_label = label
		source_missing = true
		if _valid_name(file):
			var stream := _read_local(profile.path_join("media").path_join(file))
			if stream != null:
				_set_track(_looping(stream), file, label)
		if source_missing:
			music.stop()
			_paused_position = 0.0
			music.stream = null
	else:
		_set_track(_looping(_load_audio(DEFAULT_MUSIC)), "", "末班车之后")
	if music.stream != null:
		_paused_position = clampf(position, 0.0, maxf(0.0, music.stream.get_length() - 0.1))
		if resume:
			music.play(_paused_position)
	_sync_speakers()


func import_record(profile: String, path: String) -> String:
	var extension := path.get_extension().to_lower()
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > TRACK_LIMIT:
		return "无法读取音乐，或文件超过 32 MiB。"
	var contents := file.get_buffer(file.get_length())
	file.close()
	var stream := decode_record(contents, extension)
	if stream == null or stream.get_length() <= 0.01:
		return "无法解码此文件。请选择 MP3、OGG 或 WAV。"
	var hasher := HashingContext.new()
	hasher.start(HashingContext.HASH_SHA256)
	hasher.update(contents)
	var filename := hasher.finish().hex_encode() + "." + extension
	var directory := profile.path_join("media")
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		return "无法创建本地音乐资料目录。"
	var target := directory.path_join(filename)
	if not FileAccess.file_exists(target):
		var pending := target + ".pending"
		var copy := FileAccess.open(pending, FileAccess.WRITE)
		if copy == null:
			return "无法写入音乐。"
		copy.store_buffer(contents)
		copy.flush()
		var error := copy.get_error()
		copy.close()
		if error != OK or FileAccess.get_sha256(pending) != filename.get_basename() or DirAccess.rename_absolute(pending, target) != OK:
			return "导入未完成，当前音乐已保留。"
	elif FileAccess.get_sha256(target) != filename.get_basename():
		return "音乐库中有损坏的同名文件，当前音乐已保留。"
	_set_track(_looping(stream), filename, path.get_file().get_basename().left(96))
	music.play()
	_sync_speakers()
	return ""


func _set_track(stream: AudioStream, file: String, label: String) -> void:
	music.stop()
	_paused_position = 0.0
	_sync_speakers()
	music.stream_paused = false
	music.stream = stream
	track_file = file
	track_label = label
	source_missing = false


func _read_local(path: String) -> AudioStream:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() <= 0 or file.get_length() > TRACK_LIMIT:
		return null
	if FileAccess.get_sha256(path) != path.get_file().get_basename():
		return null
	return decode_record(file.get_buffer(file.get_length()), path.get_extension())


func _valid_name(file: String) -> bool:
	return file == file.get_file() and file.get_basename().length() == 64 and file.get_basename().is_valid_hex_number() and file.get_extension() in ["ogg", "mp3", "wav"]


static func decode_record(contents: PackedByteArray, extension: String) -> AudioStream:
	match extension:
		"mp3":
			return AudioStreamMP3.load_from_buffer(contents)
		"ogg":
			return AudioStreamOggVorbis.load_from_buffer(contents)
		"wav":
			return AudioStreamWAV.load_from_buffer(contents)
	return null
