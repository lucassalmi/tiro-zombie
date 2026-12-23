extends "res://tools/tests/test_base.gd"
## Golpe de perto: o atacante dá um passo à frente enquanto levanta o braço. Quem só anda para trás leva o golpe;
## quem corre com Shift (ou desliza) ainda escapa. Vale para o infectado e para o tapa dos bosses (Boss base).
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0

var main: Node
var p: Player
var hits: Array[float] = []

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_melee_lunge.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	p.hurt.connect(func(amount: float) -> void: hits.append(amount))
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(30)
	for speed in [0.0, Player.WALK_SPEED, Player.SPRINT_SPEED]:
		await _test_zombie(speed, false)
		await _test_boss(speed)
	await _test_zombie(Player.WALK_SPEED, true)
	check(Boss.PUNCH_DAMAGE == 34.0, "o golpe do chefe tira 34 (%.0f)" % Boss.PUNCH_DAMAGE)
	check(Boss.PUNCH_DAMAGE + Abominacao.CHARGE_DAMAGE == 99.0, "golpe + investida deixam 1 de vida")
	finish()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _reset_soldier() -> void:
	p.dead = false
	TestImmortal.set_on(p, false)
	p.health = 100.0
	p.state = "aim"
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	p._push = Vector3.ZERO
	main._cam_pos = Vector3.ZERO
	hits.clear()

## Enquanto `attacker.state == attack_state` o soldado anda para +x na velocidade dada (0 = fica parado).
func _watch(attacker: Node3D, attack_state: String, speed: float, seconds: float) -> void:
	var started := false
	for i in int(seconds / DT):
		await physics_frame
		if attacker.state == attack_state:
			started = true
		if started and speed > 0.0 and is_instance_valid(attacker) and attacker.state == attack_state:
			p.global_position += Vector3(speed * DT, 0, 0)
	check(started, "o atacante começou o golpe (%s)" % attack_state)

func _test_zombie(speed: float, runner: bool) -> void:
	_reset_soldier()
	var z := Zombie.new()
	z.setup(main, p, 0.0)
	z.runner = runner
	z.speed = 3.8 if runner else 1.8
	z.position = Vector3(-1.2, 0, 0)
	main.zombies_node.add_child(z)
	await _watch(z, "attack", speed, 3.0)
	if runner:
		check(hits.is_empty(), "o corredor não avança: quem anda a %.1f m/s escapa (%s)" % [speed, str(hits)])
	elif speed < Player.SPRINT_SPEED:
		check(not hits.is_empty() and hits[0] == Zombie.ATTACK_DAMAGE, "infectado acerta quem anda a %.1f m/s (%s)" % [speed, str(hits)])
	else:
		check(hits.is_empty(), "quem corre a %.1f m/s escapa do infectado (%s)" % [speed, str(hits)])
	z.free()

func _test_boss_script() -> GDScript:
	return load("res://scripts/boss/abominacao.gd")

func _test_boss(speed: float) -> void:
	_reset_soldier()
	var script := _test_boss_script()
	var b: CharacterBody3D = script.new()
	b.setup(main, p)
	b.position = Vector3(-1.8, 0, 0)
	main.world.add_child(b)
	b.start_walking()
	b.charge_cd = 100.0
	await _watch(b, "punch", speed, 3.0)
	if speed < Player.SPRINT_SPEED:
		check(hits == ([Boss.PUNCH_DAMAGE] as Array[float]), "o tapa do boss acerta quem anda a %.1f m/s (%s)" % [speed, str(hits)])
	else:
		check(hits.is_empty(), "quem corre a %.1f m/s escapa do tapa (%s)" % [speed, str(hits)])
	b.free()
