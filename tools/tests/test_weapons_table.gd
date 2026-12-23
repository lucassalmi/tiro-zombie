extends "res://tools/tests/test_base.gd"
## Testa a tabela das 7 armas: chaves, números, textos, queda de dano e ordem das principais.

const PRIMARIES := ["rifle", "shotgun", "ak", "bullpup", "shotgun_combat", "bullpup_big"]
# id: [preço, fase em que começa na loja]
const SHOP := {"rifle": [0, 1], "shotgun": [1000, 2], "ak": [2000, 3], "bullpup": [3000, 4], "shotgun_combat": [3000, 5], "bullpup_big": [4500, 6]}
# força (dano por segundo arredondado): [arma, nível da pistola, força]
const POWERS := [["pistol", 0, 227], ["pistol", 1, 253], ["pistol", 2, 280], ["rifle", 0, 289], ["shotgun", 0, 320], ["ak", 0, 324], ["bullpup", 0, 361], ["shotgun_combat", 0, 419], ["bullpup_big", 0, 422]]
const ALL_KEYS := ["name", "kind", "hold", "model", "length", "mag", "dmg", "pellets", "rate", "auto", "spread",
	"recoil", "shake", "knock", "tracer", "sound", "volume", "max_reserve", "start_reserve", "drop",
	"pellet_spread", "pump_after_shot", "snd_prefix", "muzzle_y", "fix_rot", "fix_pos", "offset", "hands"]
const SHOTGUN_KEYS := ["shell_time", "pump_time", "falloff_start", "falloff_end", "falloff_min"]
const MAG_KEYS := ["reload", "bolt_time"]
# id: [mag, dmg, rate, drop, max_reserve, length]
const NUMBERS := {
	"pistol": [12, 34.0, 0.15, 0, -1, 0.30],
	"rifle": [30, 26.0, 0.09, 30, 300, 1.0],
	"ak": [30, 34.0, 0.105, 30, 300, 0.92],
	"bullpup": [40, 30.0, 0.083, 30, 320, 0.83],
	"bullpup_big": [60, 35.0, 0.083, 30, 360, 0.85],
	"shotgun": [6, 22.0, 0.55, 8, 48, 0.82],
	"shotgun_combat": [8, 22.0, 0.42, 10, 64, 0.66],
}

func _initialize() -> void:
	_test_table()
	_test_numbers()
	_test_shop_numbers()
	_test_functions()
	_test_full_damage()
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

func _test_shop_numbers() -> void:
	var phases_on_sale := []
	for id in SHOP:
		var w: Dictionary = Weapons.TABLE[id]
		var got := [w.get("price"), w.get("shop_phase")]
		check(got == SHOP[id], "%s: preço e fase da loja %s (esperado %s)" % [id, got, SHOP[id]])
		if id != "rifle":
			phases_on_sale.append(w.get("shop_phase", 0))
	phases_on_sale.sort()
	check(phases_on_sale == [2, 3, 4, 5, 6], "uma arma nova por loja, da fase 2 à 6 (%s)" % [phases_on_sale])
	check(not Weapons.TABLE["pistol"].has("price"), "a pistola não se compra")
	check(Weapons.pistol_max_level() == 2, "a pistola tem 2 melhorias")
	for c in [[0, 34.0], [1, 38.0], [2, 42.0], [9, 42.0], [-1, 34.0]]:
		check(Weapons.damage("pistol", c[0]) == c[1], "pistola nível %d: dano %.0f" % c)
	check(Weapons.damage("ak", 2) == 34.0, "o nível da pistola não muda as outras")
	for row in POWERS:
		var got := Weapons.power(row[0], row[1])
		check(got == row[2], "força de %s (nível %d): %d (esperado %d)" % [row[0], row[1], got, row[2]])
	check(Weapons.max_power() == 422, "a maior força é 422 (%d)" % Weapons.max_power())
	check(Weapons.max_mag() == 60, "o maior pente é 60 (%d)" % Weapons.max_mag())
	var pistol_top := Weapons.power("pistol", Weapons.pistol_max_level())
	for id in PRIMARIES:
		check(Weapons.power(id) > pistol_top, "%s: mais forte que a pistola no máximo (%d)" % [id, Weapons.power(id)])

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

## Todo o dano que a arma leva cheia: (pente + reserva) x dano x bagos. A vida dos chefes com duas armas sai daqui.
func _test_full_damage() -> void:
	for row in [["rifle", 8580.0], ["ak", 11220.0], ["bullpup", 10800.0], ["bullpup_big", 14700.0], ["shotgun", 9504.0], ["shotgun_combat", 12672.0]]:
		var got := Weapons.full_damage(row[0])
		check(got == row[1], "%s cheia: %.0f de dano (esperado %.0f)" % [row[0], got, row[1]])
