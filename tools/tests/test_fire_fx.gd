extends "res://tools/tests/test_base.gd"
## O fogo do molotov na tela: até 3 poças e 16 corpos num desenho só, nada sem fogo, congela na pausa,
## some na troca de fase, sem chama dentro de peça ou poço, e a explosão da granada continua a mesma.
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_fogo_visual.txt" # nunca o recorde de verdade
const OPEN := Vector3(12, 0, 8)

var main: Node
var p: Player
var fire: Node3D

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = TMP
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(20)
	fire = main.fx.get_node_or_null("Fire")
	if fire == null:
		check(false, "existe o fogo (Fx/Fire)")
		finish()
		return
	await _test_nothing_without_fire()
	await _test_break_lights_it()
	await _test_ground()
	await _test_particles()
	await _test_reuse_oldest()
	await _test_pause()
	await _test_burns_out()
	await _test_no_flame_inside_pieces()
	await _test_bodies()
	await _test_body_fade_and_free()
	await _test_cheap_near_pieces()
	await _test_phase_change()
	await _test_burning_sound()
	await _test_grenade_unchanged()
	DirAccess.remove_absolute(TMP)
	main.queue_free()
	await process_frame
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _reset() -> void:
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	main.start_phase(1)
	main.pending = 0
	p.dead = false
	p.health = p.max_health
	p.global_position = Vector3.ZERO
	await _frames(40) # o ensaio de abertura acaba

func _lights_on() -> int:
	return fire.get_children().filter(func(n: Node) -> bool: return n is OmniLight3D and n.visible).size()

func _drawing() -> bool:
	return fire.get_children().any(func(n: Node) -> bool: return n is MultiMeshInstance3D and n.visible)

func _zombie(at: Vector3) -> Zombie:
	var z: Zombie = main._make_zombie(at)
	z.hp = 100000.0
	z.speed = 0.0
	z.state = "chase"
	z.set_physics_process(false)
	return z

# ---------------- testes ----------------

func _test_nothing_without_fire() -> void:
	await _reset()
	check(not _drawing() and _lights_on() == 0, "sem fogo não se desenha nada")
	check(fire.get_children().filter(func(n: Node) -> bool: return n is CPUParticles3D).is_empty(), "sem partícula parada")

func _test_break_lights_it() -> void:
	await _reset()
	var burns: int = main.fx._decals.size()
	main.break_molotov(OPEN)
	await _frames(2)
	check(fire.active_pools() == 1, "a garrafa quebrando acende uma poça (%d)" % fire.active_pools())
	check(_drawing() and _lights_on() == 1, "desenha o fogo, com uma luz")
	check(main.fx._decals.size() == burns + 1, "e deixa o chão queimado")
	var light: OmniLight3D = fire.get_children().filter(func(n: Node) -> bool: return n is OmniLight3D and n.visible)[0]
	check(not light.shadow_enabled, "a luz não faz sombra")
	var cloud: MultiMeshInstance3D = fire.get_node("Cloud")
	var mark: Decal = main.fx._decals.back()
	check(mark.cull_mask & cloud.layers == 0, "a marca de queimado não escurece as chamas (buraco no meio do fogo)")

## O chão queimado com borda em brasa: um quadrado por poça, num desenho só, fora da marca de queimado.
func _test_ground() -> void:
	await _reset()
	var ground: MultiMeshInstance3D = fire.get_node_or_null("Ground")
	check(ground != null, "existe o chão do fogo (Ground)")
	if ground == null:
		return
	check(not ground.visible, "sem fogo o chão não é desenhado")
	main.break_molotov(OPEN)
	await _frames(3)
	check(ground.visible and ground.layers & 1 == 0 and ground.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"com fogo aparece, fora da camada 1 e sem sombra")
	var shader: Shader = (ground.material_override as ShaderMaterial).shader
	check(RenderingServer.get_shader_parameter_list(shader.get_rid()).size() > 0, "o shader do chão compila")
	check(ground.multimesh.instance_count == 3, "um quadrado por vaga")
	check(is_equal_approx(fire.ground_data[fire.latest_slot()].a, Molotov.FIRE_RADIUS), "com o raio da poça")
	main.open_shop()
	check(not ground.visible, "a loja apaga o chão")
	main.close_shop()

## Labaredas, fagulhas e fumaça saem da placa de vídeo, um emissor só para as 3 poças.
func _test_particles() -> void:
	await _reset()
	var parts: GPUParticles3D = fire.get_node_or_null("Particles")
	check(parts != null, "existe o emissor do fogo (Particles)")
	if parts == null:
		return
	check(not parts.visible, "sem fogo o emissor fica escondido")
	main.break_molotov(OPEN)
	await _frames(3)
	check(parts.visible and parts.layers & 1 == 0 and parts.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		"com fogo aparece, fora da camada 1 e sem sombra")
	for mat: ShaderMaterial in [parts.process_material, parts.material_override]:
		check(RenderingServer.get_shader_parameter_list(mat.shader.get_rid()).size() > 0, "o shader das partículas compila")
	var proc: ShaderMaterial = parts.process_material
	var total: int = int(proc.get_shader_parameter("u_smoke")) + int(proc.get_shader_parameter("u_flame")) + int(proc.get_shader_parameter("u_ember"))
	check(total * 3 == parts.amount, "as contagens do shader somam o emissor (%d e %d)" % [total * 3, parts.amount])
	paused = true
	fire.clear()
	check(not parts.visible, "apagar na pausa esconde na hora")
	paused = false

func _test_reuse_oldest() -> void:
	await _reset()
	for i in 4:
		main.break_molotov(Vector3(-15.0 + i * 8.0, 0, 15))
		await _frames(10)
	check(fire.active_pools() == 3, "no máximo 3 poças (%d)" % fire.active_pools())
	var xs: Array = fire.slot_pos.duplicate()
	var has_first := xs.any(func(v: Vector3) -> bool: return is_equal_approx(v.x, -15.0))
	check(not has_first, "a quarta toma o lugar da mais antiga")
	check(_lights_on() == 3, "uma luz por poça (%d)" % _lights_on())

func _test_pause() -> void:
	await _reset()
	main.break_molotov(OPEN)
	await _frames(10)
	var t: float = fire.clock()
	paused = true
	await _frames(30)
	check(fire.clock() == t, "na pausa o fogo congela (%.2f e %.2f)" % [t, fire.clock()])
	paused = false
	await _frames(10)
	check(fire.clock() > t, "depois volta a andar")

func _test_burns_out() -> void:
	await _reset()
	main.break_molotov(OPEN)
	await _frames(330)
	check(fire.active_pools() == 1, "com 5,5 s ainda queima")
	await _frames(60)
	check(fire.active_pools() == 0 and not _drawing() and _lights_on() == 0, "depois de 6 s apaga tudo")

## Uma poça encostada numa peça e outra na boca de um túnel: nenhuma chama nasce dentro delas.
func _test_no_flame_inside_pieces() -> void:
	await _reset()
	var o: Dictionary = ArenaLayout.OBSTACLES[0]
	var near_piece: Vector3 = (ArenaLayout.boxes(o)[0]["pos"] as Vector3) + Vector3(1.4, 0, 0.3)
	var t: Dictionary = ArenaLayout.TUNNELS[0]
	var near_pit: Vector3 = (t["pos"] as Vector3) + ArenaLayout.tunnel_dir(t) * (ArenaLayout.TUNNEL_DEPTH + 1.0)
	for at in [near_piece, near_pit]:
		at.y = 0.0
		main.break_molotov(at)
		await _frames(2)
		var slot: int = fire.latest_slot()
		var spots: PackedVector3Array = fire.flame_spots(slot)
		check(spots.size() > 30, "a poça tem muitas chamas (%d)" % spots.size())
		var inside := 0
		var far := 0
		var box: AABB = fire.bounds()
		var outside_box := 0
		for s in spots:
			inside += int(ArenaLayout.is_blocked(s, 0.0))
			far += int(Vector2(s.x - at.x, s.z - at.z).length() > Molotov.FIRE_RADIUS + 0.05)
			outside_box += int(not box.has_point(s + Vector3(0, 1.2, 0)))
		check(inside == 0, "nenhuma chama dentro de peça ou poço (%d em %s)" % [inside, at])
		check(far == 0, "chamas só dentro da poça (%d fora)" % far)
		check(outside_box == 0, "a caixa de visão cobre as chamas (%d fora)" % outside_box)

func _test_bodies() -> void:
	await _reset()
	for i in 20:
		var z := _zombie(Vector3(-12.0 + i * 0.5, 0, -12))
		z.catch_fire(1.0, 0.5, 1.0)
	await _frames(3)
	check(fire.burning_bodies() == 16, "no máximo 16 corpos pegando fogo (%d)" % fire.burning_bodies())
	check(_drawing(), "desenha o fogo nos corpos")
	for z in get_nodes_in_group("zombies"):
		z.set_physics_process(true)
	await _frames(220) # apaga o fogo e, um segundo depois, as labaredas
	check(fire.burning_bodies() == 0 and not _drawing(), "apagou o fogo, some (%d)" % fire.burning_bodies())

func _test_phase_change() -> void:
	await _reset()
	main.break_molotov(OPEN)
	var z := _zombie(FAR_SPOT)
	z.catch_fire(1.0, 5.0, 1.0)
	await _frames(3)
	check(fire.active_pools() == 1 and fire.burning_bodies() == 1, "poça e um corpo queimando")
	main.open_shop()
	check(fire.active_pools() == 0 and fire.burning_bodies() == 0 and _lights_on() == 0, "a loja apaga todo o fogo")
	z.free() # na loja não sobra infectado vivo
	main.close_shop()
	await _frames(5)
	check(not _drawing() and _lights_on() == 0, "a fase nova começa sem fogo")

const FAR_SPOT := Vector3(-14, 0, 14)

## Cada poça toca o fogo queimando em laço, abaixa no último segundo e cala quando o fogo some.
func _test_burning_sound() -> void:
	await _reset()
	var heard: Array[String] = []
	var listen := func(n: String, _positional: bool) -> void: heard.append(n)
	main.sfx.played.connect(listen)
	main.break_molotov(OPEN)
	main.sfx.played.disconnect(listen)
	check("fire_ignite" in heard, "o fogo acende com o sopro dele")
	await _frames(3)
	var players := fire.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D and n.playing)
	check(players.size() == 1, "a poça toca o fogo queimando (%d)" % players.size())
	check(players[0].stream.loop, "em laço")
	check(is_equal_approx(players[0].volume_db, FireFx.LOOP_DB), "no volume dele")
	await _frames(int((Molotov.FIRE_LIFE - 0.3) * 60.0))
	check(players[0].playing and players[0].volume_db < FireFx.LOOP_DB - 6.0, "e abaixa enquanto o fogo morre (%.1f)" % players[0].volume_db)
	main.break_molotov(OPEN)
	check(is_equal_approx(fire._players[fire.latest_slot()].volume_db, FireFx.LOOP_DB), "a poça seguinte volta ao volume dele")
	main.open_shop()
	check(fire.get_children().filter(func(n: Node) -> bool: return n is AudioStreamPlayer3D and n.playing).is_empty(), "e cala quando o fogo some")
	main.close_shop()

func _test_grenade_unchanged() -> void:
	await _reset()
	main.explode(OPEN + Vector3(0, 0.1, 0))
	await _frames(2)
	check(main.fx.blasts.active_count() >= 1, "a granada continua com a explosão dela")
	check(fire.active_pools() == 0 and fire.burning_bodies() == 0, "e não acende fogo")

## Quem morre queimando apaga aos poucos; quem é apagado do mundo libera a vaga na hora.
func _test_body_fade_and_free() -> void:
	await _reset()
	var z := _zombie(FAR_SPOT)
	z.catch_fire(1.0, 5.0, 1.0)
	await _frames(5)
	z.die_whole(Vector3.FORWARD)
	await _frames(10)
	check(fire.burning_bodies() == 1, "morreu queimando: as labaredas não somem de uma vez (%d)" % fire.burning_bodies())
	await _frames(90)
	check(fire.burning_bodies() == 0, "e acabam em um segundo (%d)" % fire.burning_bodies())
	var other := _zombie(FAR_SPOT)
	other.catch_fire(1.0, 5.0, 1.0)
	await _frames(5)
	other.remove_from_group("zombies")
	other.free()
	await _frames(5)
	check(fire.burning_bodies() == 0, "apagado do mundo queimando: a vaga é devolvida (%d)" % fire.burning_bodies())

## Garrafa quebrando ao lado de uma peça não pode dar tranco.
func _test_cheap_near_pieces() -> void:
	await _reset()
	var piece: Dictionary = ArenaLayout.OBSTACLES[0]
	var at: Vector3 = (piece["pos"] as Vector3) + Vector3(2.2, 0, 0)
	at.y = 0.0
	var times: Array[int] = []
	for i in 9:
		var t := Time.get_ticks_usec()
		fire.add_pool(at, Molotov.FIRE_RADIUS, 6.0)
		times.append(Time.get_ticks_usec() - t)
	times.sort()
	check(ArenaLayout.is_blocked(at, Molotov.FIRE_RADIUS + 0.5), "o ponto medido fica junto de uma peça")
	check(times[4] < 4000, "montar a poça junto de uma peça custa menos de 4 ms (%.1f)" % (times[4] / 1000.0))
	fire.clear()
