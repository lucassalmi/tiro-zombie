extends "res://tools/tests/test_base.gd"
## Recarga dentro do jogo: munição, sons, troca de arma, morte, pausa e escopeta interrompida.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var sounds: Array[String] = []

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health if not p.dead else p.health
		await physics_frame
		await process_frame

## Recomeça a arma com o pente e a reserva pedidos.
func _setup_gun(id: String, ammo: int, reserve: int) -> void:
	if id == "pistol":
		p._switch("pistol")
	else:
		p.give_primary(id)
	p.cancel_reload()
	p.ammo[id] = ammo
	p.reserve[id] = reserve
	p.state = "aim"
	await _frames(20)
	sounds.clear()

func _sum(id: String) -> int:
	return p.ammo[id] + p.reserve[id]

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	main.pending = 0
	p = main.player
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: sounds.append(n))
	await _frames(10)
	await _check_mags()
	await _check_cancels()
	await _check_grenade_and_pause()
	await _check_shotgun()
	await _check_death()
	main.queue_free()
	await process_frame
	finish()

func _check_mags() -> void:
	await _setup_gun("rifle", 10, 100)
	p._start_reload()
	await _frames(120)
	check(p.ammo["rifle"] == 30 and p.reserve["rifle"] == 80, "M4: 30 no pente e 80 na reserva (%d / %d)" % [p.ammo["rifle"], p.reserve["rifle"]])
	check(sounds.find("mag_out") >= 0 and sounds.find("mag_in") > sounds.find("mag_out") and not sounds.has("bolt"), "M4 com bala: pente sai, pente entra, sem ferrolho %s" % [sounds])
	check(not sounds.has("reload"), "o som antigo de recarga não toca mais")
	await _setup_gun("rifle", 0, 100)
	p._start_reload()
	await _frames(160)
	check(sounds.find("bolt") > sounds.find("mag_in") and p.ammo["rifle"] == 30, "M4 vazia: puxa o ferrolho depois do pente %s" % [sounds])
	await _setup_gun("pistol", 0, -1)
	p._start_reload()
	await _frames(100)
	check(sounds.has("pistol_mag_out") and sounds.has("pistol_mag_in") and sounds.has("pistol_bolt") and p.ammo["pistol"] == 12, "pistola tem os sons dela %s" % [sounds])

func _check_cancels() -> void:
	await _setup_gun("rifle", 10, 100)
	p._start_reload()
	await _frames(30)
	p._switch("pistol")
	await _frames(100)
	check(p.ammo["rifle"] == 10 and p.reserve["rifle"] == 100 and not p.is_reloading(), "trocar de arma cancela sem gastar nada")
	await _setup_gun("rifle", 10, 100)
	p._start_reload()
	await _frames(30)
	p.refill_for_phase()
	check(not p.is_reloading() and p.ammo["rifle"] == 30, "a pausa entre fases cancela e enche o pente")

func _check_grenade_and_pause() -> void:
	await _setup_gun("rifle", 5, 100)
	p._start_reload()
	await _frames(20)
	p.grenades = 3
	Input.action_press("grenade")
	await _frames(2)
	Input.action_release("grenade")
	await _frames(20)
	check(p.state == "throw" or p.grenades == 2, "a granada saiu no meio da recarga")
	await _frames(120)
	check(p.ammo["rifle"] == 30 and _sum("rifle") == 105, "a recarga segue durante o arremesso e a soma fecha (%d)" % _sum("rifle"))
	await _setup_gun("rifle", 5, 100)
	p._start_reload()
	await _frames(20)
	var at := p.reloader.progress()
	paused = true
	for i in 60:
		await process_frame
	check(is_equal_approx(p.reloader.progress(), at), "com o jogo pausado a recarga não anda")
	paused = false
	await _frames(120)
	check(p.ammo["rifle"] == 30, "depois da pausa a recarga termina")

func _check_shotgun() -> void:
	await _setup_gun("shotgun", 0, 48)
	p._start_reload()
	for i in 90:
		if p.ammo["shotgun"] == 1:
			break
		await _frames(1)
	Input.action_press("shoot")
	await _frames(2)
	Input.action_release("shoot")
	await _frames(150)
	var loaded := sounds.count("shell")
	check(sounds.count("shotgun") == 1, "interrompida, atira uma vez só (%d)" % sounds.count("shotgun"))
	check(sounds.rfind("shotgun") > sounds.rfind("shell") and sounds.has("pump"), "o tiro sai depois do último cartucho e da bomba %s" % [sounds])
	check(loaded < 6 and p.ammo["shotgun"] == loaded - 1 and not p.is_reloading(), "pente = cartuchos que entraram menos o tiro (%d de %d)" % [p.ammo["shotgun"], loaded])
	check(_sum("shotgun") == 47, "a soma fecha: só o tiro saiu (%d)" % _sum("shotgun"))

	await _setup_gun("shotgun", 0, 48)
	p._start_reload()
	await _frames(5)
	Input.action_press("shoot")
	await _frames(2)
	Input.action_release("shoot")
	await _frames(220)
	check(p.ammo["shotgun"] == 6 and not sounds.has("shotgun"), "clicar antes do primeiro cartucho não interrompe (%d)" % p.ammo["shotgun"])

func _check_death() -> void:
	await _setup_gun("rifle", 10, 100)
	p._start_reload()
	await _frames(20)
	p.take_damage(999.0)
	await _frames(5)
	check(not p.is_reloading() and p.ammo["rifle"] == 10, "morrer cancela a recarga")
