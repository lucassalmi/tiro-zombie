class_name Sfx
extends Node
## Sons do jogo: carrega os arquivos de assets/sounds (nome_1.ogg, nome_2.ogg, ...)
## e toca uma variação aleatória. Usa um pool de players para vários sons ao mesmo tempo.

signal played(name: String, positional: bool)

const DIR := "res://assets/sounds"
const POOL_SIZE := 24
const POOL_3D_SIZE := 16
const STEP_POOL_SIZE := 3 # os passos (step_*) têm os deles: no rodízio comum cortariam a cauda dos tiros
## Quantos sons do mesmo nome podem tocar juntos em 3D (o resto não toca, para a horda não virar barulheira).
const MAX_VOICES := {"groan": 4, "zombie_hurt": 3}
const DEFAULT_MAX_VOICES := 6
const CEILING_DB := -1.0 # teto do volume geral: muitos sons juntos nunca estouram no fone

var _streams := {}  ## nome -> Array[AudioStream]
var _last := {}  ## nome -> última variação tocada (para não repetir em sequência)
var _warned := {}  ## nomes desconhecidos que já avisamos
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _step_pool: Array[AudioStreamPlayer] = []
var _step_next := 0
var _pool3d: Array[AudioStreamPlayer3D] = []
var _next3d := 0
var _voice_name := {}  ## player 3D -> nome do som que ele está tocando

func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	for i in STEP_POOL_SIZE:
		var ps := AudioStreamPlayer.new()
		ps.bus = "Master"
		add_child(ps)
		_step_pool.append(ps)
	for i in POOL_3D_SIZE:
		var p3 := AudioStreamPlayer3D.new()
		p3.bus = "Master"
		p3.unit_size = 8.0
		p3.max_distance = 32.0
		p3.process_mode = Node.PROCESS_MODE_PAUSABLE # pausa junto com o jogo (o resto do Sfx não pausa)
		add_child(p3)
		_pool3d.append(p3)
	ensure_limiter()
	_load_sounds()

## Põe um limitador no volume geral, uma vez só (a cena recarrega a cada morte).
static func ensure_limiter() -> void:
	var bus := AudioServer.get_bus_index("Master")
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectHardLimiter:
			return
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = CEILING_DB
	AudioServer.add_bus_effect(bus, limiter)

func _load_sounds() -> void:
	for f in ResourceLoader.list_directory(DIR):
		if not f.ends_with(".ogg"):
			continue
		var base := f.get_basename()
		var cut := base.rfind("_")
		if cut <= 0 or not base.substr(cut + 1).is_valid_int():
			push_warning("Som com nome fora do padrão <nome>_<n>.ogg: " + f)
			continue
		var stream := load(DIR.path_join(f)) as AudioStream
		if stream == null:
			push_warning("Não consegui carregar o som: " + f)
			continue
		var nm := base.substr(0, cut)
		if not _streams.has(nm):
			_streams[nm] = []
		_streams[nm].append(stream)

func has_sound(name: String) -> bool:
	return _streams.has(name)

## Variação aleatória do som; nunca a mesma duas vezes seguidas quando há 2 ou mais.
func pick(name: String) -> AudioStream:
	if not _streams.has(name):
		_warn_unknown(name)
		return null
	var list: Array = _streams[name]
	if list.size() == 1:
		return list[0]
	var s: AudioStream = list[randi() % list.size()]
	while s == _last.get(name):
		s = list[randi() % list.size()]
	_last[name] = s
	return s

func play(name: String, volume_db := 0.0, pitch_var := 0.08) -> void:
	var s := pick(name)
	if s == null:
		return
	var p: AudioStreamPlayer
	if name.begins_with("step_"):
		p = _step_pool[_step_next]
		_step_next = (_step_next + 1) % _step_pool.size()
	else:
		p = _pool[_next]
		_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()
	played.emit(name, false)

## Som com posição no mundo (zumbis): sai mais alto e para o lado de onde vem.
func play_at(name: String, pos: Vector3, volume_db := 0.0, pitch_var := 0.1) -> void:
	if not _streams.has(name):
		_warn_unknown(name)
		return
	if voices(name) >= MAX_VOICES.get(name, DEFAULT_MAX_VOICES):
		return
	var p := _free_player_3d()
	p.stream = pick(name)
	p.global_position = pos
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	_voice_name[p] = name
	p.play()
	played.emit(name, true)

## Quantos sons 3D com esse nome estão tocando agora.
func voices(name: String) -> int:
	var n := 0
	for p in _pool3d:
		if p.playing and _voice_name.get(p) == name:
			n += 1
	return n

func _free_player_3d() -> AudioStreamPlayer3D:
	for i in _pool3d.size():
		var p := _pool3d[(_next3d + i) % _pool3d.size()]
		if not p.playing:
			_next3d = (_next3d + i + 1) % _pool3d.size()
			return p
	var stolen := _pool3d[_next3d]  # todos ocupados: pega o mais antigo
	_next3d = (_next3d + 1) % _pool3d.size()
	return stolen

func _warn_unknown(name: String) -> void:
	if not _warned.has(name):
		_warned[name] = true
		push_warning("Som desconhecido (sem arquivo em %s): %s" % [DIR, name])
