extends "res://tools/tests/test_base.gd"
## Testa a tabela das 7 armas: chaves, números, textos, queda de dano e ordem das principais.

const PRIMARIES := ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"]
const PISTOL_MAX_DPS := 42.0 / 0.15 # pistola reforçada do plano 3
const ALL_KEYS := ["name", "kind", "hold", "model", "length", "mag", "dmg", "pellets", "rate", "auto", "spread",
	"recoil", "shake", "knock", "tracer", "sound", "volume", "max_reserve", "start_reserve", "drop",
	"pellet_spread", "pump_after_shot", "snd_prefix", "muzzle_y", "fix_rot", "fix_pos", "offset", "hands"]
const SHOTGUN_KEYS := ["shell_time", "pump_time", "falloff_start", "falloff_end", "falloff_min"]
const MAG_KEYS := ["reload", "bolt_time"]
# id: [mag, dmg, rate, drop, max_reserve, length]
const NUMBERS := {
	"pistol": [12, 34.0, 0.15, 0, -1, 0.30],
	"rifle": [30, 26.0, 0.09, 30, 300, 1.0],
	"ak": [30, 34.0, 0.105, 30, 300, 1.05],
	"bullpup": [40, 30.0, 0.083, 30, 320, 0.83],
	"bullpup_big": [60, 35.0, 0.083, 30, 360, 1.01],
	"shotgun": [6, 22.0, 0.55, 8, 48, 1.01],
	"shotgun_combat": [8, 22.0, 0.42, 10, 64, 0.86],
}

func _initialize() -> void:
	_test_table()
	_test_numbers()
	_test_functions()
	finish()

func _test_table() -> void:
	check(Weapons.TABLE.size() == 7, "7 armas")
	check(Array(Weapons.PRIMARIES) == PRIMARIES, "principais na ordem da loja")
	check(not Weapons.PRIMARIES.has("pistol"), "a pistola não é principal")
	check(Weapons.is_primary("ak") and not Weapons.is_primary("pistol"), "is_primary")
	check(Weapons.SHOTGUN_BACK_TIME == 0.1, "volta da escopeta 0,1 s")
	for id in Weapons.TABLE:
		var w: Dictionary = Weapons.TABLE[id]
		var keys: Array = ALL_KEYS + (SHOTGUN_KEYS if w.get("kind") == "shotgun" else MAG_KEYS)
		for k in keys:
			check(w.has(k), "%s: tem a chave %s" % [id, k])
		check(not String(w.get("name", "")).to_upper().contains("ZUMBI"), "%s: nome sem a palavra proibida" % id)

func _test_numbers() -> void:
	for id in NUMBERS:
		var w: Dictionary = Weapons.TABLE.get(id, {})
		if w.is_empty():
			check(false, "falta a arma %s" % id)
			continue
		var got := [w["mag"], w["dmg"], w["rate"], w["drop"], w["max_reserve"], w["length"]]
		check(got == NUMBERS[id], "%s: números %s (esperado %s)" % [id, got, NUMBERS[id]])
		check(FileAccess.file_exists(w["model"]), "%s: modelo existe (%s)" % [id, w["model"]])
	for id in PRIMARIES:
		var w: Dictionary = Weapons.TABLE[id]
		var dps: float = w["dmg"] * w["pellets"] / w["rate"]
		check(dps > PISTOL_MAX_DPS, "%s: mais forte que a pistola (%.0f)" % [id, dps])

func _test_functions() -> void:
	var sg: Dictionary = Weapons.TABLE["shotgun"]
	check(Weapons.falloff(sg, 5.0) == 1.0, "escopeta de perto: dano cheio")
	check(absf(Weapons.falloff(sg, 15.0) - 0.8) < 0.001, "escopeta a 15 m: 0,8")
	check(absf(Weapons.falloff(sg, 20.0) - 0.6) < 0.001, "escopeta a 20 m: 0,6")
	check(absf(Weapons.falloff(sg, 30.0) - 0.6) < 0.001, "escopeta a 30 m: 0,6")
	check(Weapons.falloff(Weapons.TABLE["rifle"], 60.0) == 1.0, "a M4 não perde força")
	check(Weapons.drop_text("ak", 30) == "+30 MUNIÇÃO AK-47", "texto da caixa de fuzil")
	check(Weapons.drop_text("shotgun_combat", 10) == "+10 CARTUCHOS ESCOPETA DE COMBATE", "texto da caixa de escopeta")
	check(Weapons.drop_text("rifle", 0) == "MUNIÇÃO CHEIA", "reserva cheia")
	check(Weapons.next_primary("rifle") == "shotgun", "depois da M4 vem a escopeta")
	check(Weapons.next_primary("bullpup_big") == "rifle", "a última volta para a M4")
