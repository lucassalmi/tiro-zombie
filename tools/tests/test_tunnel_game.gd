extends "res://tools/tests/test_base.gd"
## Os túneis dentro do jogo: o infectado nasce perto de uma boca e fora da tela, o soldado parado na boca faz a horda
## vir dos outros túneis, o gemido não vira coro, os extras do Rei não nascem na boca, a horda contorna a boca e a
## metade rastejando para na beira dela. Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const FAR_ENOUGH := 13.0
const NEAR_MOUTH := 8.01
const HEAD := Vector3(0, 1.8, 0)
const EDGE_SLACK := -0.05 # o mesmo -SCREEN_SLACK do SpawnPicker

var main: Node
var cam: Camera3D
var groans := 0

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_tunel_jogo.txt" # nunca o recorde de verdade
	root.add_child(main)
	main.start_phase(1)
	main.pending = 0
	cam = main.cam
	main.sfx.played.connect(func(sound: String, _positional: bool) -> void: groans += 1 if sound == "tunnel_groan" else 0)
	await _settle(Vector3.ZERO)
	_test_negative_margin()
	await _test_born_near_tunnel()
	await _test_standing_on_the_mouth()
	await _test_no_choir()
	_test_king_extras()
	await _test_around_the_mouth()
	await _test_crawling_half()
	_test_same_horde()
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## O soldado parado onde se pede, e a câmera chega até ele.
func _settle(at: Vector3) -> void:
	var p: Player = main.player
	p.global_position = at
	p.velocity = Vector3.ZERO
	TestImmortal.set_on(p, true)
	await _frames(90)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.queue_free()
	await process_frame
	await process_frame

func _side(t: Dictionary) -> Vector3:
	var d := ArenaLayout.tunnel_dir(t)
	return Vector3(d.z, 0, -d.x)

func _spawn_many(n: int) -> Array[Zombie]:
	var before := get_nodes_in_group("zombies").duplicate()
	for i in n:
		main._spawn_zombie()
	var out: Array[Zombie] = []
	for z in get_nodes_in_group("zombies"):
		if not before.has(z):
			out.append(z as Zombie)
	return out

# ---------------- a tela ----------------

## O ponto do chão que aparece em (fx × largura, fy × altura) da tela.
func _ground_at(fx: float, fy: float) -> Vector3:
	var size := cam.get_viewport().get_visible_rect().size
	var pixel := Vector2(size.x * fx, size.y * fy)
	var origin := cam.project_ray_origin(pixel)
	var dir := cam.project_ray_normal(pixel)
	return origin + dir * (-origin.y / dir.y)

func _test_negative_margin() -> void:
	var edge := _ground_at(1.02, 0.5)
	check(not BossScreen.on_screen(cam, edge), "um pouco além da borda da tela já está fora")
	check(BossScreen.on_screen(cam, edge, EDGE_SLACK), "a margem negativa deixa a tela crescer para fora (5%)")
	check(not SpawnPicker.hidden(cam, edge), "e o picker não esconde infectado ali, na folga da borda")

# ---------------- nascer ----------------

func _test_born_near_tunnel() -> void:
	await _settle(Vector3.ZERO)
	var born := _spawn_many(40)
	check(born.size() == 40, "40 chamadas, 40 infectados (%d)" % born.size())
	var far_from_mouths := 0
	var in_mouth := 0
	var too_close := 0
	var seen := 0
	for z in born:
		var p := z.global_position
		var nearest := 99.0
		for t in ArenaLayout.TUNNELS:
			nearest = minf(nearest, Vector2(p.x - ArenaLayout.tunnel_mouth(t).x, p.z - ArenaLayout.tunnel_mouth(t).z).length())
		far_from_mouths += 1 if nearest > NEAR_MOUTH else 0
		in_mouth += 1 if ArenaLayout.in_any_tunnel(p, 0.0) else 0
		too_close += 1 if Vector2(p.x, p.z).length() < FAR_ENOUGH else 0
		seen += 1 if BossScreen.on_screen(cam, p) or BossScreen.on_screen(cam, p + HEAD) else 0
	check(far_from_mouths == 0, "todos a no máximo %.2f m de uma boca (%d fora)" % [NEAR_MOUTH, far_from_mouths])
	check(in_mouth == 0, "nenhum dentro de uma boca (%d)" % in_mouth)
	check(too_close == 0, "todos a %d m ou mais do soldado (%d perto)" % [int(FAR_ENOUGH), too_close])
	check(seen == 0, "nenhum aparece na tela (%d à vista)" % seen)
	await _clear_zombies()

## Review Focus 1: o soldado parado na boca. A horda vem dos outros túneis.
func _test_standing_on_the_mouth() -> void:
	var north: Dictionary = ArenaLayout.TUNNELS[0]
	var soldier := ArenaLayout.tunnel_mouth(north) + ArenaLayout.tunnel_dir(north) * 1.0
	await _settle(soldier)
	var born := _spawn_many(40)
	var close := 0
	var seen := 0
	var by_north := 0
	var from_others := 0
	for z in born:
		var p := z.global_position
		close += 1 if Vector2(p.x - soldier.x, p.z - soldier.z).length() < FAR_ENOUGH else 0
		seen += 1 if BossScreen.on_screen(cam, p) or BossScreen.on_screen(cam, p + HEAD) else 0
		var mouth := ArenaLayout.tunnel_mouth(north)
		by_north += 1 if Vector2(p.x - mouth.x, p.z - mouth.z).length() < SpawnPicker.RING_MAX else 0
		for i in range(1, ArenaLayout.TUNNELS.size()): # os outros três túneis: cada um nasce no anel da sua boca
			var other := ArenaLayout.tunnel_mouth(ArenaLayout.TUNNELS[i])
			if Vector2(p.x - other.x, p.z - other.z).length() <= NEAR_MOUTH:
				from_others += 1
				break
	check(born.size() == 40, "parado na boca: 40 nasceram (%d)" % born.size())
	check(close == 0, "parado na boca: ninguém a menos de 13 m (%d)" % close)
	check(seen == 0, "parado na boca: ninguém na tela (%d)" % seen)
	check(by_north == 0, "parado na boca: ninguém a menos de 8 m da boca do norte (%d)" % by_north)
	check(from_others == born.size(), "parado na boca: todos nascem no anel de um dos outros 3 túneis, não em ponto solto (%d de %d)" % [from_others, born.size()])
	await _clear_zombies()

# ---------------- gemido ----------------

## O áudio toca em tempo real e o teste anda mais rápido que isso: sem calar as vozes, os gemidos de antes seguem
## "tocando" e o jogo derruba o próximo por falta de voz (limite de vozes do Sfx), o que não é o que se testa aqui.
func _silence() -> void:
	for p in main.sfx._pool3d:
		(p as AudioStreamPlayer3D).stop()

func _test_no_choir() -> void:
	await _settle(Vector3.ZERO)
	await _frames(300) # todas as bocas já podem gemer
	_silence()
	groans = 0
	_spawn_many(20)
	check(groans <= 4 and groans >= 1, "20 nascimentos no mesmo quadro: de 1 a 4 gemidos, um por túnel (%d)" % groans)
	await _clear_zombies()
	await _frames(250) # passou 4,0 s de jogo
	_silence()
	var before := groans
	_spawn_many(1)
	check(groans == before + 1, "depois de 4,0 s uma chamada toca de novo (%d)" % (groans - before))
	await _clear_zombies()

# ---------------- extras do Rei ----------------

func _test_king_extras() -> void:
	var inside := 0
	var total := 0
	for t in ArenaLayout.TUNNELS:
		var at := ArenaLayout.tunnel_mouth(t) + ArenaLayout.tunnel_dir(t) * 1.0
		for s in 20:
			var rng := RandomNumberGenerator.new()
			rng.seed = s
			for p in ReiDosEsporos.pick_cloud_points(at, 3, rng):
				total += 1
				inside += 1 if ArenaLayout.in_any_tunnel(p, 0.5) else 0
	check(total > 0 and inside == 0, "o Rei na boca: nenhum extra dentro de uma boca (%d de %d)" % [inside, total])

# ---------------- contornar a boca ----------------

## Review Focus 3: o infectado atrás do soldado, do outro lado da boca, contorna e chega.
func _test_around_the_mouth() -> void:
	var t: Dictionary = ArenaLayout.TUNNELS[2] # oeste
	var pos: Vector3 = t["pos"]
	var d := ArenaLayout.tunnel_dir(t)
	var side := _side(t)
	await _settle(pos + d * 2.0 + side * 4.0)
	var z: Zombie = main._make_zombie(pos + d * 2.0 - side * 4.0)
	var arrived := false
	var over := 0
	for f in 1200: # 20 s
		await physics_frame
		if not is_instance_valid(z):
			break
		over += 1 if ArenaLayout.in_any_tunnel(z.global_position, 0.0) else 0
		if z.state != "rise" and Vector2(z.global_position.x - main.player.global_position.x, z.global_position.z - main.player.global_position.z).length() <= 2.0:
			arrived = true
			break
	check(arrived, "o infectado do outro lado da boca chega a 2 m do soldado em até 20 s")
	check(over == 0, "e nunca passa por cima da boca (%d quadros)" % over)
	await _clear_zombies()

## Review Focus 5: a metade rastejando para antes de o corpo (cabeça e braços, até ~1,3 m à frente do quadril) chegar na boca.
func _body_over_mouth(z: Zombie, to: Vector3) -> bool:
	var dir := to - z.global_position
	dir.y = 0.0
	dir = dir.normalized()
	for reach in [0.0, Zombie.CRAWL_BODY_REACH * 0.5, Zombie.CRAWL_BODY_REACH]:
		if ArenaLayout.in_any_tunnel(z.global_position + dir * float(reach), 0.0):
			return true
	return false

func _test_crawling_half() -> void:
	var t: Dictionary = ArenaLayout.TUNNELS[0] # norte
	var pos: Vector3 = t["pos"]
	var d := ArenaLayout.tunnel_dir(t)
	var side := _side(t)
	var soldier := pos + d * 2.0 - side * 4.0
	await _settle(soldier)
	# longe: rasteja e para com o corpo todo fora da boca
	var z: Zombie = main._make_zombie(pos + d * 2.0 + side * 4.4)
	var guard := 0
	while z.state == "rise" and guard < 600:
		await physics_frame
		guard += 1
	check(z.state != "rise", "o infectado terminou de subir")
	var start_x := z.global_position.x
	z.explode_damage(z.hp + 1.0, side)
	check(z.state == "crawl", "a granada deixa só a metade rastejando (%s)" % z.state)
	var over := 0
	var frames := 0
	while is_instance_valid(z) and z.state == "crawl" and frames < 600:
		await physics_frame
		frames += 1
		if is_instance_valid(z):
			over += 1 if _body_over_mouth(z, soldier) else 0
	check(over == 0, "a metade rastejando nunca põe cabeça nem braços em cima da boca (%d quadros)" % over)
	check(frames > 100, "e rasteja por uns segundos (%d quadros)" % frames)
	if is_instance_valid(z):
		check(absf(start_x - z.global_position.x) > 0.4, "e andou um pouco antes de parar (%.2f m)" % absf(start_x - z.global_position.x))
	await _clear_zombies()
	# colado na boca, com o soldado do outro lado: o corpo já cairia em cima dela, então morre normal (sem rastejar)
	var near: Zombie = main._make_zombie(pos + d * 2.0 + side * 2.4)
	guard = 0
	while near.state == "rise" and guard < 600:
		await physics_frame
		guard += 1
	near.explode_damage(near.hp + 1.0, side)
	check(near.state == "dead" and not near.is_in_group("crawlers"), "colado na boca a granada mata normal, sem metade rastejando (%s)" % near.state)
	await _clear_zombies()

# ---------------- a horda é a mesma ----------------

func _test_same_horde() -> void:
	var born := _spawn_many(5)
	var normal := true
	for z in born:
		normal = normal and not z.is_in_group(BossFight.EXTRA_GROUP)
		normal = normal and z.killed.is_connected(main._on_zombie_killed)
	check(born.size() == 5 and normal, "os infectados da horda não são extras do boss e têm o killed ligado")
