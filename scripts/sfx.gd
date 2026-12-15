class_name Sfx
extends Node
## Sons gerados por código (sem arquivos de áudio) e um pool de players.

const RATE := 22050

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	for i in 24:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_streams["rifle"] = _make_shot(0.28, 22.0, 0.55, 95.0, 0.35)
	_streams["pistol"] = _make_shot(0.22, 30.0, 0.45, 130.0, 0.5)
	_streams["explosion"] = _make_explosion()
	_streams["hit"] = _make_hit()
	_streams["click"] = _make_click(0.03, 2500.0)
	_streams["reload"] = _make_reload()
	_streams["hurt"] = _make_hurt()
	_streams["groan"] = _make_groan()
	_streams["pickup"] = _make_pickup()
	_streams["whoosh"] = _make_whoosh()

func play(name: String, volume_db := 0.0, pitch_var := 0.08) -> void:
	if not _streams.has(name):
		return
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()

# ---------------- geradores ----------------

func _to_stream(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clamp(samples[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s

func _make_shot(dur: float, decay: float, noise_amt: float, thump_hz: float, lp: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var f := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := randf_range(-1.0, 1.0)
		f = lerp(f, noise, lp)
		var env := exp(-t * decay)
		var thump := sin(TAU * thump_hz * t * (1.0 - t * 1.5)) * exp(-t * 28.0)
		var crack := noise * exp(-t * 90.0) * 0.6
		out[i] = (f * noise_amt * env + thump * 0.9 + crack) * 0.9
	return _to_stream(out)

func _make_explosion() -> AudioStreamWAV:
	var dur := 1.6
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var b := 0.0
	var b2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := randf_range(-1.0, 1.0)
		b = lerp(b, noise, 0.08)
		b2 = lerp(b2, b, 0.15)
		var env := exp(-t * 2.6) * minf(1.0, t * 200.0)
		var rumble := sin(TAU * 45.0 * t) * exp(-t * 3.5)
		var crack := noise * exp(-t * 18.0) * 0.5
		out[i] = (b2 * 3.2 * env + rumble * 0.7 + crack)
	return _to_stream(out)

func _make_hit() -> AudioStreamWAV:
	var n := int(0.09 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var f := 0.0
	for i in n:
		var t := float(i) / RATE
		f = lerp(f, randf_range(-1.0, 1.0), 0.18)
		out[i] = (f * 1.6 + sin(TAU * 160.0 * t) * 0.5) * exp(-t * 45.0)
	return _to_stream(out)

func _make_click(dur: float, hz: float) -> AudioStreamWAV:
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		out[i] = (sin(TAU * hz * t) * 0.5 + randf_range(-0.4, 0.4)) * exp(-t * 160.0)
	return _to_stream(out)

func _make_reload() -> AudioStreamWAV:
	var n := int(0.5 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var v := 0.0
		for c in [0.0, 0.28]:
			var tt: float = t - c
			if tt >= 0.0:
				v += (sin(TAU * 1800.0 * tt) * 0.4 + randf_range(-0.5, 0.5)) * exp(-tt * 120.0)
		out[i] = v
	return _to_stream(out)

func _make_hurt() -> AudioStreamWAV:
	var n := int(0.25 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var f := 0.0
	for i in n:
		var t := float(i) / RATE
		f = lerp(f, randf_range(-1.0, 1.0), 0.1)
		out[i] = (f * 2.0 + sin(TAU * 90.0 * t)) * exp(-t * 14.0) * 0.8
	return _to_stream(out)

func _make_groan() -> AudioStreamWAV:
	var dur := 0.9
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var ph := 0.0
	var f := 0.0
	for i in n:
		var t := float(i) / RATE
		var hz := 95.0 + sin(t * 9.0) * 8.0 - t * 25.0
		ph += hz / RATE
		var saw := (fmod(ph, 1.0) * 2.0 - 1.0)
		f = lerp(f, saw + randf_range(-0.3, 0.3), 0.12)
		var env := sin(PI * t / dur)
		out[i] = f * env * 0.9
	return _to_stream(out)

func _make_pickup() -> AudioStreamWAV:
	var n := int(0.18 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var hz := 660.0 if t < 0.08 else 990.0
		out[i] = sin(TAU * hz * t) * 0.4 * exp(-fmod(t, 0.08) * 20.0)
	return _to_stream(out)

func _make_whoosh() -> AudioStreamWAV:
	var dur := 0.45
	var n := int(dur * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var f := 0.0
	for i in n:
		var t := float(i) / RATE
		f = lerp(f, randf_range(-1.0, 1.0), 0.05 + 0.2 * t / dur)
		out[i] = f * sin(PI * t / dur) * 1.4
	return _to_stream(out)
