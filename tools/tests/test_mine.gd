extends "res://tools/tests/test_base.gd"
## Mina na tecla F: deixa à frente dos pés, arma em 1 s, explode uma vez quando infectado ou boss pisa (nunca com o
## soldado), fere como a granada (no boss um quarto e sem interromper) e some sem explodir na troca de fase.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_mina.txt" # nunca o recorde de verdade
const FAR := Vector3(14, 0, -14) # longe do soldado: ninguém ataca

var main: Node
var p: Player
var booms := 0

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = TMP
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(20)
	main.sfx.played.connect(func(n: String, _positional: bool) -> void: booms += int(n == "explosion"))
	if not ResourceLoader.exists("res://scripts/mine.gd"):
		check(false, "existe a mina (scripts/mine.gd)")
		finish()
		return
	await _test_place()
	await _test_blocked_spot()
	await _test_no_mine()
	await _test_arming()
	await _test_who_triggers()
	await _test_fires_once()
	await _test_same_as_grenade()
	await _test_boss()
	await _test_phase_end()
	await _test_phase_change()
	await _test_final_scene()
	DirAccess.remove_absolute(TMP)
	main.queue_free()
	await process_frame
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Soldado parado no meio olhando para -Z, sem infectado, fogo nem mina, com 3 minas e 3 granadas.
func _reset() -> void:
	for a in ["grenade", "gear", "slide", "move_up", "sprint"]:
		Input.action_release(a)
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	main.start_phase(1)
	main.pending = 0
	p.dead = false
	p.state = "aim"
	p.controls_locked = false
	main._release_lock = false
	main._close_lock = 0.0
	p.health = p.max_health
	p.armor = 0.0
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p.rotation.y = 0.0
	p.aim_point = Vector3(0, 0, -10)
	p.grenades = 3
	p.gear = "mina"
	p.gear_count = 3
	p.untouchable = false
	booms = 0
	await _frames(3)

func _mines() -> Array:
	return get_nodes_in_group("mines")

func _mine(at: Vector3, armed := true) -> Node3D:
	main.place_mine(at)
	var m: Node3D = _mines().back()
	if armed:
		m.set_physics_process(false)
		m._t = 2.0
		m.set_physics_process(true)
	return m

func _zombie(at: Vector3, hp := 10000.0, state := "chase") -> Zombie:
	var z: Zombie = main._make_zombie(at)
	z.killed.connect(main._on_zombie_killed)
	z.speed = 0.0
	z.hp = hp
	z.state = state
	z.collision_layer = 4
	z.model.position.y = 0.0
	z.set_physics_process(false) # parado onde foi posto
	return z

func _tap() -> void:
	Input.action_press("gear")
	await _frames(2)
	Input.action_release("gear")

# ---------------- testes ----------------

func _test_place() -> void:
	await _reset()
	await _tap()
	check(p.state == "place", "o F começa a deixar a mina (%s)" % p.state)
	await _frames(8)
	check(p.rig.mine.visible, "a mina aparece na mão esquerda")
	check(_mines().is_empty() and p.gear_count == 3, "ainda na mão")
	await _frames(40)
	check(p.gear_count == 2 and p.grenades == 3, "gasta uma mina e nenhuma granada (%d)" % p.gear_count)
	check(_mines().size() == 1, "uma mina no chão")
	check(p.state == "aim" and not p.rig.mine.visible, "a mão volta e fica vazia")
	if _mines().is_empty():
		return
	var at: Vector3 = _mines()[0].global_position
	check(at.z < -0.35 and at.z > -0.9 and absf(at.x) < 0.4 and absf(at.y) < 0.01, "à frente dos pés, no chão (%s)" % at)
	# segurando o F não deixa outra
	await _reset()
	Input.action_press("gear")
	await _frames(90)
	Input.action_release("gear")
	check(_mines().size() == 1 and p.gear_count == 2, "segurando o F, uma só (%d)" % _mines().size())

## De frente para uma peça ou para o poço, a mina não sai e não se gasta.
func _test_blocked_spot() -> void:
	var checked := 0
	var spots: Array = []
	var o: Dictionary = ArenaLayout.OBSTACLES[0]
	spots.append((ArenaLayout.boxes(o)[0]["pos"] as Vector3))
	var t: Dictionary = ArenaLayout.TUNNELS[0]
	spots.append(ArenaLayout.tunnel_footprint(t)["pos"] as Vector3)
	for spot in spots:
		# um ponto livre ao lado, com o soldado virado para a peça
		for dir in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var feet := Vector3(spot.x, 0, spot.z)
			var steps := 0
			while ArenaLayout.is_blocked(feet, 0.05) and steps < 100:
				feet += dir * 0.05
				steps += 1
			if ArenaLayout.is_blocked(feet - dir * 0.55, 0.0) and absf(feet.x) < 26.0 and absf(feet.z) < 26.0:
				checked += 1
				await _reset()
				p.global_position = feet
				p.rotation.y = atan2(dir.x, dir.z) # olhando de volta para a peça
				p.aim_point = feet - dir * 6.0
				await _tap()
				await _frames(50)
				check(p.gear_count == 3 and _mines().is_empty(), "não deixa mina dentro de peça ou poço (%s)" % feet)
				break
	check(checked == 2, "testou uma peça e um poço (%d)" % checked)

func _test_no_mine() -> void:
	for case in [["", 0], ["mina", 0]]:
		await _reset()
		p.gear = case[0]
		p.gear_count = case[1]
		await _tap()
		await _frames(50)
		check(_mines().is_empty() and p.state == "aim", "sem mina o F não faz nada")

func _test_arming() -> void:
	await _reset()
	var z := _zombie(FAR)
	main.place_mine(FAR)
	await _frames(50)
	check(_mines().size() == 1 and z.hp == 10000.0, "antes de 1 s não dispara")
	await _frames(20)
	check(_mines().is_empty() and z.hp < 10000.0 and booms == 1, "armada, o infectado em cima dispara")

func _test_who_triggers() -> void:
	# o soldado em cima não dispara
	await _reset()
	_mine(p.global_position)
	await _frames(120)
	check(_mines().size() == 1 and booms == 0 and p.health == p.max_health, "o soldado em cima não dispara")
	# quem ainda sai do chão e a metade rastejando também não
	for state in ["rise", "crawl", "dead"]:
		await _reset()
		_zombie(FAR, 10000.0, state)
		_mine(FAR)
		await _frames(30)
		check(_mines().size() == 1 and booms == 0, "infectado em '%s' não dispara" % state)
	# a 0,9 m dispara; um pouco além, não
	await _reset()
	_zombie(FAR + Vector3(1.1, 0, 0))
	_mine(FAR)
	await _frames(30)
	check(_mines().size() == 1, "a 1,1 m não dispara")
	_zombie(FAR + Vector3(0.0, 0, 0.85))
	await _frames(5)
	check(_mines().is_empty() and booms == 1, "a 0,85 m dispara")

func _test_fires_once() -> void:
	await _reset()
	_zombie(FAR + Vector3(0.4, 0, 0))
	_zombie(FAR + Vector3(-0.4, 0, 0))
	_mine(FAR)
	_mine(FAR + Vector3(3.0, 0, 0)) # outra ao alcance da explosão: não dispara por isso
	await _frames(30)
	check(booms == 1, "uma explosão só (%d)" % booms)
	check(_mines().size() == 1, "a mina vizinha fica no chão (%d)" % _mines().size())

func _test_same_as_grenade() -> void:
	var lost := {}
	var hurt := {}
	for kind in ["grenade", "mine"]:
		await _reset()
		p.global_position = Vector3(2.0, 0, 0)
		var z := _zombie(Vector3(0.5, 0, 0))
		if kind == "grenade":
			main.explode(Vector3(0, 0.1, 0))
		else:
			_mine(Vector3.ZERO)
			await _frames(5)
		lost[kind] = 10000.0 - z.hp
		hurt[kind] = p.max_health - p.health
	check(lost["grenade"] > 0.0 and absf(lost["grenade"] - lost["mine"]) < 1.0, "o mesmo dano no infectado (%s)" % lost)
	check(hurt["grenade"] > 0.0 and absf(hurt["grenade"] - hurt["mine"]) < 1.0, "e no soldado (%s)" % hurt)

## O boss dispara a mina, leva um quarto da granada e não para o que está fazendo.
func _test_boss() -> void:
	for path in ["res://scripts/boss/abominacao.gd", "res://scripts/boss/rei_dos_esporos.gd"]:
		var lost := {}
		for kind in ["grenade", "mine"]:
			await _reset()
			var b: Boss = load(path).new()
			b.setup(main, p)
			b.position = FAR
			main.world.add_child(b)
			b.start_walking()
			b.set_physics_process(false)
			b.hp = 50000.0
			var doing := b.state
			if kind == "grenade":
				main.explode(FAR + Vector3(0, 0.1, 0))
				check(b.state == "hurt", "a granada continua interrompendo (%s)" % b.state)
			else:
				_mine(FAR + Vector3(b.spec.capsule_radius + 0.7, 0, 0))
				await _frames(5)
				check(_mines().is_empty(), "o boss pisando dispara")
				check(b.state == doing, "a mina não interrompe o boss (%s)" % b.state)
			lost[kind] = 50000.0 - b.hp
			b.free()
		# a mina explode um pouco mais longe do centro: compara o dano por força da explosão
		var far_k: float = 1.0 - 0.1 / main.BLAST_RADIUS
		check(absf(lost["grenade"] - (70.0 + 200.0 * far_k) * 4.0) < 2.0, "granada no boss continua 4 vezes (%.0f)" % lost["grenade"])
		check(lost["mine"] > 0.0 and lost["mine"] < lost["grenade"] * 0.3, "a mina faz um quarto da granada no boss (%.0f contra %.0f)" % [lost["mine"], lost["grenade"]])

func _test_phase_end() -> void:
	await _reset()
	await _tap()
	await _frames(50)
	_mine(FAR)
	p.gear_count = 1 # duas no chão, uma no bolso
	var before := booms
	main._phase_done()
	await _frames(2)
	check(_mines().is_empty() and booms == before, "no fim da fase as minas saem do chão sem explodir")
	check(p.gear_count == 3, "e voltam para o bolso (%d)" % p.gear_count)
	main.open_shop()
	check(main.shop.stock["mina"] == 3, "na loja estão guardadas (%d)" % main.shop.stock["mina"])
	main.close_shop()
	check(p.gear == "mina" and p.gear_count == 3, "e saem de novo na fase seguinte")

func _test_phase_change() -> void:
	await _reset()
	_mine(FAR)
	main.start_phase(2)
	await _frames(2)
	check(_mines().is_empty() and booms == 0, "na troca de fase a mina some sem explodir")

func _test_final_scene() -> void:
	await _reset()
	main.start_rescue_test(0)
	await _frames(5)
	_mine(FAR)
	main.start_ending()
	await _frames(5)
	check(_mines().is_empty() and booms == 0, "antes da cena final a mina some sem explodir")
