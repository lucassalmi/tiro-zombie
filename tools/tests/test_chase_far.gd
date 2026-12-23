extends "res://tools/tests/test_base.gd"
## De qualquer ponto do mapa se chega no soldado: ninguém fica indo e voltando atrás de um obstáculo porque o
## caminho troca de lado a cada refazer. Um infectado sozinho por ponto (não se empurram). Rodar com: --fixed-fps 60

const GRID_STEP := 2.0 # m entre um ponto de partida e outro
const GRID_HALF := 24.0
const GRID_FRAMES := 3600 # 60 s: o ponto mais longe, o mais lento e a volta pelos obstáculos cabem em uns 45 s
const ARRIVED := Zombie.ATTACK_RANGE + 0.15
# onde o soldado deixava infectado preso para sempre (nos sacos, nos caixotes e na caminhonete)
const SPOTS: Array[Vector3] = [Vector3(-15.1, 0, 9.9), Vector3(9, 0, 8.5), Vector3(-19, 0, 8)]

const BOSS_FROM := Vector3(-23.3, 0, -13.1) # daqui o Rei também ficava preso nos sacos, com o soldado em SPOTS[0]
const BOSS_FRAMES := 1800 # 30 s

var main: Node
var p: Player

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _grid(at: Vector3) -> void:
	seed(11)
	var crowd: Array[Zombie] = []
	for gx in range(int(GRID_HALF * 2.0 / GRID_STEP) + 1):
		for gz in range(int(GRID_HALF * 2.0 / GRID_STEP) + 1):
			var from := Vector3(-GRID_HALF + gx * GRID_STEP, 0, -GRID_HALF + gz * GRID_STEP)
			if ArenaLayout.is_blocked(from, 0.5):
				continue
			var z := Zombie.new()
			z.setup(main, p, 0.0)
			z.runner = false
			z.speed = randf_range(1.5, 2.2)
			z.position = from
			main.zombies_node.add_child(z)
			z.collision_mask = 1 # só o cenário
			crowd.append(z)
	var total := crowd.size()
	for f in GRID_FRAMES:
		p.global_position = at
		p.velocity = Vector3.ZERO
		p._push = Vector3.ZERO
		await physics_frame
		for z in crowd.duplicate():
			if z.state != "rise" and _flat(z.global_position - at) <= ARRIVED:
				crowd.erase(z)
				z.queue_free()
		if crowd.is_empty():
			break
	var left: Array = crowd.map(func(z: Zombie) -> Vector3: return z.global_position.snappedf(0.1))
	print("soldado em %s: %d partidas, %d não chegam" % [str(at.snappedf(0.1)), total, crowd.size()])
	check(total >= 500, "o mapa inteiro tem pontos de partida (%d)" % total)
	check(crowd.is_empty(), "de todo o mapa se chega no soldado em %s (%d de %d não chegam: %s)" % [str(at.snappedf(0.1)), crowd.size(), total, str(left.slice(0, 8))])
	for z in crowd:
		z.queue_free()
	await physics_frame

func _king() -> void:
	var at := SPOTS[0]
	p.global_position = at
	main._cam_pos = at
	var b: CharacterBody3D = load("res://scripts/boss/rei_dos_esporos.gd").new()
	b.setup(main, p)
	b.position = BOSS_FROM
	main.world.add_child(b)
	b.start_walking()
	for cd in ["summon_cd", "spit_cd", "_offscreen_summon_left"]:
		if cd in b:
			b.set(cd, 1.0e9)
	var best := 1.0e9
	for f in BOSS_FRAMES:
		p.global_position = at
		p.velocity = Vector3.ZERO
		p._push = Vector3.ZERO
		p.health = p.max_health
		await physics_frame
		best = minf(best, _flat(b.global_position - at))
		if best < 3.0:
			break
	check(best < 3.0, "o Rei chega no soldado em %s (chegou a %.1f m, em %s)" % [str(at.snappedf(0.1)), best, str(b.global_position.snappedf(0.1))])
	b.free()

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_longe.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	p = main.player
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.free()
	for i in 30:
		await physics_frame
	TestImmortal.set_on(p, true)
	for at in SPOTS:
		await _grid(at)
	for z in get_nodes_in_group("zombies"):
		z.free()
	await _king()
	finish()
