extends "res://tools/tests/test_base.gd"
## A sequência da recarga de cada tipo de arma (lógica pura, sem cena).

var _sounds_at := {} # "sound:x" -> segundo em que saiu

## Roda até o fim, em passos de 10 ms, e devolve os acontecimentos.
func _run(r: Reloader) -> Array[String]:
	var out: Array[String] = []
	var t := 0.0
	var last := 0.0
	_sounds_at = {}
	while r.active() and t < 20.0:
		t += 0.01
		for e in r.tick(0.01):
			out.append(e)
			if e.begins_with("sound:") and not _sounds_at.has(e):
				_sounds_at[e] = t
		check(r.progress() >= last - 0.0001, "o progresso nunca diminui")
		last = r.progress()
	_total = t
	return out

var _total := 0.0

func _list(events: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	out.assign(events)
	return out

func _steps(events: Array[String]) -> Array:
	return events.filter(func(e: String) -> bool: return not e.begins_with("sound:"))

## Começa a recarga, roda até o fim e confere os passos e o tempo total.
func _case(id: String, ammo: int, reserve: int, steps: Array, total: float, what: String) -> Array[String]:
	var r := Reloader.new()
	check(r.start(Weapons.TABLE[id], ammo, reserve), "%s: começa" % what)
	var events := _run(r)
	check(_steps(events) == steps, "%s: passos %s" % [what, _steps(events)])
	check(absf(_total - total) <= 0.02, "%s: leva %.2f s (%.2f)" % [what, total, _total])
	check(not r.active() and r.step() == "" and is_equal_approx(r.progress(), 1.0), "%s: termina parada, progresso 1" % what)
	return events

func _initialize() -> void:
	_check_mags()
	_check_shells()
	_check_control()
	finish()

func _check_mags() -> void:
	_case("rifle", 10, 100, ["mag_out", "pouch", "mag_in", "back"], 1.9, "M4 com 10")
	var empty := _case("rifle", 0, 100, ["mag_out", "pouch", "mag_in", "bolt", "back"], 2.3, "M4 vazia")
	check(empty == ["sound:mag_out", "mag_out", "pouch", "sound:mag_in", "mag_in", "sound:bolt", "bolt", "back"], "M4 vazia: sons na ordem %s" % [empty])
	check(absf(_sounds_at.get("sound:mag_out", -1.0) - 0.19) <= 0.02, "o som do pente saindo vem perto de 0,19 s (%.2f)" % _sounds_at.get("sound:mag_out", -1.0))
	var r := Reloader.new()
	check(not r.start(Weapons.TABLE["rifle"], 30, 100), "M4 cheia não recarrega")
	check(not r.start(Weapons.TABLE["rifle"], 10, 0), "sem reserva não recarrega")
	check(not r.active() and r.step() == "" and r.tick(1.0).is_empty(), "parada não faz nada")
	check(r.start(Weapons.TABLE["pistol"], 3, -1), "pistola com reserva infinita recarrega")

func _check_shells() -> void:
	_case("shotgun", 2, 48, ["shell", "shell", "shell", "shell", "back"], 1.9, "escopeta com 2 de 6")
	_case("shotgun", 0, 48, ["shell", "shell", "shell", "shell", "shell", "shell", "pump", "back"], 3.2, "escopeta vazia")
	_case("shotgun", 0, 3, ["shell", "shell", "shell", "pump", "back"], 1.85, "escopeta vazia com 3 de reserva")

func _check_control() -> void:
	var r := Reloader.new()
	r.start(Weapons.TABLE["shotgun"], 0, 48)
	var done := _list(r.tick(0.6)) # no meio do 2º cartucho
	r.interrupt()
	done.append_array(_run(r))
	var steps := _steps(done)
	check(steps == ["shell", "shell", "pump", "back"], "interromper termina o cartucho e faz a bomba (%s)" % [steps])

	r = Reloader.new()
	r.start(Weapons.TABLE["shotgun"], 4, 48)
	r.interrupt()
	var dropped := _steps(_run(r))
	check(dropped == ["back"], "interromper antes de começar não carrega cartucho (%s)" % [dropped])

	r = Reloader.new()
	r.start(Weapons.TABLE["rifle"], 10, 100)
	r.tick(0.1)
	r.interrupt()
	check(_steps(_run(r)) == ["mag_out", "pouch", "mag_in", "back"], "M4 não se interrompe")

	r = Reloader.new()
	r.start(Weapons.TABLE["rifle"], 0, 100)
	var all := _list(r.tick(10.0))
	check(_steps(all) == ["mag_out", "pouch", "mag_in", "bolt", "back"] and not r.active(), "um tick grande faz todos os passos (%s)" % [all])

	r = Reloader.new()
	r.start(Weapons.TABLE["rifle"], 0, 100)
	r.tick(0.3)
	r.cancel()
	check(not r.active() and r.step() == "" and r.tick(1.0).is_empty(), "cancelar para tudo")
