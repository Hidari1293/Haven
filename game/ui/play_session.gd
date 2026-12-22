extends Control

# Per-key voices keep chord releases and hi-hat choking independent of input framerate.
const TYPES := {"DrumKit":"kit", "StudioBench":"piano", "MixChair":"synth", "MarcusMillerStyleBass":"bass"}
const LABEL := {"kit":"架子鼓","piano":"电钢琴","synth":"合成键盘","bass":"四弦贝斯"}
const NOTES := "AWSEDFTGYHUJKOLP;"
const PADS := "ASDFGHJK"
const NAMES := ["底鼓","军鼓","高嗵","低嗵","闭镲","开镲","叮叮镲","碎音镲"]
const TONES := ["C","C♯","D","D♯","E","F","F♯","G","G♯","A","A♯","B"]
const LOW := {"bass":28,"piano":21,"synth":36}
const HIGH := {"bass":72,"piano":108,"synth":96}
const ROOT := {"bass":28,"piano":60,"synth":60}
const CREAM := Color("f3dfbf")
const AMBER := Color("ffb66e")
const COAL := Color("241d1b")
var home: HavenHome
var kind := ""
var origin := Vector3.ZERO
var base := 60
var held := {}
var sustained: Array[AudioStreamPlayer3D] = []
var voices: Array[AudioStreamPlayer3D] = []
var samples := {}
var fades := {}
var zones: Array[Rect2] = []
var pedal := false
var pointer := -1
var cursor := 0
var host: Node3D
var old_pitch := 0.0
var old_yaw := 0.0


func setup(world: HavenHome) -> void:
	home = world
	var layer := CanvasLayer.new()
	layer.layer = 18
	world.add_child(layer)
	layer.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()
	var bus := world.sound._create_bus(&"Haven Session")
	AudioServer.set_bus_send(bus,&"Haven Music")
	if AudioServer.get_bus_effect_count(bus)==0:
		var limit := AudioEffectHardLimiter.new()
		limit.ceiling_db = -3.0
		AudioServer.add_bus_effect(bus,limit)
	for i in 20:
		var voice := AudioStreamPlayer3D.new()
		voice.bus = &"Haven Session"
		voice.unit_size = 1.55
		voice.max_distance = 14
		voice.panning_strength = 0.46
		home.add_child(voice)
		voices.append(voice)

func begin(id: String, body: Node3D) -> void:
	if not TYPES.has(id) or visible:
		return
	kind = TYPES[id]
	host = body
	base = ROOT.get(kind,0)
	origin = body.global_position + Vector3.UP*(0.86 if body.global_position.y<0.4 else 0.10)
	old_pitch = home.player.pitch
	old_yaw = home.player.yaw
	if home.player.seated:
		home.player.pitch = -0.49 if kind != "synth" else -0.29
		home.player.yaw = home.room.seats[home.player.seat_id].global_rotation.y
		if kind in ["piano","synth"]:
			origin -= Basis(Vector3.UP,home.player.yaw).z * (0.66 if kind=="piano" else 0.93)
	home.player.enabled = false
	home.overlay.hide()
	if not home.arguments.has("evidence-dir"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show()
	queue_redraw()

func finish() -> void:
	if not visible:
		return
	_clear()
	hide()
	home.player.pitch = old_pitch
	home.player.yaw = old_yaw
	home.player.enabled = true
	home.overlay.visible = home._show_hud
	home._restore_mouse()
	kind = ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and visible and is_inside_tree():
		finish()

func _clear() -> void:
	pedal = false
	pointer = -1
	for index in held.keys():
		release(index)
	for voice in voices:
		if voice.playing:
			_fade(voice)
	sustained.clear()

func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			pointer = _locate(event.position)
			if pointer >= 0:
				strike(pointer,event.shift_pressed)
		elif pointer >= 0:
			release(pointer)
			pointer = -1
	elif event is InputEventMouseMotion and pointer >= 0:
		var next := _locate(event.position)
		if next >= 0 and next != pointer:
			release(pointer)
			pointer = next
			strike(pointer,event.shift_pressed)
	elif event is InputEventKey:
		var code: int = event.keycode if event.physical_keycode == 0 else event.physical_keycode
		if code in [KEY_F10,KEY_F11]:
			return false
		if event.echo:
			return true
		if event.pressed and code in [KEY_ESCAPE,KEY_TAB]:
			finish()
		elif kind != "kit" and code == KEY_SPACE:
			pedal = event.pressed
			if not pedal:
				for voice in sustained:
					_fade(voice)
				sustained.clear()
			queue_redraw()
		elif kind != "kit" and event.pressed and code in [KEY_Z,KEY_X]:
			_clear()
			base = clampi(base+(-12 if code==KEY_Z else 12),LOW[kind],HIGH[kind]-NOTES.length()+1)
			queue_redraw()
		elif code >= 32 and code < 127:
			var index := (PADS if kind=="kit" else NOTES).find(String.chr(code))
			if index >= 0:
				if event.pressed:
					strike(index,event.shift_pressed)
				else:
					release(index)
	return true

func _locate(point: Vector2) -> int:
	for black in [true,false]:
		for i in zones.size():
			if _black(i)==black and zones[i].has_point(point):
				return i
	return -1

func strike(index: int, accent := false) -> void:
	if held.has(index):
		return
	var note := base+index
	var anchor := index
	if kind != "kit":
		var start := int(LOW[kind])
		anchor = start+6*mini(roundi((note-start)/6.0),floori((HIGH[kind]-start)/6.0))
	var path := "res://assets/session/%s_%d.wav"%[kind,anchor]
	if not samples.has(path):
		samples[path] = load(path)
	if kind=="kit" and index in [4,5]:
		for old in voices:
			if old.playing and old.get_meta("hat",false):
				_fade(old)
	var v := voices[cursor]
	cursor = (cursor+1)%voices.size()
	if fades.has(v):
		fades[v].kill()
		fades.erase(v)
	sustained.erase(v)
	for key in held.keys():
		if held[key]==v:
			held.erase(key)
	v.stop()
	v.stream = samples[path]
	v.set_meta("hat",kind=="kit" and index in [4,5])
	v.position = origin
	v.pitch_scale = pow(2.0,(note-anchor)/12.0)
	v.volume_db = (-13.0 if kind=="kit" else -14.0) + (3.0 if accent else 0.0)
	v.play()
	held[index] = v
	_motion(note,true)
	queue_redraw()

func release(index: int) -> void:
	if not held.has(index):
		return
	var voice: AudioStreamPlayer3D = held[index]
	held.erase(index)
	if kind!="kit":
		if pedal:
			sustained.append(voice)
		else:
			_fade(voice)
	_motion(base+index,false)
	queue_redraw()

func _fade(v: AudioStreamPlayer3D) -> void:
	if fades.has(v) or not v.playing:
		return
	var tw := create_tween()
	fades[v] = tw
	tw.tween_property(v,"volume_db",-65.0,0.16 if kind=="piano" else 0.085)
	tw.tween_callback(v.stop)
	tw.tween_callback(func(): fades.erase(v))

func _motion(note: int, down: bool) -> void:
	if kind in ["piano","synth"]:
		var keys: Array = home.room.music_room.keybeds[kind]
		var slot := note-21 if kind=="piano" else note-base+posmod(base-48,12)+2
		if slot < keys.size():
			var key: Node3D = keys[slot]
			key.position.y = key.get_meta("rest_y") - (0.009 if down else 0.0)
	elif kind=="kit" and down:
		var part := host.find_child("Strike%d"%note,true,false) as Node3D
		if part:
			if part.has_meta("motion"):
				var last: Tween = part.get_meta("motion")
				if last.is_valid():
					last.kill()
			var tw := create_tween()
			part.set_meta("motion",tw)
			if note>=4:
				part.rotation.z = 0.09
				tw.tween_property(part,"rotation:z",0.0,0.39).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			else:
				part.scale.y = 0.985
				tw.tween_property(part,"scale:y",1.0,0.11)

func _black(index: int) -> bool:
	return kind!="kit" and (base+index)%12 in [1,3,6,8,10]

func _text(at: Vector2, label: String, px: int, tint: Color, width: float, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	draw_string(ThemeDB.fallback_font,at,label,align,width,px,tint)

func _draw() -> void:
	if kind.is_empty():
		return
	var kit := kind=="kit"
	var keys := PADS if kit else NOTES
	var w := minf(1350,size.x-60)
	var x := (size.x-w)/2
	var y := size.y-295
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.09,0.066,0.058,0.95)
	panel.set_corner_radius_all(24)
	draw_style_box(panel,Rect2(x-22,y-56,w+44,314))
	var heading := str(LABEL[kind])
	if not kit:
		if kind=="bass" and not held.is_empty():
			var pitch: int = base+held.keys().back()
			var string := clampi(floori((pitch-28)/5.0),0,3)
			heading += "    %s 弦   %d 品"%[["E","A","D","G"][string],pitch-28-5*string]
		heading += "    "+TONES[base%12]+str(floori(base/12.0)-1)
		if pedal:
			heading += "    延音"
	_text(Vector2(x,y-13),heading,30,AMBER,w,HORIZONTAL_ALIGNMENT_LEFT)
	_text(Vector2(x,y-14),"Tab / Esc    退出演奏",24,CREAM,w,HORIZONTAL_ALIGNMENT_RIGHT)
	zones.resize(keys.length())
	var natural := 0
	for i in keys.length():
		if not _black(i):
			natural += 1
	var step := w/natural
	var margin := 0.31 if _black(0) or _black(keys.length()-1) else 0.0
	step = w/(natural+2*margin)
	var col := margin
	for i in keys.length():
		var black := _black(i)
		zones[i] = Rect2(x+step*(col-0.31 if black else col)+2,y,step*(0.62 if black else 1.0)-4,106 if black else 182)
		if not black:
			col += 1
	for black in [false,true]:
		for i in keys.length():
			if black!=_black(i):
				continue
			var r := zones[i]
			var dark: bool = black or kit
			var tint := CREAM if dark and not held.has(i) else COAL
			draw_rect(r,AMBER if held.has(i) else (Color("47352d") if kit else (COAL if black else CREAM)))
			_text(Vector2(r.position.x,r.end.y-18),keys[i],27,tint,r.size.x)
			var note := base+i
			_text(r.position+Vector2(0,39),NAMES[i] if kit else TONES[note%12]+str(floori(note/12.0)-1),22,tint,r.size.x)
	var help := "按键或点击演奏     Shift 加重" + ("" if kit else "     Z / X 移调     空格延音")
	_text(Vector2(x,y+230),help,25,CREAM,w)

