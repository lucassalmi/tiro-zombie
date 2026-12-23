extends "res://tools/tests/test_base.gd"
## Ninguém fica preso nas peças novas (caminhão, trincheira, bloqueio e pneus): a horda dos 4 túneis, o soldado
## contornando colado, andando e no Shift, e os dois chefes. Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const PER_TUNNEL := 16 # 64 infectados
const SPAWN_EVERY := 20 # quadros entre uma leva e outra (um por túnel)
const HORDE_FRAMES := 2700 # 45 s: o túnel mais longe mais lento chega em uns 35 s
const STILL_FRAMES := 240 # 4 s
const STILL_MOVE := 0.5 # m
const ARRIVED := Zombie.ATTACK_RANGE + 0.15
const HUG := 0.22 # o soldado mira a esta distância da peça: menos que o raio dele (0,35), então vai raspando
const WAYPOINT_REACH := 0.45
const STALL_FRAMES := 30 # meio segundo
const STALL_MOVE := 0.4
const BOSSES: Array[String] = ["res://scripts/boss/abominacao.gd", "res://scripts/boss/rei_dos_esporos.gd"]
const BOSS_FRAMES := 1800 # 30 s

# por peça, no espaço dela: onde o soldado fica (atrás de um lado e do outro) e a volta que ele dá colado
const PIECES := {
	"caminhao": {"spots": [Vector2(2.1, 0), Vector2(-2.1, 0)],
		"loop": [Vector2(-1.5, -2.8), Vector2(1.5, -2.8), Vector2(1.5, 2.8), Vector2(-1.5, 2.8)], "out": [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]},
	"trincheira": {"spots": [Vector2(1.2, 0.8), Vector2(3.4, 3.0)], # dentro da quina e por fora dela
		"loop": [Vector2(-2.7, 1.5), Vector2(1.9, 1.5), Vector2(1.9, -2.3), Vector2(2.7, -2.3), Vector2(2.7, 2.3), Vector2(-2.7, 2.3)],
		"out": [Vector2(-1, -1), Vector2(-1, -1), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]},
	"bloqueio": {"spots": [Vector2(0, 1.2), Vector2(0, -1.0)],
		"loop": [Vector2(-2.75, -0.35), Vector2(2.75, -0.35), Vector2(2.75, 0.43), Vector2(-2.75, 0.43)], "out": [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]},
	"pneus": {"spots": [Vector2(0, 1.0), Vector2(0, -1.0)],
		"loop": [Vector2(-2.68, -0.4), Vector2(2.68, -0.4), Vector2(2.68, 0.4), Vector2(-2.68, 0.4)], "out": [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]},
}

var main: Node
var p: Player

func _piece(id: String) -> Dictionary:
	for o in ArenaLayout.OBSTACLES:
		if o["id"] == id:
			return o
	return {}

func _world(o: Dictionary, local: Vector2) -> Vector3:
	return (o["pos"] as Vector3) + Vector3(local.x, 0, local.y).rotated(Vector3.UP, deg_to_rad(o["rot_y"]))

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

func _zombie(pos: Vector3, runner: bool) -> Zombie:
	var z := Zombie.new()
	z.setup(main, p, 0.0)
	z.runner = runner
	z.speed = randf_range(3.3, 4.3) if runner else randf_range(1.5, 2.2)
	z.position = pos
	main.zombies_node.add_child(z)
	return z

func _place(at: Vector3) -> void:
	p.global_position = at
	p.velocity = Vector3.ZERO
	p._push = Vector3.ZERO

## 64 infectados saindo dos 4 túneis, o soldado parado em `at`. Quem chega nele sai de cena (senão a fila atrás
## dos que já chegaram contaria como preso). Preso: andou menos de 0,5 m em 4 s sem estar atacando.
func _horde(label: String, at: Vector3) -> void:
	seed(7)
	var crowd: Array[Zombie] = []
	var born := {} # infectado -> quadro em que nasceu
	var last := {} # infectado -> posição 4 s antes
	var stuck := {}
	var arrived := 0
	for f in HORDE_FRAMES:
		if f % SPAWN_EVERY == 0 and born.size() < PER_TUNNEL * ArenaLayout.TUNNELS.size():
			for t in ArenaLayout.TUNNELS:
				var d := ArenaLayout.tunnel_dir(t)
				var z := _zombie(ArenaLayout.tunnel_mouth(t) + d * 1.0 + Vector3(d.z, 0, -d.x) * randf_range(-1.2, 1.2), randf() < 0.35)
				crowd.append(z)
				born[z] = f
		_place(at)
		await physics_frame
		for z in crowd.duplicate():
			var age: int = f - born[z]
			if z.state != "rise" and _flat(z.global_position - at) <= ARRIVED:
				arrived += 1
				crowd.erase(z)
				z.queue_free()
			elif age % STILL_FRAMES == 0:
				if age >= STILL_FRAMES * 2 and z.state == "chase" and _flat(z.global_position - last[z]) < STILL_MOVE:
					stuck[z.get_instance_id()] = z.global_position
				last[z] = z.global_position
		if born.size() == PER_TUNNEL * ArenaLayout.TUNNELS.size() and crowd.is_empty():
			break
	var left: Array = crowd.map(func(z: Zombie) -> Vector3: return z.global_position.snappedf(0.1))
	print("horda %s: nasceram %d, chegaram %d, presos %d" % [label, born.size(), arrived, stuck.size()])
	check(born.size() >= 60, "%s: horda de 60 ou mais (%d)" % [label, born.size()])
	check(stuck.is_empty(), "%s: 0 presos (%d: %s)" % [label, stuck.size(), str(stuck.values())])
	check(crowd.is_empty(), "%s: todos chegam (faltaram %d: %s)" % [label, crowd.size(), str(left)])
	for z in crowd:
		z.queue_free()
	await physics_frame

func _steer(dir: Vector2) -> void:
	for pair in [["move_right", dir.x], ["move_left", -dir.x], ["move_down", dir.y], ["move_up", -dir.y]]:
		if pair[1] > 0.0:
			Input.action_press(pair[0], pair[1])
		else:
			Input.action_release(pair[0])

## O soldado dá a volta na peça raspando nela, nos dois sentidos.
func _hug(id: String, sprint: bool, backwards: bool) -> void:
	var o := _piece(id)
	var data: Dictionary = PIECES[id]
	var points: Array[Vector3] = []
	for i in data["loop"].size():
		points.append(_world(o, data["loop"][i] + data["out"][i] * HUG))
	if backwards:
		points.reverse()
	points.append(points[0])
	points.append(points[1])
	_place(points[0])
	await _frames(5)
	if sprint:
		Input.action_press("sprint")
	var length := 0.0
	for i in range(1, points.size()):
		length += points[i - 1].distance_to(points[i])
	var speed := Player.SPRINT_SPEED if sprint else Player.WALK_SPEED
	var limit := int(length / speed * 1.8 / DT) + 30
	var next := 1
	var frames := 0
	var stalls := 0
	var mark := p.global_position
	while next < points.size() and frames < limit:
		var to := points[next] - p.global_position
		if _flat(to) < WAYPOINT_REACH:
			next += 1
			continue
		_steer(Vector2(to.x, to.z).normalized())
		p.stamina = 100.0
		await physics_frame
		frames += 1
		if frames % STALL_FRAMES == 0:
			if _flat(p.global_position - mark) < STALL_MOVE:
				stalls += 1
			mark = p.global_position
	_steer(Vector2.ZERO)
	Input.action_release("sprint")
	var label := "%s %s%s" % [id, "no Shift" if sprint else "andando", ", ao contrário" if backwards else ""]
	check(next == points.size() and stalls == 0, "soldado contorna %s colado sem travar (ponto %d de %d, %d paradas, em %s)" % [label, next, points.size(), stalls, str(p.global_position.snappedf(0.1))])

## O chefe sai da frente de cada túnel e tem de chegar no soldado sem ficar 4 s no lugar enquanto anda.
func _boss(script: GDScript, label: String, at: Vector3) -> void:
	for t in ArenaLayout.TUNNELS:
		for old in main.world.get_children():
			if old.get_script() == script:
				old.free()
		for z in get_nodes_in_group("zombies"):
			z.free()
		_place(at)
		main._cam_pos = at
		await _frames(3)
		var b: CharacterBody3D = script.new()
		b.setup(main, p)
		b.position = ArenaLayout.tunnel_mouth(t) + ArenaLayout.tunnel_dir(t) * 1.5
		main.world.add_child(b)
		b.start_walking()
		for cd in ["summon_cd", "spit_cd", "_offscreen_summon_left"]:
			if cd in b:
				b.set(cd, 1.0e9)
		var best := 1.0e9
		var mark := b.global_position
		var frozen := 0
		for f in BOSS_FRAMES:
			_place(at)
			p.health = p.max_health
			await physics_frame
			best = minf(best, _flat(b.global_position - at))
			if best < 3.0:
				break
			if (f + 1) % STILL_FRAMES == 0:
				frozen += int(b.state in ["walk", "run"] and _flat(b.global_position - mark) < STILL_MOVE)
				mark = b.global_position
		check(best < 3.0 and frozen == 0, "%s do %s com o soldado %s: chega (a %.1f m, %s) sem travar (%d)" % [label, t["id"], str(at.snappedf(0.1)), best, b.state, frozen])
		b.free()

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_pecas.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	p = main.player
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.free()
	await _frames(30)
	for id in PIECES:
		if _piece(id).is_empty():
			check(false, "existe a peça " + id)
			finish()
			return
	TestImmortal.set_on(p, true)
	var only: PackedStringArray = OS.get_cmdline_user_args() # "soldado", "horda" ou "chefes"; sem nada, tudo
	if only.is_empty() or only.has("soldado"):
		for id in PIECES:
			for sprint in [false, true]:
				for backwards in [false, true]:
					await _hug(id, sprint, backwards)
	if only.is_empty() or only.has("horda"):
		for id in PIECES:
			for i in PIECES[id]["spots"].size():
				await _horde("%s, lado %d" % [id, i + 1], _world(_piece(id), PIECES[id]["spots"][i]))
	if only.is_empty() or only.has("chefes"):
		for path in BOSSES:
			for id in PIECES:
				for spot in PIECES[id]["spots"]:
					await _boss(load(path), path.get_file().get_basename(), _world(_piece(id), spot))
	finish()
