class_name RainSound
extends AudioStreamPlayer
## O som da chuva, feito por código: chiado filtrado com gotas soltas, num laço sem emenda. Tocador próprio, filho da
## Rain: fica fora do Sfx, para nenhum outro som tomar o lugar dele, e para junto com o jogo (Esc e loja).

const RATE := 22050
const SECONDS := 6
const FILE_DB := -24.0 # força (RMS) do som guardado; sobra para as gotas sem estourar
const FULL_DB := -29.0 # volume na força 1: fica em -51 dB, uns 30 dB abaixo do tiro da M4 e abaixo dos passos
const HIGH_HZ := 500.0 # abaixo disto o chiado some (senão vira ronco)
const LOW_HZ := 3800.0 # acima disto também (senão chia como rádio)
const DROPLETS := 420 # gotas soltas no laço inteiro
const SEED := 57

static var _stream: AudioStreamWAV # feito uma vez: a cena recarrega a cada morte

## A força da chuva manda no volume; sem chuva, nada toca.
func set_strength(v: float) -> void:
	if v <= Rain.HIDDEN:
		stop()
		return
	volume_db = FULL_DB + linear_to_db(v)
	if not playing:
		play()
		if not can_process(): # a fase trocada com o jogo parado não pode soltar o som
			stream_paused = true

static func make_stream() -> AudioStreamWAV:
	if _stream != null:
		return _stream
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var n := RATE * SECONDS
	var noise := PackedFloat32Array()
	noise.resize(n)
	for i in n:
		noise[i] = rng.randf_range(-1.0, 1.0)
	# o chiado: um passa-alta e dois passa-baixa. A primeira volta só assenta os filtros, a segunda é a que fica:
	# assim o fim já emenda no começo
	var keep := exp(-TAU * HIGH_HZ / RATE)
	var soft := 1.0 - exp(-TAU * LOW_HZ / RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var last := 0.0
	var high := 0.0
	var low1 := 0.0
	var low2 := 0.0
	for turn in 2:
		for i in n:
			high = keep * (high + noise[i] - last)
			last = noise[i]
			low1 += soft * (high - low1)
			low2 += soft * (low1 - low2)
			out[i] = low2
	# vaivém leve, com um número inteiro de voltas no laço
	for i in n:
		var t := TAU * float(i) / n
		out[i] *= 1.0 + 0.10 * sin(t * 2.0) + 0.06 * sin(t * 5.0 + 1.7)
	var level := _rms(out)
	# as gotas soltas: estalinhos curtos que morrem depressa; a que passa do fim continua no começo
	for d in DROPLETS:
		var at := rng.randi_range(0, n - 1)
		var long := rng.randi_range(RATE / 400, RATE / 90)
		var step := TAU * rng.randf_range(1200.0, 3600.0) / RATE
		var loud := level * rng.randf_range(0.6, 2.2)
		for i in long:
			var fall := 1.0 - float(i) / long
			out[(at + i) % n] += loud * fall * fall * sin(step * i)
	var gain := db_to_linear(FILE_DB) / _rms(out)
	var data := PackedByteArray()
	data.resize((n + 4) * 2) # quatro amostras a mais, iguais às do começo: a leitura da emenda passa do fim
	for i in n + 4:
		data.encode_s16(i * 2, roundi(clampf(out[i % n] * gain, -1.0, 1.0) * 32767.0))
	_stream = AudioStreamWAV.new()
	_stream.format = AudioStreamWAV.FORMAT_16_BITS
	_stream.mix_rate = RATE
	_stream.data = data
	_stream.loop_begin = 0
	_stream.loop_end = n
	_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	return _stream

static func _rms(x: PackedFloat32Array) -> float:
	var sum := 0.0
	for v in x:
		sum += v * v
	return sqrt(sum / x.size())
