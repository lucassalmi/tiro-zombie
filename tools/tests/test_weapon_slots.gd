extends "res://tools/tests/test_base.gd"
## Pistola + uma arma principal: troca, tecla T de teste, caixa de munição e drops.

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
