class_name Sfx
extends Node
## Sons do jogo: carrega os arquivos de assets/sounds (nome_1.ogg, nome_2.ogg, ...)
## e toca uma variação aleatória. Usa um pool de players para vários sons ao mesmo tempo.

signal played(name: String, positional: bool)

const DIR := "res://assets/sounds"
const POOL_SIZE := 24

var _streams := {}  ## nome -> Array[AudioStream]
var _last := {}  ## nome -> última variação tocada (para não repetir em sequência)
var _warned := {}  ## nomes desconhecidos que já avisamos
var _pool: Array[AudioStreamPlayer] = []
var _next := 0

func _ready() -> void:
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		add_child(p)
		_pool.append(p)
	_load_sounds()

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
	var p := _pool[_next]
	_next = (_next + 1) % _pool.size()
	p.stream = s
	p.volume_db = volume_db
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()
	played.emit(name, false)

func _warn_unknown(name: String) -> void:
	if not _warned.has(name):
		_warned[name] = true
		push_warning("Som desconhecido (sem arquivo em %s): %s" % [DIR, name])
