extends SceneTree

const RATE := 48000
const CASES := [[0.1, true], [0.1, false], [0.3, true], [1.0, true], [3.0, true]]   # [release seconds, hot phase]
const OFFSETS := [0.5, 3.0, 8.0]   # seconds after release + the drop at which a 0.25 s window is measured

var ci := 0
var bus := -1
var pre: AudioEffectCapture
var post: AudioEffectCapture
var player: AudioStreamPlayer
var t := 0.0
var phase := 0
var wi := 0
var win_open := false
var line := ""
var started := false

func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	var d := AudioEffectHardLimiter.new()
	print("REPRO godot=%s mix_rate=%d defaults: ceiling_db=%.2f release=%.2f pre_gain_db=%.2f" % [Engine.get_version_info().string, AudioServer.get_mix_rate(), d.ceiling_db, d.release, d.pre_gain_db])
	player = AudioStreamPlayer.new()
	player.stream = _tone()
	root.add_child(player)   # the first case starts on the first frame, once the player is inside the tree

func _tone() -> AudioStreamWAV:
	var n := RATE   # 1 s, 440 whole cycles: a seamless loop
	var data := PackedByteArray()
	data.resize(n * 4)
	for i in n:
		var v := int(round(0.5 * 32767.0 * sin(TAU * 440.0 * i / RATE)))
		data.encode_s16(i * 4, v)
		data.encode_s16(i * 4 + 2, v)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.stereo = true
	w.mix_rate = RATE
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = n
	return w

func _start_case() -> void:
	var release: float = CASES[ci][0]
	var hot: bool = CASES[ci][1]
	if bus >= 0:
		AudioServer.remove_bus(bus)
	AudioServer.add_bus()
	bus = AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, "Lim%d" % ci)
	AudioServer.set_bus_send(bus, "Master")
	pre = AudioEffectCapture.new()
	pre.buffer_length = 1.0
	var lim := AudioEffectHardLimiter.new()
	lim.ceiling_db = -1.0
	lim.release = release
	post = AudioEffectCapture.new()
	post.buffer_length = 1.0
	AudioServer.add_bus_effect(bus, pre, 0)
	AudioServer.add_bus_effect(bus, lim, 1)
	AudioServer.add_bus_effect(bus, post, 2)
	player.stop()
	player.bus = AudioServer.get_bus_name(bus)
	player.volume_db = 12.0 if hot else -6.0   # the 0.5-amplitude tone: +12 dB peaks at +6 dBFS, -6 dB at -12 dBFS
	player.play()
	t = 0.0
	phase = 0
	wi = 0
	win_open = false
	line = "REPRO release=%.1f s limited_first=%s" % [release, hot]

func _process(delta: float) -> bool:
	if not started:
		started = true
		_start_case()
		return false
	t += delta
	var release: float = CASES[ci][0]
	var hot: bool = CASES[ci][1]
	if phase == 0:
		if hot and t >= 0.3 and not win_open:
			pre.clear_buffer()
			post.clear_buffer()
			win_open = true
		if t >= 1.0:
			if hot:
				line += " | during: in %+.2f dBFS, out %+.2f dBFS" % [_peak_db(pre), _peak_db(post)]
			player.volume_db = -6.0
			phase = 1
			t = 0.0
			win_open = false
		return false
	if wi < OFFSETS.size():
		var at: float = release + OFFSETS[wi]
		if not win_open and t >= at:
			pre.clear_buffer()
			post.clear_buffer()
			win_open = true
		elif win_open and t >= at + 0.25:
			var a := _rms(pre)
			var b := _rms(post)
			line += " | %.1f s after the drop: out/in %+.3f dB" % [at, 20.0 * log(b / a) / log(10.0)]
			win_open = false
			wi += 1
		return false
	print(line)
	ci += 1
	if ci >= CASES.size():
		player.stop()
		print("REPRO DONE")
		quit(0)
	else:
		_start_case()
	return false

func _frames(cap: AudioEffectCapture) -> PackedVector2Array:
	return cap.get_buffer(cap.get_frames_available())

func _rms(cap: AudioEffectCapture) -> float:
	var buf := _frames(cap)
	var s := 0.0
	for f in buf:
		s += f.x * f.x
	return sqrt(s / max(1, buf.size()))

func _peak_db(cap: AudioEffectCapture) -> float:
	var buf := _frames(cap)
	var p := 0.0
	for f in buf:
		p = max(p, abs(f.x))
	return 20.0 * log(max(p, 1e-9)) / log(10.0)
