extends SceneTree

# Isolated engine mix only. No profile, microphone or music playback.
var _sound: HomeAudio
var _listener: Camera3D
var _capture := AudioEffectCapture.new()
var _failed := false


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	_failed = _failed or not condition


func _measure(label: String) -> float:
	_capture.clear_buffer()
	await create_timer(1.1).timeout
	var samples := _capture.get_buffer(_capture.get_frames_available())
	if samples.is_empty():
		_check(false, "capture " + label)
		return -120.0
	var power := 0.0
	var side := 0.0
	var peak := 0.0
	for frame in samples:
		power += frame.length_squared()
		side += (frame.x - frame.y) ** 2
		peak = maxf(peak, maxf(absf(frame.x), absf(frame.y)))
	var rms := linear_to_db(maxf(0.000001, sqrt(power / (2 * samples.size()))))
	var width := linear_to_db(maxf(0.000001, sqrt(side / maxf(0.000001, 2 * power - side))))
	print("%s: %d frames, %.2f dBFS RMS, %.2f peak, %.2f side/mid dB" % [
		label, samples.size(), rms, linear_to_db(maxf(0.000001, peak)), width])
	_check(peak < 0.99, label + " headroom")
	if label == "sofa clear night":
		_check(width > -30.0, "independent left and right traffic beds")
	return rms


func _run() -> void:
	root.audio_listener_enable_3d = true
	_listener = Camera3D.new()
	root.add_child(_listener)
	_listener.make_current()
	_listener.position = Vector3(0.0, 1.08, 0.88)
	_sound = HomeAudio.new()
	root.add_child(_sound)
	_sound.set_mix(0.0, 0.73)
	_capture.buffer_length = 2.0
	AudioServer.add_bus_effect(0, _capture)
	await create_timer(1.2).timeout
	var city := _sound._outdoors["tokyo"].left
	var night_gain := city.volume_linear
	var clear := await _measure("sofa clear night")
	_check(clear > -85.0 and city.playing, "city audible at sofa")
	_sound.set_daylight(1.0)
	await create_timer(0.9).timeout
	_check(city.volume_linear > 1.3 * night_gain, "daytime traffic increases")
	_sound.set_daylight(0.0)
	_sound.set_weather("rain", 0.15)
	await create_timer(1.0).timeout
	var rain := _sound._outdoors["rain"].left
	var drizzle := rain.volume_linear
	var taps := _sound._patter[0].volume_linear
	_sound.set_weather("rain", 1.0)
	await create_timer(1.0).timeout
	_check(rain.volume_linear > 5 * drizzle and _sound._patter[0].volume_linear > 2 * taps,
		"rain wash and window impacts intensify separately")
	_check(_sound._patter.all(func(pane): return pane.playing), "six active window emitters")
	var seated := await _measure("sofa downpour")
	_listener.position = Vector3(0.6, 1.55, -2.52)
	await create_timer(0.3).timeout
	var closed := await _measure("living window closed")
	_sound.set_window(true, true)
	await create_timer(0.10).timeout
	_check(_sound._city_filter.cutoff_hz > 4500.0, "open window passes treble within 100 ms")
	_check(_sound._window_rail.playing, "manual opening plays the rail")
	await create_timer(1.0).timeout
	var opened := await _measure("living window open")
	_check(seated > clear + 1.0 and closed > seated + 1.0 and opened > closed + 3.0,
		"rain, distance and open window change the actual stereo mix")
	_listener.position = Vector3(7.75, 1.55, -2.5)
	await create_timer(1.0).timeout
	var bedroom := await _measure("bedroom with living window open")
	var bedroom_rain := _sound._outdoors["rain"].bedroom
	_check(bedroom_rain.volume_linear > rain.volume_linear and bedroom < opened - 3.0,
		"bedroom stays sheltered and has local sound")
	_sound.set_mix(0.0, 0.0)
	await create_timer(0.3).timeout
	var quiet := await _measure("environment muted")
	_check(quiet < -100.0, "environment control mutes both windows and the glass")
	_sound.set_mix(0.0, 0.73)
	_sound.set_window(false)
	_check(not _sound._window_rail.playing, "restoring the window makes no mechanical sound")
	_sound.set_landscape("forest")
	_sound.set_weather("snow", 0.7)
	await create_timer(1.8).timeout
	_check(not city.playing and _sound._outdoors["forest"].bedroom.playing, "landscape crossfade completes")
	_check(not rain.playing and not bedroom_rain.playing and _sound._outdoors["wind"].bedroom.playing
		and _sound._patter.all(func(pane): return not pane.playing), "snow leaves no rainfall running")
	_check(not _sound.playing(), "record player stayed idle")
	AudioServer.remove_bus_effect(0, 0)
	var args := OS.get_cmdline_user_args()
	if args.size() == 1:
		await _record_rain(args[0])
	_sound.queue_free()
	_listener.queue_free()
	await create_timer(0.2).timeout
	quit(1 if _failed else 0)


# Optional last argument points to the isolated run directory. Save the
# original stereo engine mix with the default environment level, no gain edits.
func _record_rain(directory: String) -> void:
	_sound.set_landscape("tokyo")
	_sound.set_weather("rain", 0.85)
	_listener.position = Vector3(0.0, 1.08, 0.88)
	await create_timer(1.8).timeout
	var recorder := AudioEffectRecord.new()
	AudioServer.add_bus_effect(0, recorder)
	recorder.set_recording_active(true)
	await create_timer(3.0).timeout
	var approach := create_tween().set_trans(Tween.TRANS_SINE)
	approach.tween_property(_listener, "position", Vector3(0.15, 1.55, -2.20), 3.0)
	await approach.finished
	await create_timer(2.0).timeout
	_sound.set_window(true, true)
	await create_timer(2.0).timeout
	var turn := create_tween().set_trans(Tween.TRANS_SINE)
	turn.tween_property(_listener, "rotation:y", -0.34, 1.4)
	turn.tween_property(_listener, "rotation:y", 0.08, 1.7)
	await turn.finished
	_sound.set_window(false, true)
	await create_timer(3.2).timeout
	recorder.set_recording_active(false)
	var clip := recorder.get_recording()
	AudioServer.remove_bus_effect(0, 0)
	_check(clip != null and clip.stereo and clip.get_length() > 14.0
		and clip.save_to_wav(directory.path_join("rain-window.wav")) == OK, "save rain window stereo preview")
