extends "res://tools/tests/test_base.gd"
## Molotov, mina e colete: preço, fase, cheio, sem dinheiro, o tipo levado e o guardado, e o colete no golpe.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player

func _initialize() -> void:
	_test_table()
	_test_states()
	_test_pay()
	_test_carry_rules()
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_equipamentos.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(5)
	_empty_arena()
	_test_armor()
	_test_burn_ignores_armor()
	_test_untouchable_keeps_armor()
	await _test_shop_trip()
	_test_no_refill_between_phases()
	main.queue_free()
	await process_frame
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _empty_arena() -> void:
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _open() -> void:
	main.campaign.enter_shop()
	main.open_shop()

## Molotovs e minas que existem, somando a mão e o posto: nunca some nem dobra.
func _total(id: String) -> int:
	return main.shop.stock[id] + (p.gear_count if p.gear == id else 0)

# ---------------- regras ----------------

func _test_table() -> void:
	var want := {"molotov": [250, 3], "mina": [300, 3], "colete": [500, 50]}
	check(Shop.GEAR.keys() == want.keys(), "os três equipamentos (%s)" % str(Shop.GEAR.keys()))
	for id in want:
		check(Shop.GEAR[id]["price"] == want[id][0] and Shop.GEAR[id]["max"] == want[id][1], "%s: preço e máximo" % id)
		check(Shop.GEAR[id]["shop_phase"] == 2, "%s: à venda desde a primeira loja" % id)

func _test_states() -> void:
	var s := Shop.new()
	s.money = 10000
	for id in Shop.GEAR:
		var full: int = Shop.GEAR[id]["max"]
		check(s.gear_state(id, 0, 1) == "", "%s: antes da primeira loja não se vende" % id)
		check(s.gear_state(id, 0, 2) == "buy" and s.gear_state(id, full - 1, 7) == "buy", "%s: à venda" % id)
		check(s.gear_state(id, full, 2) == "full", "%s: cheio" % id)
		s.money = Shop.GEAR[id]["price"] - 1
		check(s.gear_state(id, 0, 2) == "poor", "%s: falta $1" % id)
		check(s.gear_state(id, full, 2) == "full", "%s: cheio vale mais que sem dinheiro" % id)
		s.money = 10000
	check(s.gear_state("xyz", 0, 2) == "", "id desconhecido não se vende")

func _test_pay() -> void:
	var s := Shop.new()
	s.money = 249
	check(not s.pay_gear("molotov", 0, 2) and s.money == 249 and s.stock["molotov"] == 0, "sem dinheiro, nada muda")
	s.money = 1000
	check(s.pay_gear("molotov", 0, 2) and s.money == 750 and s.stock["molotov"] == 1, "paga 250 e guarda um")
	check(not s.pay_gear("molotov", 3, 2) and s.money == 750, "cheio não cobra")
	check(not s.pay_gear("mina", 0, 1) and s.money == 750, "antes da fase não cobra")
	check(s.pay_gear("colete", 10.0, 2) and s.money == 250, "o colete gasto se compra de novo")

## Comprar já escolhe; LEVAR troca; quem não tem não se leva.
func _test_carry_rules() -> void:
	var s := Shop.new()
	s.money = 5000
	check(s.carried == "" and not s.carry("molotov") and not s.carry("colete") and not s.carry("xyz"), "sem nada, nada a levar")
	s.pay_gear("molotov", 0, 2)
	check(s.carried == "molotov", "comprar já escolhe")
	s.pay_gear("mina", 0, 2)
	check(s.carried == "mina", "comprar o outro troca")
	check(not s.carry("mina"), "o que já se leva não muda")
	check(s.carry("molotov") and s.carried == "molotov" and s.stock == {"molotov": 1, "mina": 1}, "LEVAR troca sem perder")
	s.pay_gear("colete", 0, 2)
	check(s.carried == "molotov", "o colete é à parte")

# ---------------- colete ----------------

func _test_armor() -> void:
	p.armor = 20.0
	p.health = 100.0
	p.take_damage(34.0)
	check(is_equal_approx(p.health, 86.0) and p.armor == 0.0, "colete com 20 e golpe de 34: tira 14 da vida (%.1f, %.1f)" % [p.health, p.armor])
	p.armor = 50.0
	p.health = 100.0
	p.take_damage(12.0)
	check(p.health == 100.0 and is_equal_approx(p.armor, 38.0), "o golpe gasta o colete primeiro (%.1f, %.1f)" % [p.health, p.armor])
	p.armor = 0.0
	p.take_damage(12.0)
	check(is_equal_approx(p.health, 88.0), "sem colete é como antes (%.1f)" % p.health)

func _test_burn_ignores_armor() -> void:
	p.armor = 50.0
	p.health = 100.0
	p.burn(10.0)
	check(is_equal_approx(p.health, 90.0) and p.armor == 50.0, "o fogo passa pelo colete (%.1f, %.1f)" % [p.health, p.armor])

func _test_untouchable_keeps_armor() -> void:
	p.armor = 50.0
	p.untouchable = true
	p.take_damage(30.0)
	p.untouchable = false
	check(p.armor == 50.0, "intocável não gasta o colete")

func _test_no_refill_between_phases() -> void:
	p.armor = 10.0
	p.gear = "mina"
	p.gear_count = 1
	p.refill_for_phase()
	p.top_up(3)
	check(p.armor == 10.0 and p.gear_count == 1, "nada se recupera entre fases (%.0f, %d)" % [p.armor, p.gear_count])

# ---------------- a ida e a volta da loja ----------------

func _test_shop_trip() -> void:
	p.armor = 10.0
	main.start_at_shop(2)
	_open()
	main.shop.money = 5000
	check(main.shop_buy_gear("colete") and p.armor == 50.0 and main.shop.money == 4500, "colete com 10 volta a 50 (%.0f)" % p.armor)
	check(not main.shop_buy_gear("colete") and main.shop.money == 4500, "colete cheio não cobra")
	for i in 3:
		check(main.shop_buy_gear("molotov"), "molotov %d" % (i + 1))
	check(not main.shop_buy_gear("molotov") and main.shop.stock["molotov"] == 3, "no máximo 3")
	check(p.gear_count == 0, "com a loja aberta ficam no posto")
	main.close_shop()
	check(p.gear == "molotov" and p.gear_count == 3 and main.shop.stock["molotov"] == 0, "fechou: os 3 vão com o soldado")

	p.gear_count = 2 # jogou um
	_open()
	check(main.shop.stock["molotov"] == 2 and p.gear_count == 0 and main.shop.carried == "molotov", "a loja abre com os 2 que sobraram")
	check(main.shop_buy_gear("mina") and main.shop.carried == "mina", "compra a mina e já leva")
	main.close_shop()
	check(p.gear == "mina" and p.gear_count == 1 and main.shop.stock["molotov"] == 2, "leva a mina; os 2 molotovs ficam no posto")

	_open()
	for i in 5: # trocar muitas vezes não perde nem duplica
		main.shop_carry_gear("molotov")
		main.shop_carry_gear("mina")
	check(main.shop_carry_gear("molotov") and not main.shop_carry_gear("molotov"), "troca de volta, uma vez")
	check(_total("molotov") == 2 and _total("mina") == 1, "trocar não perde nem duplica (%d, %d)" % [_total("molotov"), _total("mina")])
	main.close_shop()
	check(p.gear == "molotov" and p.gear_count == 2 and main.shop.stock["mina"] == 1, "voltou a levar os 2 molotovs")

	p.gear_count = 0 # acabaram: sobra a mina guardada
	_open()
	check(main.shop.carried == "mina" and main.shop.stock == {"molotov": 0, "mina": 1}, "acabou o levado: já fica escolhido o que resta (%s)" % main.shop.carried)
	main.close_shop()
	p.gear_count = 0
	_open()
	check(main.shop.carried == "", "sem nenhum, nada escolhido")
	main.close_shop()
	check(p.gear == "" and p.gear_count == 0, "e o soldado não leva nada")
	_empty_arena()
	await _frames(2)
