extends "res://tools/tests/test_base.gd"
## O Rei dos Esporos sozinho na arena: regras, corpo, névoa que queima, chamado dos infectados (dentro e fora da tela),
## cuspe, tapa, fúria, granada, morte e o caminho até o soldado.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const SCRIPT := "res://scripts/boss/rei_dos_esporos.gd"
const HIGH := 999.0 # uma espera que não acaba durante o teste

var main: Node
var p: Player
var boss_script: GDScript
var hits: Array[Vector2] = [] # (quanto, quadro de física) de cada aviso de dor do soldado
var played: Array[String] = [] # os sons que tocaram

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900) # sem janela a tela é um quadradinho: o "está na tela" precisa do formato de verdade
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_rei.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	p.hurt.connect(func(amount: float) -> void: hits.append(Vector2(amount, Engine.get_physics_frames())))
	main.sfx.played.connect(func(sound: String, _positional: bool) -> void: played.append(sound))
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	await _frames(30)
	if not ResourceLoader.exists(SCRIPT):
		check(false, "existe o " + SCRIPT)
		finish()
		return
	boss_script = load(SCRIPT)
	_test_rules()
	await _test_body_and_spec()
	await _test_rise_is_immune_and_lit()
	await _test_hurry()
	await _test_fog_burns()
	await _test_summon()
	await _test_summon_limit()
	await _test_summon_while_summoning()
	await _test_offscreen_summon()
	await _test_offscreen_summon_limit_and_screen()
	_test_clouds_in_corners()
	await _test_spit()
	await _test_no_spit_offscreen()
	await _test_punch()
	await _test_rage()
	await _test_after_rage()
	await _test_grenade_and_bullets()
	await _test_dies_once()
	await _test_spit_in_the_air_when_he_dies()
	await _test_reaches_behind_obstacles()
	await _test_dead_soldier()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await physics_frame

## Tira o Rei, os extras, as nuvens e as bolas da luta anterior, na hora.
func _clean() -> void:
	for old in main.world.get_children():
		if old.get_script() == boss_script:
			old.free()
	for group in [BossFight.EXTRA_GROUP, SporeFog.GROUP, SporeSpit.GROUP]:
		for n in get_nodes_in_group(group):
			if is_instance_valid(n):
				n.remove_from_group("zombies")
				n.free()

## Um Rei novo (os antigos somem na hora) e o soldado inteiro, parado em `player_at`.
## Todas as esperas ficam altas: cada teste baixa só a que quer ver.
func _spawn(at: Vector3, player_at := Vector3.ZERO, walking := true) -> CharacterBody3D:
	_clean()
	p.dead = false
	TestImmortal.set_on(p, false)
	p.health = 100.0
	p.state = "aim"
	p.global_position = player_at
	p.velocity = Vector3.ZERO
	p._push = Vector3.ZERO
	main._cam_pos = player_at
	await _frames(3)
	var b: CharacterBody3D = boss_script.new()
	b.setup(main, p)
	b.position = at # antes de entrar na cena: nascer em cima do soldado arrastaria ele junto
	main.world.add_child(b)
	if walking:
		b.start_walking()
	_calm(b)
	hits.clear()
	played.clear()
	return b

func _calm(b: CharacterBody3D) -> void:
	b.summon_cd = HIGH
	b.spit_cd = HIGH
	b.punch_cd = HIGH
	b._offscreen_summon_left = HIGH

## Espera o Rei chegar ao estado; devolve quantos quadros levou (-1 se não chegou).
func _until(b: CharacterBody3D, wanted: String, seconds: float) -> int:
	for i in int(seconds / DT):
		if b.state == wanted:
			return i
		await physics_frame
	return -1

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _param(fog: FogVolume, name: String) -> float:
	return (fog.material as ShaderMaterial).get_shader_parameter(name)

## As nuvens do chamado que existem agora (a aura do Rei não conta).
func _clouds(b: CharacterBody3D) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for n in get_nodes_in_group(SporeFog.GROUP):
		if n != b.aura:
			out.append(n as Node3D)
	return out

func _extras() -> int:
	return BossFight.count_extras(self)

## `n` infectados longe do Rei e do soldado, em pontos livres.
func _far_extras(n: int) -> void:
	var made := 0
	var k := 0
	while made < n and k < 600:
		var a := float(k) * 2.399963 # o ângulo dourado espalha os pontos
		var r := 14.0 + float(k % 5) * 2.0
		var pos := Vector3(cos(a) * r, 0.0, sin(a) * r)
		k += 1
		if absf(pos.x) > 25.0 or absf(pos.z) > 25.0 or ArenaLayout.is_blocked(pos, 1.5):
			continue
		main.spawn_extra(pos)
		made += 1

func _holds(b: CharacterBody3D, rei_at: Vector3) -> void:
	b.global_position = rei_at
	b.velocity = Vector3.ZERO

# ---------------- regras puras ----------------

func _test_rules() -> void:
	var s := boss_script
	check(s.keeps_hurrying(false, 12.5, true), "apressa com o soldado a mais de 12 m")
	check(s.keeps_hurrying(false, 9.0, false), "apressa quando está fora da tela")
	check(s.keeps_hurrying(true, 11.0, true), "apressado, só volta ao passo normal a 10 m")
	check(not s.keeps_hurrying(true, 9.5, true), "a 9,5 m e na tela, volta ao passo normal")
	check(not s.keeps_hurrying(false, 11.0, true), "no passo normal, a 11 m continua andando")
	check(s.summon_budget(0, 18) == 6 and s.summon_budget(15, 18) == 3 and s.summon_budget(18, 18) == 0, "o chamado traz até 6 e respeita o limite 18")
	check(s.summon_budget(20, 18) == 0 and s.summon_budget(20, 24) == 4, "passou do limite, não chama; furioso o limite é 24")
	check(s.wants_spit(6.0, true, 0.0), "cospe a 6 m, visível e descansado")
	for c in [[4.9, true, 0.0], [6.0, false, 0.0], [6.0, true, 0.1]]:
		check(not s.wants_spit(c[0], c[1], c[2]), "não cospe com %s" % str(c))
	var one: Array[Vector3] = s.fan_targets(Vector3.ZERO, Vector3(10, 3, 0), 1)
	check(one.size() == 1 and one[0].is_equal_approx(Vector3(10, 0, 0)), "com 1 bola, o alvo é o soldado, no chão")
	var three: Array[Vector3] = s.fan_targets(Vector3.ZERO, Vector3(10, 0, 0), 3)
	check(three.size() == 3 and three[0].is_equal_approx(Vector3(10, 0, 0)), "com 3 bolas, a do meio é o soldado")
	for i in [1, 2]:
		var off: Vector3 = three[i] - three[0]
		check(absf(off.length() - 2.5) <= 0.01 and absf(off.dot(Vector3.RIGHT)) <= 0.01 and is_zero_approx(three[i].y), "as bolas dos lados ficam a 2,5 m, cruzando a linha (%d)" % i)
	var edge: Array[Vector3] = s.fan_targets(Vector3.ZERO, Vector3(27.9, 0, 27.9), 3)
	var limit: float = ArenaLayout.HALF_SIZE - s.ARENA_KEEP
	var inside := true
	for t in edge:
		inside = inside and absf(t.x) <= limit + 0.001 and absf(t.z) <= limit + 0.001
	check(edge.size() == 3 and inside, "com o soldado no muro, nenhuma bola cai fora da arena")
	check(s.in_fog(Vector3.ZERO, Vector3(2.9, 5.0, 0)) and not s.in_fog(Vector3.ZERO, Vector3(3.1, 0, 0)), "a névoa é de 3 m na horizontal, qualquer altura")
	var none: Array[Vector3] = []
	check(s.cloud_ok(Vector3(5, 0, 5), none) and not s.cloud_ok(Vector3(27.5, 0, 0), none), "a nuvem fica a 2,5 m do muro")
	var others: Array[Vector3] = [Vector3(5, 0, -3)] # chão livre, longe das peças
	check(not s.cloud_ok(Vector3(5.5, 0, -3), others) and s.cloud_ok(Vector3(7, 0, -3), others), "e a 1,5 m das outras nuvens")
	var car: Dictionary = ArenaLayout.OBSTACLES[0]
	check(not s.cloud_ok(car["pos"], none), "nunca dentro de um obstáculo")
	_test_spit_avoids_mouths(s)

## A poça e o anel do cuspe são desenhados no chão: se a bola cai perto de uma boca, eles ficariam no ar em cima do poço
## aberto. Com o soldado em qualquer lugar onde ele possa ficar (a 0,4 m da pegada ou mais), nenhum alvo chega nessa zona.
func _test_spit_avoids_mouths(s: GDScript) -> void:
	var bosses: Array[Vector3] = [Vector3.ZERO, Vector3(20, 0, 0), Vector3(-20, 0, 0), Vector3(0, 0, 20), Vector3(0, 0, -20)]
	var limit: float = ArenaLayout.HALF_SIZE - s.ARENA_KEEP
	var tried := 0
	var inside := 0
	var out_of_arena := 0
	for t in ArenaLayout.TUNNELS:
		var pos: Vector3 = t["pos"]
		var d := ArenaLayout.tunnel_dir(t)
		var side := Vector3(d.z, 0, -d.x)
		for depth in range(0, 13):
			for lateral in range(-10, 11):
				var soldier := pos + d * (float(depth) * 0.75) + side * (float(lateral) * 0.6)
				if ArenaLayout.in_any_tunnel(soldier, 0.4) or absf(soldier.x) > limit or absf(soldier.z) > limit:
					continue
				for boss in bosses:
					for count in [1, 3]:
						var targets: Array[Vector3] = s.fan_targets(boss, soldier, count)
						tried += 1
						for target in targets:
							inside += 1 if ArenaLayout.in_any_tunnel(target, SporeSpit.RADIUS - 0.05) else 0
							out_of_arena += 1 if absf(target.x) > limit + 0.001 or absf(target.z) > limit + 0.001 else 0
	check(tried > 1000, "a varredura cobre os lugares perto das 4 bocas (%d casos)" % tried)
	check(inside == 0, "nenhum alvo do cuspe cai a menos de 1,2 m de uma boca, onde a poça ficaria no ar sobre o poço (%d)" % inside)
	check(out_of_arena == 0, "e todos seguem dentro da arena (%d)" % out_of_arena)

# ---------------- corpo e cartão ----------------

func _test_body_and_spec() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	check(b.collision_layer == 4, "o corpo fica na camada dos infectados (as balas acertam)")
	check(b.is_in_group("bosses") and not b.is_in_group("zombies") and main.alive_count() == 0, "é boss, não conta como infectado")
	var s: BossSpec = boss_script.make_spec()
	check(s.id == "rei_dos_esporos" and s.title == "O REI DOS ESPOROS" and s.bar_name == "REI DOS ESPOROS", "o cartão tem o id e os nomes")
	check(s.arrival_text == "O REI DOS ESPOROS CHEGOU" and s.fell_text == "O REI DOS ESPOROS CAIU", "e os avisos de chegada e de queda")
	check(s.max_hp == 12000.0 and s.test_weapon == "bullpup_big" and s.volumetric_fog, "vida 12.000, arma de teste e névoa em volume")
	check(is_equal_approx(s.height, 3.0) and s.capsule_radius == 0.55 and s.capsule_height == 2.8 and s.rise_depth == 3.2, "altura e cápsula")
	check(s.arrival_sound == "rei_scream_long" and s.pain_sound == "rei_pain" and s.death_sound == "rei_death", "e os sons")
	check(b.hp == 12000.0 and BossFight.spec_of("rei_dos_esporos").id == "rei_dos_esporos", "nasce com a vida cheia e o BossFight o conhece")
	for sound in ["rei_scream", "rei_scream_long", "rei_spit", "rei_splat", "rei_pain", "rei_death", "spore_burst"]:
		check(main.sfx.has_sound(sound), "existe o som " + sound)
	check(b.aura != null and is_instance_valid(b.aura) and b.aura.get_parent() == main.world, "a aura de névoa já existe, no mundo")

## Subindo ele não leva dano, não queima, e já solta os jatos; o feixe só acende quando termina de sair.
func _test_rise_is_immune_and_lit() -> void:
	var b := await _spawn(Vector3(7, 0, 0), Vector3(5.5, 0, 0), false)
	check(b.state == "rise" and b.collision_layer == 0, "nasce subindo, sem colisão")
	var jets: Array[CPUParticles3D] = SporeJets.emitters(b.model)
	var all_on := jets.size() == 4
	for e in jets:
		all_on = all_on and e.emitting
	check(all_on, "recém-criado, os 4 jatos já soltam esporos")
	var beam := b.model.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D
	check(beam != null and not beam.visible, "o feixe dos olhos está apagado")
	b.explode_damage(270.0, Vector3.ZERO)
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(b.hp == boss_script.MAX_HP, "subindo não leva dano")
	await _frames(60) # o soldado, jogado para fora do buraco, ainda está dentro dos 3 m da névoa
	check(_flat(p.global_position - b.global_position) < 3.0 and p.health == 100.0, "e a névoa não queima enquanto ele sobe (%.1f)" % p.health)
	check(await _until(b, "arrive", 4.0) >= 0, "termina de subir")
	check(beam.visible, "e aí o feixe dos olhos acende")
	check(b.collision_layer == 4 and is_equal_approx(b.hp, boss_script.MAX_HP), "no chão, com colisão")
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(is_equal_approx(b.hp, boss_script.MAX_HP - 34.0), "terminando o grito já leva dano")
	check(await _until(b, "walk", 6.0) >= 0, "depois do grito sai andando")
	var c := await _spawn(Vector3(7, 0, 0), Vector3(0, 0, 0), false)
	c.summon_cd = 5.0
	await _until(c, "walk", 8.0)
	check(c.summon_cd == 0.0, "ao começar a andar depois do grito, o chamado já está liberado (%.2f)" % c.summon_cd)

# ---------------- andar ----------------

func _test_hurry() -> void:
	var b := await _spawn(Vector3(14, 0, 0))
	await _frames(2)
	check(b.state == "hurry", "com o soldado a 14 m ele apressa (%s)" % b.state)
	var from := b.global_position
	await _frames(30)
	var speed := _flat(b.global_position - from) / 0.5
	check(absf(speed - 3.5) <= 0.3, "apressado, anda a 3,5 m/s (%.2f)" % speed)
	p.global_position = b.global_position + Vector3(-7, 0, 0)
	main._cam_pos = p.global_position
	await _frames(8)
	check(b.on_screen(), "o Rei está na tela (condição do teste)")
	check(await _until(b, "walk", 1.0) >= 0, "com o soldado a 7 m e na tela, volta ao passo normal")
	from = b.global_position
	await _frames(30)
	speed = _flat(b.global_position - from) / 0.5
	check(absf(speed - 1.0) <= 0.15, "e anda a 1,0 m/s (%.2f)" % speed)

func _test_fog_burns() -> void:
	var b := await _spawn(Vector3(2.9, 0, 0))
	var from := p.health
	for i in 60:
		p.global_position = b.global_position + Vector3(-2.9, 0, 0)
		await physics_frame
	check(absf((from - p.health) - 15.0) <= 0.5, "a 2,9 m, 1 s de névoa tira 15 (%.2f)" % (from - p.health))
	b = await _spawn(Vector3(3.1, 0, 0))
	from = p.health
	for i in 60:
		p.global_position = b.global_position + Vector3(-3.1, 0, 0)
		await physics_frame
	check(from - p.health == 0.0, "a 3,1 m não queima (%.2f)" % (from - p.health))

# ---------------- chamado ----------------

func _test_summon() -> void:
	var b := await _spawn(Vector3(8, 0, 0))
	b.summon_cd = 0.0
	var kills: int = main.campaign.phase_kills
	var started := await _until(b, "summon", 0.5)
	check(started >= 0, "pronto e com o soldado a 8 m, ele chama (%s)" % b.state)
	check(played.has("rei_scream"), "e grita (rei_scream)")
	var burst := -1
	for i in 200:
		await physics_frame
		if burst < 0 and not _clouds(b).is_empty():
			burst = i
			break
	check(burst >= 0 and absf(burst * DT - boss_script.SCREAM_BURST_TIME) <= 3.0 * DT, "as nuvens estouram no pico do grito (%.2f s)" % (burst * DT))
	var clouds := _clouds(b)
	check(clouds.size() == 3, "são 3 nuvens (%d)" % clouds.size())
	check(played.has("spore_burst"), "com o som do estouro")
	var spots: Array[Vector3] = []
	for c in clouds:
		spots.append(c.global_position)
	var all_ok := true
	var all_near := true
	for i in spots.size():
		var others: Array[Vector3] = []
		for j in spots.size():
			if j != i:
				others.append(spots[j])
		all_ok = all_ok and boss_script.cloud_ok(spots[i], others)
		var d := _flat(spots[i] - b.global_position)
		all_near = all_near and d >= 2.0 - 0.01 and d <= 3.5 + 0.01
	check(all_ok and all_near, "cada nuvem passa nas regras e fica a 2,0–3,5 m dele")
	# a primeira leva de extras já subiu; a segunda sobe 0,4 s depois
	check(_extras() == 3 and b.pending_spawns.size() == 3 and b.extras_planned() == 6, "um extra por nuvem agora e três esperando: o limite já conta os 6 (%d + %d)" % [_extras(), b.pending_spawns.size()])
	await _frames(60)
	check(_extras() == 6 and b.pending_spawns.is_empty(), "em 1 s existem 6 extras (%d)" % _extras())
	check(main.campaign.phase_kills == kills, "extras não contam na fase")
	# em cima de uma nuvem do chamado, longe da névoa dele, a vida não muda
	TestImmortal.set_on(p, false)
	p.health = 100.0
	var cloud_at := spots[0]
	b.global_position = Vector3(-20, 0, 0)
	p.global_position = cloud_at
	await _frames(20)
	check(p.health == 100.0, "as nuvens do chamado não queimam (%.1f)" % p.health)
	# o fim do grito: volta a andar, e a espera recomeça
	p.global_position = Vector3(-14, 0, 0)
	b.global_position = Vector3(8, 0, 0)
	check(await _until(b, "walk", 3.5) >= 0, "no fim do grito volta a andar")
	check(b.summon_cd > 7.8 and b.summon_cd <= 8.0, "e a espera do próximo chamado é de 8 s (%.2f)" % b.summon_cd)

func _test_summon_limit() -> void:
	var b := await _spawn(Vector3(8, 0, 0))
	TestImmortal.set_on(p, true)
	_far_extras(17)
	check(_extras() == 17, "17 extras vivos (%d)" % _extras())
	b.summon_cd = 0.0
	await _until(b, "summon", 0.5)
	await _frames(int((boss_script.SCREAM_BURST_TIME + 1.2) / DT))
	check(_extras() == 18, "com 17 vivos, o chamado cria só 1 (%d)" % _extras())
	b = await _spawn(Vector3(8, 0, 0))
	TestImmortal.set_on(p, true)
	_far_extras(18)
	b.summon_cd = 0.0
	var summoned := false
	for i in 600:
		await physics_frame
		summoned = summoned or b.state == "summon"
	check(not summoned and _extras() == 18, "com 18 vivos, nenhum chamado em 10 s (%d)" % _extras())
	check(b.summon_cd > 0.0 and b.summon_cd <= 8.0, "e a espera recomeça (%.2f)" % b.summon_cd)

## Entre o primeiro e o segundo extra de cada nuvem, o limite já conta os 6.
func _test_summon_while_summoning() -> void:
	var b := await _spawn(Vector3(8, 0, 0))
	TestImmortal.set_on(p, true)
	b.summon_cd = 0.0
	var seen := false
	var planned_at_gap := 0
	for i in 200:
		await physics_frame
		if _extras() == 3 and not b.pending_spawns.is_empty():
			seen = true
			planned_at_gap = b.extras_planned()
			break
	check(seen and planned_at_gap == 6, "com 3 subindo e 3 esperando, extras_planned() é 6 (%d)" % planned_at_gap)
	check(boss_script.summon_budget(b.extras_planned(), 8) == 2, "e o limite desconta os que ainda vão subir")

func _test_offscreen_summon() -> void:
	var rei_at := Vector3(14, 0, 0)
	var b := await _spawn(rei_at, Vector3(-14, 0, 0))
	TestImmortal.set_on(p, true)
	await _frames(2)
	check(not b.on_screen(), "o Rei está fora da tela (condição do teste)")
	b._offscreen_summon_left = 0.0
	var ids := {}
	var summoned := false
	for i in 300:
		_holds(b, rei_at)
		await physics_frame
		for c in _clouds(b):
			ids[c.get_instance_id()] = true
		summoned = summoned or b.state == "summon"
	check(b.extras_planned() == 6 and ids.size() == 3, "sem ver o Rei, em 5 s há 3 chamados de 2 (%d extras, %d nuvens)" % [b.extras_planned(), ids.size()])
	check(not summoned and not played.has("rei_scream"), "sem entrar em 'summon' nem gritar")
	b = await _spawn(rei_at, Vector3(-14, 0, 0))
	TestImmortal.set_on(p, true)
	b.raged = true
	b._offscreen_summon_left = 0.0
	ids.clear()
	for i in 300:
		_holds(b, rei_at)
		await physics_frame
		for c in _clouds(b):
			ids[c.get_instance_id()] = true
	check(b.extras_planned() == 6 and ids.size() == 3, "furioso, o mesmo: 2 a cada 2 s (%d, %d)" % [b.extras_planned(), ids.size()])

func _test_offscreen_summon_limit_and_screen() -> void:
	var rei_at := Vector3(14, 0, 0)
	var b := await _spawn(rei_at, Vector3(-14, 0, 0))
	TestImmortal.set_on(p, true)
	_far_extras(17)
	b._offscreen_summon_left = 0.0
	for i in 20:
		_holds(b, rei_at)
		await physics_frame
	check(_extras() == 18 and b.pending_spawns.size() == 0, "com 17 vivos, o primeiro chamado de fora da tela cria só 1 (%d)" % _extras())
	for i in 360:
		_holds(b, rei_at)
		await physics_frame
	check(_extras() == 18, "com 18 vivos, nenhum extra novo em 6 s (%d)" % _extras())
	b = await _spawn(Vector3(7, 0, 0))
	await _frames(4)
	check(b.on_screen(), "o Rei está na tela (condição do teste)")
	b._offscreen_summon_left = 0.0
	await _frames(240)
	check(_extras() == 0, "na tela, a espera de fora não vale (%d)" % _extras())

## O chamado no canto e colado nos obstáculos: todo ponto passa nas regras e nunca nascem mais de 6.
func _test_clouds_in_corners() -> void:
	var centers: Array[Vector3] = []
	var near := ArenaLayout.HALF_SIZE - 1.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			centers.append(Vector3(near * sx, 0, near * sz))
	for o in ArenaLayout.OBSTACLES:
		var at: Vector3 = o["pos"]
		centers.append(at + Vector3(ArenaLayout.footprint_radius(o) + 0.9, 0, 0))
		centers.append(at + Vector3(0, 0, -ArenaLayout.footprint_radius(o) - 0.9))
	var worst := 0
	var bad := 0
	var rng := RandomNumberGenerator.new()
	for center in centers:
		for seed_value in 20:
			rng.seed = seed_value
			var pts: Array[Vector3] = boss_script.pick_cloud_points(center, 3, rng)
			worst = maxi(worst, pts.size() * boss_script.EXTRAS_PER_CLOUD)
			for i in pts.size():
				var others: Array[Vector3] = []
				for j in pts.size():
					if j != i:
						others.append(pts[j])
				var d := _flat(pts[i] - center)
				if not boss_script.cloud_ok(pts[i], others) or d < 2.0 - 0.01 or d > 3.5 + 0.01:
					bad += 1
	check(bad == 0, "20 sorteios em %d lugares: todo ponto passa nas regras (%d fora)" % [centers.size(), bad])
	check(worst <= 6, "e nunca nascem mais de 6 por chamado (%d)" % worst)

# ---------------- cuspe ----------------

func _test_spit() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	await _frames(4)
	check(b.on_screen(), "o Rei está na tela (condição do teste)")
	b.spit_cd = 0.0
	var begun := await _until(b, "spit", 0.5)
	check(begun >= 0, "a 7 m, na tela e descansado, ele cospe (%s)" % b.state)
	var spits: Array = []
	var waited := 0
	while spits.is_empty() and waited < 180:
		await physics_frame
		waited += 1
		spits = get_nodes_in_group(SporeSpit.GROUP)
	check(not spits.is_empty() and absf(waited * DT - boss_script.SPIT_RELEASE_TIME) <= 3.0 * DT, "a bola sai no tranco da cabeça (%.2f s)" % (waited * DT))
	if spits.is_empty():
		return
	var s: SporeSpit = spits[0]
	check(played.has("rei_spit"), "com o som do cuspe")
	var ring_at := s.ring.global_position
	check(_flat(ring_at - p.global_position) <= 0.01, "o círculo aparece onde o soldado estava")
	var launched := Engine.get_physics_frames()
	var result := {"health": -1.0, "frame": -1}
	s.landed.connect(func(_hit: bool) -> void:
		result["health"] = p.health
		result["frame"] = Engine.get_physics_frames())
	var n := 0
	while b.state == "spit" and n < 240:
		await physics_frame
		n += 1
	var whole := float(waited + n) * DT
	check(whole >= 1.2 and whole <= 2.0, "o cuspe inteiro dura entre 1,2 e 2,0 s (%.2f)" % whole)
	check(b.spit_cd >= boss_script.SPIT_CD_MIN - 0.05 and b.spit_cd <= boss_script.SPIT_CD_MAX, "e a espera até o próximo é sorteada entre 3,5 e 4,5 s (%.2f)" % b.spit_cd)
	await _frames(40)
	check(absi(int(result["frame"]) - launched - 60) <= 2, "a bola cai 1 s depois do tranco (%d quadros)" % (int(result["frame"]) - launched))
	check(absf(float(result["health"]) - 80.0) <= 0.001, "e tira 20 do soldado (%.1f)" % float(result["health"]))

func _test_no_spit_offscreen() -> void:
	var rei_at := Vector3(15, 0, 0)
	var b := await _spawn(rei_at)
	await _frames(2)
	check(not b.on_screen(), "o Rei está fora da tela (condição do teste)")
	b.spit_cd = 0.0
	var spat := false
	for i in 360:
		_holds(b, rei_at)
		await physics_frame
		spat = spat or b.state == "spit"
	check(not spat and get_nodes_in_group(SporeSpit.GROUP).is_empty(), "fora da tela, ele não cospe")

# ---------------- tapa ----------------

func _test_punch() -> void:
	var b := await _spawn(Vector3(1.8, 0, 0))
	b.punch_cd = 0.0
	var begun := Engine.get_physics_frames()
	check(await _until(b, "punch", 0.5) >= 0, "soldado a 1,8 m leva um tapa")
	var starts := 1
	var last: String = b.state
	var hit_at := -1
	var pushed := 0.0
	for i in 144:
		p.health = 100.0
		await physics_frame
		if hit_at < 0:
			for h in hits:
				if is_equal_approx(h.x, 34.0):
					hit_at = int(h.y)
		if hit_at >= 0 and Engine.get_physics_frames() == hit_at + 20:
			pushed = _flat(p.global_position)
			p.global_position = Vector3.ZERO # volta para perto, para ver se ele soca cedo demais
		if b.state == "punch" and last != "punch":
			starts += 1
		last = b.state
	var when := float(hit_at - begun) * DT
	check(hit_at >= 0 and when >= 0.3 and when <= 1.0, "o golpe cai entre 0,3 e 1,0 s (%.2f)" % when)
	var slaps := 0
	for h in hits:
		slaps += int(is_equal_approx(h.x, 34.0))
	check(slaps == 1, "o tapa tira 34, uma vez só (%d)" % slaps)
	check(pushed > 0.0, "e empurra (%.2f m)" % pushed)
	check(starts == 1, "não dá outro tapa antes de 1,5 s depois do fim do primeiro (%d)" % starts)
	check(await _until(b, "punch", 4.0) >= 0, "depois ele dá outro")

# ---------------- fúria ----------------

func _test_rage() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	await _frames(4)
	b.hp = boss_script.MAX_HP * 0.5 + 10.0
	await _frames(10)
	check(b.state == "walk" and not b.raged, "com mais da metade da vida, ele não enfurece (%s)" % b.state)
	b.hp = boss_script.MAX_HP * 0.5 - 1.0
	var entered := 0
	var last: String = b.state
	var length: float = boss_script.ROAR_RAGE_TO - boss_script.ROAR_RAGE_FROM
	var in_rage := -1
	for i in 600:
		await physics_frame
		if b.state == "rage" and last != "rage":
			entered += 1
			in_rage = i
		last = b.state
		if i == in_rage + 20:
			b.take_damage(500.0, Vector3.RIGHT, b.global_position, 0.0) # mais dano no meio da fúria
	check(entered == 1 and b.raged, "entra em fúria uma vez só (%d)" % entered)
	check(is_equal_approx(_param(b.aura.fog, "rage"), 1.0), "a névoa fica furiosa")
	var jets: Array[CPUParticles3D] = SporeJets.emitters(b.model)
	check(jets.size() == 4 and is_equal_approx(jets[0].initial_velocity_min, SporeJets.SPEED * SporeJets.RAGE_SPEED), "e os jatos saem %.1f vezes mais rápidos" % SporeJets.RAGE_SPEED)
	check(played.has("rei_scream_long"), "com o grito longo")
	check(b.state == "walk" or b.state == "hurry", "e depois volta a andar (%s)" % b.state)
	check(length > 1.5 and length < 2.5, "o trecho do rugido tem uns 2 s (%.1f)" % length)

## Furioso: anda mais rápido, chama a cada 5 s, o limite é 24 e o cuspe é um leque de 3 que cai junto.
func _test_after_rage() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.raged = true
	b.hp = boss_script.MAX_HP * 0.4
	await _frames(4)
	check(b.on_screen() and b.state == "walk", "o Rei está na tela e andando (condição do teste)")
	var from := b.global_position
	await _frames(30)
	var speed := _flat(b.global_position - from) / 0.5
	check(absf(speed - 1.6) <= 0.15, "furioso, anda a 1,6 m/s (%.2f)" % speed)
	check(b.extra_limit() == 24 and b.summon_interval() == 5.0, "o limite do chamado é 24 e o intervalo, 5 s")
	b.summon_cd = 0.0
	await _until(b, "summon", 0.5)
	check(await _until(b, "walk", 4.0) >= 0, "chama e volta a andar")
	check(b.summon_cd > 4.8 and b.summon_cd <= 5.0, "a espera até o próximo chamado é de 5 s (%.2f)" % b.summon_cd)
	b = await _spawn(Vector3(7, 0, 0))
	b.raged = true
	await _frames(4)
	b.spit_cd = 0.0
	await _until(b, "spit", 0.5)
	var spits: Array = []
	var waited := 0
	while spits.is_empty() and waited < 180:
		await physics_frame
		waited += 1
		spits = get_nodes_in_group(SporeSpit.GROUP)
	var landed: Array[int] = []
	for s in spits:
		(s as SporeSpit).landed.connect(func(_hit: bool) -> void: landed.append(Engine.get_physics_frames()))
	await _frames(70)
	check(spits.size() == 3, "furioso, o cuspe são 3 bolas (%d)" % spits.size())
	check(landed.size() == 3 and landed[0] == landed[1] and landed[1] == landed[2], "e elas caem juntas (%s)" % str(landed))

# ---------------- granada, tiros e morte ----------------

func _test_grenade_and_bullets() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	await _frames(2)
	for i in 20:
		b.take_damage(34.0, Vector3.RIGHT, b.global_position, 1.6)
	check(b.state == "walk" and is_equal_approx(b.hp, boss_script.MAX_HP - 680.0), "tiro não faz cambalear (%s)" % b.state)
	var hp: float = b.hp
	b.explode_damage(270.0, Vector3.ZERO)
	check(is_equal_approx(hp - b.hp, 1080.0), "a granada vale 4 vezes (%.0f)" % (hp - b.hp))
	check(b.state == "hurt" and b.anim.current_animation == ReiLook.anim_name("HitReact"), "e faz ele tremer, com a animação de dor (%s)" % b.state)
	var n := 0
	while b.state == "hurt" and n < 120:
		await physics_frame
		n += 1
	check(absf(n * DT - boss_script.HURT_TIME) <= 2.0 * DT and b.state != "hurt", "treme 1 s e volta a andar (%.2f)" % (n * DT))
	# no meio do chamado, do cuspe e do rugido da fúria, a granada não o interrompe
	for st in ["summon", "spit", "rage"]:
		var c := await _spawn(Vector3(7, 0, 0))
		await _frames(2)
		match st:
			"summon":
				c.summon_cd = 0.0
			"spit":
				c.spit_cd = 0.0
			"rage":
				c.hp = boss_script.MAX_HP * 0.5 - 1.0
		check(await _until(c, st, 1.0) >= 0, "'%s' começou (condição do teste)" % st)
		c.explode_damage(270.0, Vector3.ZERO)
		check(c.state == st, "a granada não interrompe o '%s' (%s)" % [st, c.state])

func _test_dies_once() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	var count := [0]
	b.killed.connect(func(_boss) -> void: count[0] += 1)
	b.pending_spawns.append({"left": 5.0, "pos": Vector3(3, 0, 3)}) # um extra que ainda não subiu
	var aura: SporeFog = b.aura
	var jets_before := SporeJets.emitters(b.model).size()
	b.hp = 100.0
	b.explode_damage(270.0, Vector3.ZERO)
	b.explode_damage(270.0, Vector3.ZERO)
	b.take_damage(34.0, Vector3.RIGHT, b.global_position, 0.0)
	check(count[0] == 1 and b.state == "dead", "morre uma vez só (%d)" % count[0])
	check(b.pending_spawns.is_empty(), "e os extras que ainda não tinham subido não sobem")
	check(b.collision_layer == 0 and not b.is_in_group("bosses") and b.is_falling(), "caindo: sem colisão e fora do grupo")
	var jets_off := jets_before == 4
	for e in SporeJets.emitters(b.model):
		jets_off = jets_off and not e.emitting
	var beam := b.model.find_child(ZombieEyeBeam.NODE_NAME, true, false) as Node3D
	check(jets_off and not beam.visible, "os jatos param e o feixe apaga")
	var frames := 0
	while is_instance_valid(aura) and frames < 400:
		await physics_frame
		frames += 1
	check(absf(frames * DT - 3.0) <= 0.2, "a névoa dele some em 3 s (%.2f)" % (frames * DT))
	check(b.state == "dead" and not played.has("rei_scream") and get_nodes_in_group(SporeSpit.GROUP).is_empty(), "e ele não chama nem cospe mais")

## A bola que já estava no ar cai e machuca do mesmo jeito.
func _test_spit_in_the_air_when_he_dies() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	await _frames(4)
	b.spit_cd = 0.0
	await _until(b, "spit", 0.5)
	var spits: Array = []
	var waited := 0
	while spits.is_empty() and waited < 180:
		await physics_frame
		waited += 1
		spits = get_nodes_in_group(SporeSpit.GROUP)
	if spits.is_empty():
		check(false, "a bola saiu")
		return
	var s: SporeSpit = spits[0]
	var result := {"health": -1.0}
	s.landed.connect(func(_hit: bool) -> void: result["health"] = p.health)
	b.take_damage(99999.0, Vector3.RIGHT, b.global_position, 0.0)
	check(b.state == "dead", "ele morreu com a bola no ar")
	await _frames(70)
	check(absf(float(result["health"]) - 80.0) <= 0.001, "a bola caiu e tirou 20 do mesmo jeito (%.1f)" % float(result["health"]))

## O soldado atrás de cada obstáculo: o Rei dá a volta e chega.
func _test_reaches_behind_obstacles() -> void:
	for o in ArenaLayout.OBSTACLES:
		var center: Vector3 = o["pos"]
		var dir := Vector3.RIGHT if center.x < 8.0 else Vector3.LEFT
		var soldier := center
		while ArenaLayout.is_blocked(soldier, 0.45):
			soldier -= dir * 0.1
		var at := soldier + dir * 9.0
		while ArenaLayout.is_blocked(at, 0.8):
			at += dir * 0.2
		var b := await _spawn(at, soldier)
		TestImmortal.set_on(p, true)
		var best := 1e9
		for i in 1500:
			p.global_position = soldier
			p._push = Vector3.ZERO
			p.health = 100.0
			await physics_frame
			best = minf(best, _flat(b.global_position - soldier))
			if best < 3.0:
				break
		check(best < 3.0, "chega a menos de 3 m do soldado atrás de '%s' (ficou a %.1f m, %s)" % [o["id"], best, b.state])
	TestImmortal.set_on(p, false)

func _test_dead_soldier() -> void:
	var b := await _spawn(Vector3(7, 0, 0))
	b.summon_cd = 0.0
	await _frames(2)
	p.dead = true
	await _frames(1)
	check(b.state == "idle", "soldado morto: ele para (%s)" % b.state)
	var at := b.global_position
	await _frames(60)
	check(_flat(b.global_position - at) < 0.001 and b.state == "idle", "e fica parado")
	p.dead = false
