class_name Reloader
extends RefCounted
## A sequência de uma recarga, passo a passo. Lógica pura: quem toca som e mexe na munição é o Player.

## Em que ponto de cada passo (fração) sai o barulho dele.
const SOUND_AT := {"mag_out": 0.4, "mag_in": 0.8, "bolt": 0.4, "shell": 0.5, "pump": 0.3}
## Como o tempo de recarga de um pente se divide.
const MAG_PARTS := {"mag_out": 0.25, "pouch": 0.35, "mag_in": 0.25, "back": 0.15}
const SHELL_BACK := 0.1 # a mão voltando para a bomba depois dos cartuchos
const EPS := 0.000001

var _steps: Array[String] = []
var _times: Array[float] = []
var _i := 0
var _t := 0.0 # quanto já passou do passo atual
var _sounded := false
var _shells := false # cartucho a cartucho: dá para interromper

## Monta os passos; falso (e parado) se o pente está cheio ou não há reserva (reserva < 0 é infinita).
func start(w: Dictionary, ammo: int, reserve: int) -> bool:
	cancel()
	if ammo >= w["mag"] or reserve == 0:
		return false
	_shells = w["kind"] == "shotgun"
	if _shells:
		_plan_shells(w, ammo, reserve)
	else:
		_plan_mag(w, ammo)
	return true

func active() -> bool:
	return _i < _steps.size()

func step() -> String:
	return _steps[_i] if active() else ""

func step_progress() -> float:
	return _t / _times[_i] if active() else 0.0

## De 0 a 1 na recarga toda; 1 depois de terminar, 0 parada ou cancelada.
func progress() -> float:
	var total := 0.0
	var done := _t
	for k in _times.size():
		total += _times[k]
		if k < _i:
			done += _times[k]
	return 0.0 if total <= 0.0 else minf(done / total, 1.0)

## Escopeta: termina o cartucho em andamento e larga os que faltam (a bomba e a volta ficam).
## Um cartucho que nem começou também é largado.
func interrupt() -> void:
	if not _shells:
		return
	var first := _i if _t <= 0.0 else _i + 1
	for k in range(_steps.size() - 1, first - 1, -1):
		if _steps[k] == "shell":
			_steps.remove_at(k)
			_times.remove_at(k)

func cancel() -> void:
	_steps.clear()
	_times.clear()
	_i = 0
	_t = 0.0
	_sounded = false

## Anda o tempo e conta o que aconteceu, em ordem: "sound:<passo>" (hora do barulho) e "<passo>" (terminou).
func tick(delta: float) -> PackedStringArray:
	var out := PackedStringArray()
	while active():
		var name := _steps[_i]
		var used := minf(delta, _times[_i] - _t)
		_t += used
		delta -= used
		if not _sounded and SOUND_AT.has(name) and _t >= SOUND_AT[name] * _times[_i] - EPS:
			_sounded = true
			out.append("sound:" + name)
		if _t < _times[_i] - EPS:
			break
		out.append(name)
		_i += 1
		_t = 0.0
		_sounded = false
	return out

func _add(name: String, time: float) -> void:
	_steps.append(name)
	_times.append(time)

func _plan_mag(w: Dictionary, ammo: int) -> void:
	for name in MAG_PARTS:
		if name == "back" and ammo <= 0: # arma vazia: puxa o ferrolho antes de voltar a mão
			_add("bolt", w["bolt_time"])
		_add(name, w["reload"] * MAG_PARTS[name])

func _plan_shells(w: Dictionary, ammo: int, reserve: int) -> void:
	var n: int = w["mag"] - ammo
	if reserve > 0:
		n = mini(n, reserve)
	for k in n:
		_add("shell", w["shell_time"])
	if ammo <= 0:
		_add("pump", w["pump_time"])
	_add("back", SHELL_BACK)
