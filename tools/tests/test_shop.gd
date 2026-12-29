extends "res://tools/tests/test_base.gd"
## Regras da loja sem cena: dinheiro, à venda, comprar, equipar, pistola, espera e textos.

const RIFLE_PRICES_PLUS_PISTOL := 14300

var _texts: Array[String] = []

func _initialize() -> void:
	_test_campaign_money()
	_test_rifle_path()
	_test_earn()
	_test_for_sale()
	_test_card_state()
	_test_buy()
	_test_pistol()
	_test_slot()
	_test_gear_shares_money()
	_test_wait()
	_test_texts()
	finish()

## Dá para as 5 principais e a pistola nível 1; não dá para tudo.
func _test_campaign_money() -> void:
	var guns := 0
	for id in Weapons.PRIMARIES:
		if id != "rifle":
			guns += int(Weapons.TABLE[id]["price"])
	var ups: Array = Weapons.TABLE["pistol"]["upgrades"]
	check(guns + int(ups[0]["price"]) == RIFLE_PRICES_PLUS_PISTOL and RIFLE_PRICES_PLUS_PISTOL <= Phases.total_reward(), "as principais mais a pistola nível 1 cabem no dinheiro da campanha")
	check(Phases.total_reward() < guns + int(ups[0]["price"]) + int(ups[1]["price"]), "não dá para comprar tudo")

## O caminho de quem vai pelos fuzis, loja por loja.
func _test_rifle_path() -> void:
	var s := Shop.new()
	var buys := {
		2: [func() -> bool: return s.pay_pistol_upgrade(0, 2)],
		3: [func() -> bool: return s.buy("ak", 3)],
		4: [func() -> bool: return s.buy("bullpup", 4)],
		5: [],
		6: [func() -> bool: return s.buy("bullpup_big", 6)],
		7: [func() -> bool: return s.pay_pistol_upgrade(1, 7)],
	}
	var left := {2: 200, 3: 200, 4: 200, 5: 2200, 6: 200, 7: 2700}
	for k in range(2, 8):
		s.earn(k - 1)
		for b in buys[k]:
			check(b.call(), "loja %d: a compra do caminho dos fuzis cabe" % k)
		check(s.money == left[k], "loja %d: sobra %d (sobrou %d)" % [k, left[k], s.money])

func _test_earn() -> void:
	var s := Shop.new()
	check(s.money == 0 and s.owned == ["rifle"], "começa sem dinheiro e só com a M4")
	check(s.earn(1) == 1000 and s.money == 1000, "fase 1 paga $1.000")
	check(s.earn(7) == 0 and s.money == 1000, "a fase 7 não paga")
	check(Shop.dev_money(1) == 0 and Shop.dev_money(2) == 1000 and Shop.dev_money(4) == 6000 and Shop.dev_money(7) == 14500, "dinheiro do teste por fase")

func _test_for_sale() -> void:
	check(Shop.for_sale(2) == ["rifle", "shotgun"], "loja 2: M4 e escopeta")
	check(Shop.for_sale(4) == ["rifle", "shotgun", "ak", "bullpup"], "loja 4: mais a AK e o bullpup")
	check(Shop.for_sale(7).size() == 6, "loja 7: as 6 principais")
	check(Shop.is_new("bullpup", 4), "o bullpup é novo na loja 4")
	check(not Shop.is_new("ak", 4) and not Shop.is_new("rifle", 2), "a AK e a M4 não são novas")

func _test_card_state() -> void:
	var s := Shop.new()
	s.money = 3200
	s.owned = ["rifle", "ak"]
	var want := {"rifle": "equip", "ak": "equipped", "shotgun": "buy", "bullpup": "buy", "shotgun_combat": ""}
	for id in want:
		check(s.card_state(id, 4, "ak") == want[id], "cartão de %s: %s (esperado %s)" % [id, s.card_state(id, 4, "ak"), want[id]])
	s.money = 2600
	check(s.card_state("bullpup", 4, "ak") == "poor" and s.card_state("shotgun", 4, "ak") == "buy", "com 2600 falta para o bullpup, não para a escopeta")
	check(s.card_state("bullpup", 4, "bullpup") == "equipped", "arma na mão é EQUIPADA, mesmo sem compra (tecla T)")
	check(s.card_state("pistol", 4, "ak") == "" and s.card_state("xyz", 4, "ak") == "", "pistola e id desconhecido não têm cartão")

func _test_buy() -> void:
	var s := Shop.new()
	s.money = 2600
	check(not s.buy("bullpup", 4) and s.money == 2600 and not s.owned.has("bullpup"), "sem dinheiro, nada muda")
	check(not s.buy("shotgun_combat", 4) and s.money == 2600, "o que ainda não chegou não se compra")
	s.owned = ["rifle", "ak"]
	check(not s.buy("ak", 4) and s.money == 2600, "arma que já é sua não cobra")
	check(not s.buy("pistol", 4) and not s.buy("xyz", 4) and s.money == 2600, "pistola e id desconhecido não se compram")
	s.money = 3200
	check(s.buy("bullpup", 4) and s.money == 200 and s.owned.has("bullpup"), "compra o bullpup e sobra 200")
	check(not s.buy("bullpup", 4) and s.money == 200, "comprar de novo não cobra")

func _test_pistol() -> void:
	var s := Shop.new()
	s.money = 1000
	check(s.pistol_state(0, 2) == "upgrade" and s.pay_pistol_upgrade(0, 2) and s.money == 200, "nível 1 na loja 2: paga 800")
	s.money = 5000
	check(s.pistol_state(1, 2) == "later" and not s.pay_pistol_upgrade(1, 2) and s.money == 5000, "nível 2 não se vende antes da loja 7")
	s.money = 1000
	check(s.pistol_state(1, 7) == "poor" and not s.pay_pistol_upgrade(1, 7) and s.money == 1000, "nível 2 sem dinheiro")
	s.money = 1500
	check(s.pistol_state(1, 7) == "upgrade", "nível 2 com dinheiro")
	check(s.pistol_state(0, 7) == "upgrade", "quem não comprou o nível 1 ainda compra na loja 7")
	check(s.pistol_state(2, 7) == "max" and not s.pay_pistol_upgrade(2, 7) and s.money == 1500, "no nível 2 não há mais o que comprar")

## O segundo espaço de arma principal: preço, fase e qual espaço as compras trocam.
func _test_slot() -> void:
	check(Shop.SLOT_PRICE == 1000 and Shop.SLOT_PHASE == 3, "o espaço custa $1.000 e chega na loja da fase 3")
	var s := Shop.new()
	check(not s.extra_slot and s.slot == 0, "começa sem o espaço")
	s.money = 5000
	check(s.slot_state(2) == "" and not s.buy_slot(2) and s.money == 5000 and not s.extra_slot, "antes da fase 3 não está à venda")
	s.money = 999
	check(s.slot_state(3) == "poor" and not s.buy_slot(3) and s.money == 999 and not s.extra_slot and s.slot == 0, "sem dinheiro, nada muda")
	s.money = 1500
	check(s.slot_state(3) == "buy" and s.buy_slot(3), "compra o espaço")
	check(s.money == 500 and s.extra_slot and s.slot == 1, "cobra 1000 e escolhe o espaço novo (%d)" % s.money)
	s.money = 5000
	check(s.slot_state(3) == "owned" and not s.buy_slot(3) and s.money == 5000, "comprar de novo não cobra")

## Equipamento e arma saem do mesmo dinheiro.
func _test_gear_shares_money() -> void:
	var s := Shop.new()
	s.money = 1000
	check(s.card_state("shotgun", 2, "rifle") == "buy", "com 1000 dá a escopeta")
	check(s.pay_gear("molotov", 0, 2), "compra um molotov")
	check(s.card_state("shotgun", 2, "rifle") == "poor", "e a escopeta deixa de caber")

func _test_wait() -> void:
	check(Shop.MAX_WAIT == 5.0, "espera máxima de 5 s (%.1f)" % Shop.MAX_WAIT)
	check(not Shop.ready_to_open(3.4, 0) and Shop.ready_to_open(3.5, 0), "espera pelo menos 3,5 s")
	check(not Shop.ready_to_open(3.5, 1) and not Shop.ready_to_open(4.9, 2), "com metade rastejando, espera")
	check(Shop.ready_to_open(5.0, 1), "no máximo 5 s")

func _say(got: String, want: String) -> void:
	_texts.append(got)
	check(got == want, "texto \"%s\" (esperado \"%s\")" % [got, want])

func _test_texts() -> void:
	for c in [[0, "$0"], [800, "$800"], [1000, "$1.000"], [14500, "$14.500"], [1234567, "$1.234.567"]]:
		_say(Shop.money_text(c[0]), c[1])
	_say(Shop.phase_done_text(1, 1000), "FASE 1 CONCLUÍDA  +$1.000")
	_say(Shop.subtitle(4, 3000), "FASE 3 CONCLUÍDA · +$3.000 · PRÓXIMA: FASE 4")
	_say(Shop.subtitle(4, 0), "PRÓXIMA: FASE 4")
	_say(Shop.card_button_text("buy", "bullpup"), "COMPRAR $3.000")
	_say(Shop.card_button_text("poor", "bullpup"), "SEM $ SUFICIENTES")
	_say(Shop.card_button_text("equipped", "ak"), "EQUIPADA")
	_say(Shop.card_button_text("equip", "rifle"), "EQUIPAR")
	_say(Shop.card_button_text("equipped", "ak", 1), "ARMA 1")
	_say(Shop.card_button_text("equipped", "ak", 2), "ARMA 2")
	_say(Shop.card_button_text("equip", "ak", 0), "EQUIPAR")
	_say(Shop.slot_title(0), "ARMA 1")
	_say(Shop.slot_key(0), "TECLA 2")
	_say(Shop.slot_key(1), "TECLA 3")
	_say(Shop.SLOT_OFFER, "LEVE MAIS UMA")
	_say(Shop.SLOT_OFFER_LINE, "2 principais + a pistola")
	_say(Shop.SLOT_EMPTY, "ESCOLHA UMA ARMA")
	_say(Shop.SLOT_REPLACE, "TROCAR ESTA")
	_say(Shop.slot_button_text("buy"), "COMPRAR $1.000")
	_say(Shop.slot_button_text("poor"), "SEM $ SUFICIENTES")
	_say(Shop.pistol_line(0), "sempre com você · dano 34")
	_say(Shop.pistol_line(1), "sempre com você · nível 1 · dano 38")
	_say(Shop.pistol_action_text("upgrade", 0), "MELHORAR $800")
	_say(Shop.pistol_action_text("poor", 1), "SEM $ SUFICIENTES")
	_say(Shop.pistol_action_text("later", 1), "nível 2 chega na loja da fase 7")
	_say(Shop.pistol_action_text("max", 2), "NÍVEL MÁXIMO")
	_say(Shop.TITLE, "ARSENAL DO POSTO")
	_say(Shop.MONEY_LABEL, "DINHEIRO")
	_say(Shop.POWER_LABEL, "FORÇA")
	_say(Shop.MAG_LABEL, "PENTE")
	_say(Shop.NEW_TAG, "NOVO")
	_say(Shop.NEXT_BUTTON, "PRÓXIMA FASE")
	for t in _texts:
		check(not t.to_upper().contains("ZUMBI"), "texto sem a palavra proibida: " + t)
