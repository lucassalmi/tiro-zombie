extends "res://tools/tests/test_base.gd"
## Molotov na tecla F: gasta um só, mesmas regras da granada, quica nas peças e nos muros e só quebra no chão,
## abre o fogo e nunca some nem fica preso. A garrafa aparece na mão esquerda no arremesso.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_molotov.txt" # nunca o recorde de verdade
const OPEN := Vector3(12, 0, 8) # chão livre

var main: Node
var p: Player
var sounds: Array = []

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = TMP
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(20)
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: sounds.append(n))
	_test_input()
	if not ResourceLoader.exists("res://scripts/molotov.gd"):
		check(false, "existe a garrafa (scripts/molotov.gd)")
		finish()
		return
	await _test_one_per_press()
	await _test_without_molotov()
	await _test_same_rules_as_grenade()
	await _test_both_keys()
	await _test_held_after_shop()
	await _test_breaks_on_floor()
	await _test_wall()
	await _test_every_piece()
	await _test_gone_at_phase_change()
	await _test_in_the_hand()
	DirAccess.remove_absolute(TMP)
	main.queue_free()
	await process_frame
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Soldado parado no meio, sem infectado, sem fogo e sem garrafa nem granada no ar, com 3 de cada.
func _reset() -> void:
	for a in ["grenade", "gear", "slide", "move_up", "sprint"]:
		Input.action_release(a)
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	main.start_phase(1)
	main.pending = 0
	for n in _flying():
		n.free()
	p.state = "aim"
	p.dead = false
	p.controls_locked = false
	main._release_lock = false
	main._close_lock = 0.0
	p.health = p.max_health
	p.stamina = 100.0
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.grenades = 3
	p.gear = "molotov"
	p.gear_count = 3
	sounds.clear()
	await _frames(3)

func _flying() -> Array:
	return main.world.get_children().filter(func(n: Node) -> bool:
		return n.is_in_group("molotovs") or n is Grenade)

func _bottles() -> Array:
	return _flying().filter(func(n: Node) -> bool: return n.is_in_group("molotovs"))

func _pools() -> Array:
	return get_nodes_in_group("ground_hazards")

func _tap(action: String, frames := 40) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(frames)

## Solta uma garrafa e espera o fogo abrir. Devolve [posição do fogo ou null, segundos que levou].
func _drop(from: Vector3, vel: Vector3) -> Array:
	for h in _pools():
		h.free()
	for b in _bottles():
		b.free()
	main.spawn_molotov(from, vel)
	for i in 600:
		await physics_frame
		if not _pools().is_empty():
			return [_pools()[0].global_position, i * DT]
	return [null, 10.0]

# ---------------- testes ----------------

func _test_input() -> void:
	check(InputMap.has_action("gear"), "existe o comando do equipamento")
	if not InputMap.has_action("gear"):
		return
	var physical := false
	var label := false
	for e in InputMap.action_get_events("gear"):
		if e is InputEventKey:
			physical = physical or e.physical_keycode == KEY_F
			label = label or e.keycode == KEY_F
	check(physical and label, "o equipamento é o F, pela posição e pela letra")

func _test_one_per_press() -> void:
	await _reset()
	p.aim_point = OPEN
	Input.action_press("gear")
	await _frames(40) # segurando o F não joga outra
	Input.action_release("gear")
	await _frames(5)
	check(p.gear_count == 2, "um aperto do F gasta um molotov (sobrou %d)" % p.gear_count)
	check(p.grenades == 3, "o F não gasta granada")
	check(_flying().size() + _pools().size() == 1, "saiu uma garrafa só")
	check("whoosh" in sounds, "som do arremesso")

func _test_without_molotov() -> void:
	for case in [["", 0], ["molotov", 0], ["mina", 2]]:
		await _reset()
		p.gear = case[0]
		p.gear_count = case[1]
		await _tap("gear")
		check(_bottles().is_empty() and _pools().is_empty() and (case[0] == "mina" or p.gear_count == case[1]),
			"com %s x%d o F não joga garrafa" % [case[0] if case[0] != "" else "nada", case[1]])

func _test_same_rules_as_grenade() -> void:
	# deslizando: nenhum dos dois arremessa
	for action in ["grenade", "gear"]:
		await _reset()
		Input.action_press("move_up")
		await _frames(30)
		await _tap("slide", 2)
		check(p.state == "slide", "está deslizando")
		await _tap(action, 5)
		check(p.state == "slide" and p.grenades == 3 and p.gear_count == 3, "deslizando, o %s não arremessa" % action)
		Input.action_release("move_up")
	# recarregando: os dois arremessam
	for action in ["grenade", "gear"]:
		await _reset()
		p.ammo[p.weapon] = 1
		p._start_reload()
		await _frames(3)
		check(p.is_reloading(), "está recarregando")
		await _tap(action, 2)
		check(p.state == "throw", "recarregando, o %s arremessa" % action)
	# o mesmo arco e o mesmo alcance: a garrafa sai igual à granada
	var speeds := {}
	for action in ["grenade", "gear"]:
		for target in [Vector3(9, 0, 3), Vector3(40, 0, 0)]:
			await _reset()
			p.rotation.y = 0.0 # a mão sai do mesmo lugar nos dois
			p.aim_point = target
			p._throwing = "molotov" if action == "gear" else "grenade"
			p._release_throw()
			var flying := _flying()
			check(flying.size() == 1, "saiu uma coisa no ar")
			speeds["%s%s" % [action, target]] = (flying[0] as RigidBody3D).linear_velocity if not flying.is_empty() else Vector3.ZERO
	for target in [Vector3(9, 0, 3), Vector3(40, 0, 0)]:
		var a: Vector3 = speeds["grenade%s" % target]
		var b: Vector3 = speeds["gear%s" % target]
		check(a.is_equal_approx(b), "mesma velocidade da granada para %s (%s e %s)" % [target, a, b])
	# e a granada continua igual
	await _reset()
	await _tap("grenade")
	check(p.grenades == 2 and p.gear_count == 3, "o G gasta só a granada")

func _test_both_keys() -> void:
	await _reset()
	Input.action_press("gear")
	Input.action_press("grenade")
	await _frames(2)
	Input.action_release("gear")
	Input.action_release("grenade")
	await _frames(40)
	var spent: int = (3 - p.grenades) + (3 - p.gear_count)
	check(spent == 1, "F e G juntos: só um sai (saíram %d)" % spent)

func _test_held_after_shop() -> void:
	await _reset()
	main.open_shop()
	p.gear = "molotov"
	p.gear_count = 3
	Input.action_press("gear")
	await process_frame
	main.close_shop()
	p.gear = "molotov"
	p.gear_count = 3
	for i in 90:
		await physics_frame
	check(p.gear_count == 3, "o F segurado ao fechar a loja não arremessa (%d)" % p.gear_count)
	Input.action_release("gear")
	await _frames(60)
	await _tap("gear", 40)
	check(p.gear_count == 2, "soltando e apertando de novo, arremessa (%d)" % p.gear_count)

func _test_breaks_on_floor() -> void:
	await _reset()
	var got: Array = await _drop(OPEN + Vector3(0, 2.5, 0), Vector3.ZERO)
	check(got[0] != null, "a garrafa quebra no chão")
	if got[0] == null:
		return
	var at: Vector3 = got[0]
	check(Vector2(at.x - OPEN.x, at.z - OPEN.z).length() < 0.6 and absf(at.y) < 0.01, "o fogo abre onde caiu, no chão (%s)" % at)
	check("molotov_break" in sounds, "som da garrafa quebrando")
	check(_bottles().is_empty(), "a garrafa some ao quebrar")
	var h: Node3D = _pools()[0]
	check(h.radius == 1.5 and h.life == 6.0, "poça de 1,5 m de raio por 6 s (%.1f m, %.1f s)" % [h.radius, h.life])
	check(h.infected_dps == 60.0 and h.boss_dps == 25.0 and h.player_dps == 12.0 and h.afterburn == 3.0, "os danos do fogo")
	# um corredor (110 de vida) passa só 0,75 s no fogo e mesmo assim morre queimado depois de sair
	var z: Zombie = main._make_zombie(OPEN + Vector3(8, 0, 0))
	z.hp = 110.0
	z.speed = 0.0
	z.state = "chase"
	z.set_physics_process(false)
	z.catch_fire(h.infected_dps, 0.75, h.afterburn)
	for i in 300:
		if z.on_fire():
			z._tick_fire(1.0 / 60.0)
	check(z.state == "dead", "o corredor morre queimado depois de atravessar a poça (%s, %.0f de vida)" % [z.state, z.hp])
	check(main.sfx.has_sound("molotov_break") and main.sfx.has_sound("bottle_tap"), "os sons da garrafa existem")

func _test_wall() -> void:
	await _reset()
	var half := ArenaLayout.HALF_SIZE
	for dir in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		sounds.clear()
		var from: Vector3 = dir * (half - 3.0) + Vector3(5.0 * dir.z, 1.6, 5.0 * dir.x)
		var got: Array = await _drop(from, dir * 12.0 + Vector3(0, 1.0, 0))
		check(got[0] != null, "jogada no muro %s, quebra no chão" % dir)
		if got[0] == null:
			continue
		var at: Vector3 = got[0]
		check(absf(at.x) < half and absf(at.z) < half and not ArenaLayout.is_blocked(at, -0.05), "o fogo abre dentro da arena, fora das peças (%s)" % at)
		check("bottle_tap" in sounds, "toque de vidro ao bater no muro %s" % dir)

func _test_every_piece() -> void:
	await _reset()
	var spots: Array = []
	for o in ArenaLayout.OBSTACLES:
		for part in ArenaLayout.boxes(o):
			spots.append([o["id"], part["pos"]])
	for t in ArenaLayout.TUNNELS:
		spots.append(["boca " + str(t["pos"]), ArenaLayout.tunnel_footprint(t)["pos"]])
		spots.append(["painel da boca " + str(t["pos"]), (t["pos"] as Vector3) + ArenaLayout.tunnel_dir(t) * 0.2])
	for s in spots:
		var base: Vector3 = s[1]
		var got: Array = await _drop(Vector3(base.x, 4.5, base.z), Vector3.ZERO)
		check(got[0] != null and got[1] < 8.0, "em cima de %s: não some nem fica presa (%.1f s)" % [s[0], got[1]])
		if got[0] == null:
			continue
		var at: Vector3 = got[0]
		check(not ArenaLayout.is_blocked(at, -0.05), "em cima de %s: o fogo abre no chão livre (%s)" % [s[0], at])
		check(absf(at.x) < ArenaLayout.HALF_SIZE and absf(at.z) < ArenaLayout.HALF_SIZE, "em cima de %s: dentro da arena" % s[0])

func _test_gone_at_phase_change() -> void:
	await _reset()
	main.spawn_molotov(OPEN + Vector3(0, 6, 0), Vector3.ZERO)
	await _frames(5)
	main.open_shop()
	check(_pools().is_empty() and _bottles().filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).is_empty(),
		"a garrafa no ar some quando a loja abre")
	main.close_shop()
	await _frames(120)
	check(_pools().is_empty() and _bottles().is_empty(), "e não acende na fase seguinte")

func _test_in_the_hand() -> void:
	for case in [["gear", true], ["grenade", false]]:
		await _reset()
		Input.action_press(case[0])
		await _frames(2)
		Input.action_release(case[0])
		await _frames(8)
		var rig: SoldierRig = p.rig
		check(rig.bottle.visible == case[1], "%s: garrafa na mão %s" % [case[0], "sim" if case[1] else "não"])
		check(rig.grenade.visible == not case[1], "%s: granada na mão %s" % [case[0], "não" if case[1] else "sim"])
		await _frames(40)
		check(not rig.bottle.visible and not rig.grenade.visible, "depois do arremesso a mão fica vazia")
