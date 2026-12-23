extends "res://tools/tests/test_base.gd"
## Testa a tabela das 7 horas do dia (uma por fase).

const KEYS: Array[String] = ["sky", "ambient", "ambient_energy", "sun_color", "sun_energy", "sun_rot", "fog", "fog_density", "lamps", "wall_tint", "flashlight", "rain"]

func _same(a: Variant, b: Variant) -> bool:
	if a is bool:
		return a == b
	return is_equal_approx(a, b) if a is float else a.is_equal_approx(b)

func _equal_hours(a: Dictionary, b: Dictionary) -> bool:
	return a.size() == b.size() and KEYS.all(func(k: String) -> bool: return _same(a[k], b[k]))

func _initialize() -> void:
	await process_frame
	var hours: Array = DayCycle.HOURS
	check(hours.size() == 7, "7 horas, uma por fase (%d)" % hours.size())
	for i in hours.size():
		var h: Dictionary = hours[i]
		check(h.size() == KEYS.size() and h.has_all(KEYS), "fase %d: as 12 chaves" % (i + 1))
	var lantern := hours.map(func(h: Dictionary) -> bool: return h.get("flashlight", true))
	check(lantern == [false, false, true, true, true, true, false], "a lanterna só acende nas fases 3, 4, 5 e 6 (%s)" % str(lantern))
	var lamps := hours.map(func(h: Dictionary) -> float: return h["lamps"])
	check(lamps == [0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0], "as luzes só acendem a partir da fase 3 (%s)" % str(lamps))

	# a fase 4 é a noite que o jogo sempre teve
	var night := {
		"sky": Color(0.02, 0.025, 0.035), "ambient": Color(0.38, 0.44, 0.58), "ambient_energy": 0.46,
		"sun_color": Color(0.62, 0.72, 0.95), "sun_energy": 0.5, "sun_rot": Vector3(-58, -35, 0),
		"fog": Color(0.045, 0.060, 0.085), "fog_density": 0.008, "lamps": 1.0, "wall_tint": Color(0.68, 0.71, 0.82), "flashlight": true, "rain": 0.5, # a chuva do plano 20
	}
	for k in KEYS:
		check(_same(hours[3][k], night[k]), "fase 4, %s como a noite de hoje (%s)" % [k, str(hours[3][k])])

	var energy := hours.map(func(h: Dictionary) -> float: return h["ambient_energy"])
	check(energy[5] < energy[3] and energy[3] < energy[0], "escurece até a noite (%s)" % str(energy))
	check(energy[6] > energy[5], "clareia no amanhecer")

	check(DayCycle.hour(0) == hours[0] and DayCycle.hour(9) == hours[6], "fase fora de 1..7 fica na ponta")
	check(DayCycle.hour(DayCycle.DEFAULT_PHASE) == hours[3], "o padrão é a noite de hoje")

	var a := DayCycle.hour(1)
	var b := DayCycle.hour(4)
	check(_equal_hours(DayCycle.blend(a, b, 0.0), a), "mistura em 0 = a primeira")
	check(_equal_hours(DayCycle.blend(a, b, 1.0), b), "mistura em 1 = a segunda")
	var middle := DayCycle.blend(a, b, 0.5)
	check(is_equal_approx(middle["ambient_energy"], (a["ambient_energy"] + b["ambient_energy"]) / 2.0), "no meio, a média")
	finish()
