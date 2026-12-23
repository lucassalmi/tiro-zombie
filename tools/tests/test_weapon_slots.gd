extends "res://tools/tests/test_base.gd"
## Pistola + até duas armas principais: troca, tecla T de teste, caixa de munição e drops.

var main: Node
var p: Player

func _frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)

func _ammo_boxes() -> int:
	var n := 0
	for c in main.world.get_children():
		if c is Pickup and (c as Pickup).kind == "ammo" and not c.is_queued_for_deletion():
			n += 1
	return n

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await _frames(10)
	p = main.player
	_check_start()
	_check_give()
	await _check_debug_key()
	_check_box()
	_check_drops()
	_check_two_primaries()
	_check_set_primaries()
	_check_two_box()
	await _check_two_debug_key()
	_check_two_drops()
	await _check_two_notice()
	main.queue_free()
	await process_frame
	finish()

func _check_start() -> void:
	check(p.primary == "rifle" and p.weapon == "rifle", "começa com a M4 como principal e na mão")
	check(p.ammo.size() == 7 and p.reserve.size() == 7 and p.max_reserve.size() == 7, "pente e reserva das 7 armas")
	check(p.reserve["rifle"] == 180, "M4 começa com 180 de reserva (%d)" % p.reserve["rifle"])

func _check_give() -> void:
	check(p.give_primary("ak"), "give_primary(ak) aceita")
	check(p.weapon == "ak" and p.primary == "ak" and p.ammo["ak"] == 30 and p.reserve["ak"] == 300, "AK na mão, cheia")
	check(p.rig.weapon == "ak", "o soldado está segurando a AK")
	for bad in ["pistol", "xyz"]:
		check(not p.give_primary(bad), "give_primary(%s) recusa" % bad)
		check(p.weapon == "ak" and p.primary == "ak", "give_primary(%s) não muda nada" % bad)
	p.state = "throw"
	p.give_primary("bullpup")
	check(p.weapon == "bullpup", "durante a granada a principal também troca")
	p.state = "aim"
	p._switch("pistol")
	p.give_primary("shotgun")
	check(p.weapon == "shotgun", "com a pistola na mão, ganhar uma principal passa para ela")

func _check_debug_key() -> void:
	p.give_primary("rifle")
	main.dev_run = false
	await _tap("weapon_debug")
	check(p.primary == "rifle", "no jogo normal a tecla T não faz nada (%s)" % p.primary)
	main.dev_run = true
	for i in Weapons.PRIMARIES.size():
		var expected := Weapons.PRIMARIES[(i + 1) % Weapons.PRIMARIES.size()]
		await _tap("weapon_debug")
		check(p.primary == expected and p.weapon == expected, "T passa para %s (%s)" % [expected, p.primary])
	main.dev_run = false

func _check_box() -> void:
	p.give_primary("shotgun_combat")
	p.reserve["shotgun_combat"] = 0
	check(p.add_primary_ammo() == 10 and p.reserve["shotgun_combat"] == 10, "caixa dá 10 cartuchos na escopeta de combate")
	p.reserve["shotgun_combat"] = 64
	check(p.add_primary_ammo() == 0 and p.reserve["shotgun_combat"] == 64, "reserva cheia: não entra nada")

func _check_drops() -> void:
	p.give_primary("ak")
	p.grenades = 6
	for i in 200:
		main._roll_drop(Vector3(30, 0, 30))
	check(_ammo_boxes() == 0, "com a reserva da principal cheia não cai munição (%d)" % _ammo_boxes())
	p.reserve["ak"] = 0
	for i in 200:
		main._roll_drop(Vector3(30, 0, 30))
	check(_ammo_boxes() > 0, "faltando munição na principal, cai caixa")

func _check_two_primaries() -> void:
	p.set_primaries(["rifle"])
	check(Player.MAX_PRIMARIES == 2 and p.primaries == (["rifle"] as Array[String]), "começa só com a M4 (%s)" % str(p.primaries))
	check(p.give_primary("ak", 1), "a AK entra no segundo espaço")
	check(p.primaries == (["rifle", "ak"] as Array[String]) and p.weapon == "ak" and p.primary == "ak", "leva as duas, com a AK na mão (%s)" % str(p.primaries))
	check(not p.give_primary("bullpup", 2), "terceira principal é recusada")
	check(not p.give_primary("rifle", 1), "a M4 no segundo espaço é recusada: já está no primeiro")
	check(not p.give_primary("ak", 0), "a AK no primeiro espaço é recusada: já está no segundo")
	check(not p.give_primary("rifle"), "sem dizer o espaço, a arma do outro também é recusada")
	check(p.primaries == (["rifle", "ak"] as Array[String]) and p.weapon == "ak", "nada mudou com as recusas (%s)" % str(p.primaries))
	p.ammo["ak"] = 3
	check(p.give_primary("ak", 1) and p.ammo["ak"] == 30, "dar a que já está no espaço enche")
	check(p.give_primary("bullpup", 0) and p.primaries == (["bullpup", "ak"] as Array[String]), "trocar o primeiro não mexe no segundo (%s)" % str(p.primaries))
	p._switch("ak")
	check(p.primary == "ak", "trocar para uma principal atualiza primary")
	p._switch("pistol")
	check(p.primary == "ak", "a pistola não muda primary")
	p.give_primary("shotgun")
	check(p.primaries == (["bullpup", "shotgun"] as Array[String]), "sem espaço dito, troca o da última principal (%s)" % str(p.primaries))

func _check_set_primaries() -> void:
	p.ammo["ak"] = 1
	p.reserve["rifle"] = 2
	p.set_primaries(["ak", "rifle"], "rifle")
	check(p.primaries == (["ak", "rifle"] as Array[String]) and p.weapon == "rifle" and p.primary == "rifle", "set_primaries põe a pedida na mão")
	check(p.ammo["ak"] == 30 and p.reserve["rifle"] == p.max_reserve["rifle"], "set_primaries enche as duas")
	p.set_primaries(["shotgun", "ak"])
	check(p.weapon == "shotgun" and p.primary == "shotgun" and p.rig.weapon == "shotgun", "sem pedido, a primeira fica na mão")

## A caixa enche a principal na mão (ou a última usada); cheia, a outra.
func _check_two_box() -> void:
	p.set_primaries(["rifle", "ak"], "ak")
	p.reserve["rifle"] = 0
	check(p.ammo_box_target() == "rifle" and p.needs_ammo(), "AK na mão e cheia: a caixa vai para a M4 (%s)" % p.ammo_box_target())
	var got := p.add_primary_ammo()
	check(got == int(Weapons.TABLE["rifle"]["drop"]) and p.reserve["rifle"] == got and p.reserve["ak"] == p.max_reserve["ak"], "encheu a M4 (%d)" % got)
	p.reserve["ak"] = 0
	p._switch("pistol")
	check(p.ammo_box_target() == "ak", "com a pistola na mão enche a última principal usada (%s)" % p.ammo_box_target())
	p.add_primary_ammo()
	check(p.reserve["ak"] == int(Weapons.TABLE["ak"]["drop"]), "encheu a AK")
	p.reserve["ak"] = p.max_reserve["ak"]
	p.reserve["rifle"] = p.max_reserve["rifle"]
	check(p.ammo_box_target() == "ak" and not p.needs_ammo() and p.add_primary_ammo() == 0, "as duas cheias: não entra nada")

func _check_two_debug_key() -> void:
	p.set_primaries(["rifle", "shotgun"])
	main.dev_run = true
	await _tap("weapon_debug")
	check(p.primaries == (["ak", "shotgun"] as Array[String]) and p.weapon == "ak", "T pula a arma do outro espaço (%s)" % str(p.primaries))
	main.dev_run = false

func _clear_boxes() -> void:
	for c in main.world.get_children():
		if c is Pickup:
			c.queue_free()

func _check_two_drops() -> void:
	p.set_primaries(["rifle", "ak"], "rifle")
	p.grenades = 6
	_clear_boxes()
	for i in 200:
		main._roll_drop(Vector3(30, 0, 30))
	check(_ammo_boxes() == 0, "com as duas cheias não cai munição (%d)" % _ammo_boxes())
	p.reserve["ak"] = 0
	for i in 200:
		main._roll_drop(Vector3(30, 0, 30))
	check(_ammo_boxes() > 0, "faltando só na segunda, cai caixa")
	_clear_boxes()

## O aviso da caixa leva o nome da arma que encheu, não o da que está na mão.
func _check_two_notice() -> void:
	p.set_primaries(["rifle", "ak"], "ak")
	p.reserve["rifle"] = 0
	var box := Pickup.new()
	box.kind = "ammo"
	box.main = main
	box.player = p
	box.position = Vector3(p.global_position.x, 0.0, p.global_position.z)
	main.world.add_child(box)
	await _frames(3)
	var want := Weapons.drop_text("rifle", int(Weapons.TABLE["rifle"]["drop"]))
	check(main.hud.logic.message == want, "aviso da caixa: %s (esperado %s)" % [main.hud.logic.message, want])
