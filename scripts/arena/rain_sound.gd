class_name RainSound
extends Node
## O som da chuva com os áudios do dono: moderada (fases 3 a 5), forte (6 e começo da 7) e parando (o fim, na 7). Quem
## manda é a mesma força das gotas. Tocadores próprios, fora do Sfx, para nenhum outro som tomar o lugar deles; param
## junto com o jogo (Esc e loja). Receita dos arquivos: saidas/chuva/_como_foi_feito.

const MODERATE := preload("res://assets/sounds/rain_moderate_1.ogg")
const HEAVY := preload("res://assets/sounds/rain_heavy_1.ogg")
const STOPPING := preload("res://assets/sounds/rain_stopping_1.ogg")
const MODERATE_AT := 0.5 # força em que só a moderada toca
const HEAVY_AT := 0.8 # força em que só a forte toca
const MODERATE_DB := -22.0 # volume da moderada (o som sai perto de -44 dB)
const HEAVY_DB := -18.8 # da forte na força 0,8 (perto de -41,5 dB)
const HEAVY_FULL_DB := -18.0 # da forte na força 1 (perto de -40,7 dB)
# da "parando": o arquivo começa forte com o volume ainda subindo e vai caindo; quando ela fica só, já está fraco
const STOPPING_DB := -12.0
const TAIL_TIME := 6.0 # s em que o gotejar se apaga depois da última gota
const HUSH_TIME := 1.0 # s para calar quando o soldado morre
const SILENT := 0.0001 # abaixo desta amplitude o tocador para

var strength := 0.0
var _drain_t := -1.0 # s desde que a chuva começou a parar; negativo = não está parando
var _drain_time := 0.0 # s que as gotas levam para sumir
var _hush := 1.0 # 1 = normal; cai até 0 quando o soldado morre
var _hushing := false
var _moderate: AudioStreamPlayer
var _heavy: AudioStreamPlayer
var _stopping: AudioStreamPlayer

func build() -> void:
	_moderate = _player("Moderate", MODERATE, true)
	_heavy = _player("Heavy", HEAVY, true)
	_stopping = _player("Stopping", STOPPING, false)

## Amplitude da moderada (x) e da forte (y) para uma força. Na passagem as duas somam em potência, sem buraco.
static func gains(v: float) -> Vector2:
	if v <= Rain.HIDDEN:
		return Vector2.ZERO
	var across := clampf((v - MODERATE_AT) / (HEAVY_AT - MODERATE_AT), 0.0, 1.0) * PI / 2.0
	var top := clampf((v - HEAVY_AT) / (1.0 - HEAVY_AT), 0.0, 1.0)
	return Vector2(db_to_linear(MODERATE_DB) * cos(across) * minf(v / MODERATE_AT, 1.0),
			db_to_linear(lerpf(HEAVY_DB, HEAVY_FULL_DB, top)) * sin(across))

func set_strength(v: float) -> void:
	strength = v
	_update()

## A chuva vai parar em `time` segundos: a forte cai junto com as gotas e a "parando" cresce por baixo.
func drain(time: float) -> void:
	_drain_t = 0.0
	_drain_time = time
	_update()

## O soldado morreu: cala aos poucos (a cena recarregada começa de novo).
func hush() -> void:
	_hushing = true

## Hora posta de uma vez (fase nova, loja, cena final): esquece o sumiço e a morte.
func reset() -> void:
	_drain_t = -1.0
	_hush = 1.0
	_hushing = false
	for p in [_moderate, _heavy, _stopping]:
		p.stop()

## Só o sumiço e a morte têm tempo próprio, contado em tempo de jogo (o nó para na pausa).
func _process(delta: float) -> void:
	var dying := _hushing and _hush > 0.0
	var draining := _drain_t >= 0.0 and _drain_t < _drain_time + TAIL_TIME and not _hushing # acabado o gotejar, para
	if not dying and not draining:
		return
	if dying:
		_hush = maxf(0.0, _hush - delta / HUSH_TIME)
	if draining:
		_drain_t += delta
	_update()

func _update() -> void:
	var g := gains(strength)
	var tail := 0.0
	if _drain_t >= 0.0: # parando: a moderada não volta no caminho para baixo
		g = Vector2(0.0, db_to_linear(HEAVY_FULL_DB) * strength)
		var fade := 1.0 - clampf((_drain_t - _drain_time) / TAIL_TIME, 0.0, 1.0)
		tail = db_to_linear(STOPPING_DB) * sin((1.0 - strength) * PI / 2.0) * fade
	_set_layer(_moderate, g.x * _hush, 0.0)
	_set_layer(_heavy, g.y * _hush, 0.0)
	_set_layer(_stopping, tail * _hush, maxf(_drain_t, 0.0))

func _set_layer(p: AudioStreamPlayer, gain: float, from: float) -> void:
	if gain < SILENT:
		p.stop()
		return
	p.volume_db = linear_to_db(gain)
	if not p.playing and not p.stream_paused: # guardado pela pausa não recomeça
		p.play(from)
		if not can_process(): # a fase trocada com o jogo parado não pode soltar o som
			p.stream_paused = true

func _player(label: String, stream: AudioStreamOggVorbis, loops: bool) -> AudioStreamPlayer:
	stream.loop = loops
	var p := AudioStreamPlayer.new()
	p.name = label
	p.stream = stream
	add_child(p)
	return p
