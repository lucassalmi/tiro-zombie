class_name LampFlicker
extends RefCounted
## A falha de uma lâmpada: de tempos em tempos a luz cai para perto de zero por um instante e volta. É a mesma conta
## para o poste da arena e para a lâmpada do túnel. `step()` devolve a fração da luz: 1,0 acesa; na falha, um valor de 0
## a `low_max` (o mesmo a falha toda).

var failures := 0 # quantas falhas já começaram

var _gap_min: float
var _gap_max: float
var _burst_min: float
var _burst_max: float
var _low_max: float
var _clock := 0.0
var _next := 0.0 # a hora da próxima falha
var _end := 0.0 # a hora em que a falha de agora acaba
var _low := 1.0

func _init(gap_min: float, gap_max: float, burst_min: float, burst_max: float, low_max: float) -> void:
	_gap_min = gap_min
	_gap_max = gap_max
	_burst_min = burst_min
	_burst_max = burst_max
	_low_max = low_max
	_next = randf_range(gap_min, gap_max)

func step(delta: float) -> float:
	_clock += delta
	if _clock >= _next and _clock >= _end:
		_end = _clock + randf_range(_burst_min, _burst_max)
		_next = _end + randf_range(_gap_min, _gap_max)
		_low = randf_range(0.0, _low_max)
		failures += 1
	return _low if _clock < _end else 1.0
