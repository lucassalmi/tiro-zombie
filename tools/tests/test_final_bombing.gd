extends "res://tools/tests/test_base.gd"
## O bombardeio da cena final: as 24 bombas e a final, o raio das mortes, os corpos jogados, a câmera lenta só no fim, o
## estrondo que chega depois do clarão, e o que sobra quando a cena é desfeita no meio.
## Rodar com: --fixed-fps 60

var main: Node
var p: Player
var scene: FinalScene
var bombing: FinalBombing

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_bombardeio.txt"
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(5)

func _begin() -> void:
	Engine.time_scale = 1.0
	main.start_rescue_test(0)
	main.pending = 0
	TestImmortal.set_on(p, true)
	p.controls_locked = false
	await _frames(2)
	main.campaign.rescue_left = 0.0
	await _frames(3)
	while main.arena.lighting.is_changing():
		await process_frame
	main.start_ending()
	scene = main.final_scene
	await _frames(1)

func _run_to(t: float) -> void:
	Engine.time_scale = 6.0
	var guard := 0
	while is_instance_valid(scene) and scene.t < t and not scene._ended and guard < 4000:
		await process_frame
		guard += 1
	Engine.time_scale = 1.0

func _frozen(pos: Vector3) -> Zombie:
	var z: Zombie = main._make_zombie(pos)
	z.global_position = pos
	z.state = "chase"
	z.set_physics_process(false)
	return z

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	await _new_main()
	await _begin()
	await _run_to(FinalScene.BOMB0 + 0.05)
	bombing = scene.bombing
	check(bombing != null, "o bombardeio começou no corte")
	check(not scene.heli.visible, "o helicóptero some no corte")
	check(not p.visible, "o soldado fica escondido")
	check(main.zombies_node.get_child_count() >= FinalBombing.ZOMBIES - 5, "outra horda espalhada pela arena (%d)" % main.zombies_node.get_child_count())
	check(is_equal_approx(scene.cam.fov, FinalBombing.CAM_FOV), "o campo de visão do bombardeio")
	_test_flash_at_birth()
	await _test_radius()
	await _test_whole()
	await _test_cleanup()
	finish()

## No quadro em que a bomba nasce o clarão já está puxado para a câmera e encolhido (senão sai enorme e cortado no chão).
func _test_flash_at_birth() -> void:
	var at := Vector3(-33, 0, 33)
	var fx := BombFx.spawn(main.world, at, 1.0) # as conferências vêm antes de qualquer _process
	var born_pos := fx._flash.global_position
	var born_size := fx._flash.scale.x
	check(root.get_camera_3d() != null, "há uma câmera ativa")
	check(born_pos.distance_to(at + Vector3(0, 2.0, 0)) > 1.0, "clarão puxado para a câmera ao nascer (%s)" % born_pos)
	check(born_size < 12.0 * 0.7 - 0.1, "clarão encolhido ao nascer (%.2f)" % born_size)
	fx._place_flash(12.0 * 0.7)
	check(born_pos.distance_to(fx._flash.global_position) < 0.01 and is_equal_approx(born_size, fx._flash.scale.x), "igual à conta de todo quadro")
	fx.free()

## Uma bomba fora do caminho, com infectados parados em volta: só os de perto morrem; jogados, no máximo 2.
func _test_radius() -> void:
	var far := Vector3(33, 0, -33)
	var near := _frozen(far + Vector3(5, 0, 0))
	var out := _frozen(far + Vector3(12.5, 0, 0))
	var pile: Array[Zombie] = []
	for i in 8:
		pile.append(_frozen(far + Vector3(-1.0 - 0.3 * i, 0, 0.5)))
	var log_n := bombing.bomb_log.size()
	bombing.explode(far, false)
	check(near.state == "dead" or near.is_queued_for_deletion(), "a 5 m da bomba morre (%s)" % near.state)
	check(out.state != "dead", "a 12,5 m da bomba vive (%s)" % out.state)
	var info: Dictionary = bombing.bomb_log[log_n]
	check(info["tossed"] <= FinalBombing.TOSS_MAX_PER_BOMB, "no máximo %d corpos jogados (%d)" % [FinalBombing.TOSS_MAX_PER_BOMB, info["tossed"]])
	check(is_equal_approx(Engine.time_scale, 1.0), "uma bomba comum não põe câmera lenta (%f)" % Engine.time_scale)
	var delay: float = float(info["sound_at"]) - float(info["t"])
	check(delay > 0.05 and delay < 0.5, "o estrondo chega depois do clarão (%.3f s)" % delay)
	# nenhuma partícula parada desenhada antes de soltar
	for fx in main.world.get_children():
		pass
	for fx in bombing.get_children():
		if fx is BombFx:
			for c in fx.find_children("*", "CPUParticles3D", true, false):
				var cp := c as CPUParticles3D
				check(cp.emitting or not cp.is_visible_in_tree(), "partícula da bomba: ou solta ou escondida")
	bombing.bomb_log.remove_at(log_n) # a de teste não conta nas 24

## A cena inteira até o fim: 24 bombas e a final, longe do meio, câmera lenta só depois da última.
func _test_whole() -> void:
	var slow_before_final := false
	var t0 := Time.get_ticks_msec()
	Engine.time_scale = 6.0
	while not scene._ended and Time.get_ticks_msec() - t0 < 120000:
		await process_frame
		if bombing.final_t < 0.0 and is_equal_approx(Engine.time_scale, FinalBombing.SLOWMO):
			slow_before_final = true
		if bombing.final_t >= 0.0:
			Engine.time_scale = minf(Engine.time_scale, FinalBombing.SLOWMO)
	Engine.time_scale = 1.0
	check(scene._ended, "o bombardeio chegou ao fim")
	check(not slow_before_final, "a câmera lenta só vem depois da última bomba")
	check(bombing.jets_made == 6, "seis caças (%d)" % bombing.jets_made)
	var jets := bombing.get_children().filter(func(c: Node) -> bool: return c is AudioStreamPlayer and (c as AudioStreamPlayer).stream.resource_path.contains("jato_"))
	check(jets.size() == 6 and jets.all(func(c: AudioStreamPlayer) -> bool: return is_equal_approx(c.volume_db, -6.0)), "os caças soam a -6 dB (%d)" % jets.size())
	var normal := 0
	var final_log: Dictionary = {}
	var min_dist := INF
	for e: Dictionary in bombing.bomb_log:
		if e["final"]:
			final_log = e
		else:
			normal += 1
			min_dist = minf(min_dist, (e["pos"] as Vector3).distance_to(FinalBombing.FINAL_POS))
	check(normal == 24, "24 bombas das passadas (%d)" % normal)
	check(not final_log.is_empty() and final_log["tossed"] <= FinalBombing.FINAL_TOSS_MAX, "a final joga no máximo %d" % FinalBombing.FINAL_TOSS_MAX)
	check(min_dist > 11.0, "nenhuma das 24 cai a menos de 11 m do meio (%.1f)" % min_dist)
	check(bombing.bomb_log.back()["final"], "a última é a final")
	var bosses_alive := 0
	for b: Array in bombing._bosses:
		if b[4]:
			bosses_alive += 1
	check(final_log["bosses"] >= 1 and bosses_alive == 0, "a final pega os bosses que restam e nenhum sobra (%d pegos, %d vivos)" % [final_log["bosses"], bosses_alive])
	var glowing := 0
	for b: Array in bombing._bosses:
		for mi: MeshInstance3D in (b[0] as Node3D).find_children("*", "MeshInstance3D", true, false):
			var skin := mi.get_surface_override_material(0) as StandardMaterial3D
			if skin != null and skin.next_pass != null:
				var strength: Variant = mi.get_instance_shader_parameter("aura")
				if strength == null or float(strength) > 0.0:
					glowing += 1
	check(glowing == 0, "Abominação morta não fica com a aura acesa (%d)" % glowing)
	var alive := 0
	for z in main.zombies_node.get_children():
		if z is Zombie and (z as Zombie).state != "dead" and (z as Zombie).global_position.distance_to(FinalBombing.FINAL_POS) < 40.0:
			alive += 1
	check(alive == 0, "a final apagou tudo ao redor (%d vivos)" % alive)
	check(main.campaign.state == "won", "e a campanha acabou")

func _test_cleanup() -> void:
	main.start_phase(1)
	await _frames(3)
	check(main.final_scene == null and is_equal_approx(Engine.time_scale, 1.0), "recomeçar desfaz a cena")
	var left := 0
	for n in main.world.get_children():
		if n is FinalBombing or n is FinalScene or n is BombFx or n is SporeFog:
			left += 1
	check(left == 0, "nada do bombardeio sobra no mundo (%d)" % left)
	var wall: Node = main.arena.find_child("barreira", true, false)
	check(wall != null and (wall as Node3D).visible, "a barreira volta")
	await _test_cleanup_in_slowmo()

## Recomeçar no meio da câmera lenta: o tempo volta ao normal e nada sobra.
func _test_cleanup_in_slowmo() -> void:
	await _begin()
	await _run_to(FinalScene.BOMB0 + 0.05)
	bombing = scene.bombing
	Engine.time_scale = 6.0
	var guard := 0
	while bombing.final_t < 0.0 and guard < 4000:
		await process_frame
		guard += 1
	check(is_equal_approx(Engine.time_scale, FinalBombing.SLOWMO), "estamos na câmera lenta (%f)" % Engine.time_scale)
	main.start_phase(1)
	await _frames(3)
	check(is_equal_approx(Engine.time_scale, 1.0), "recomeçar na câmera lenta devolve o tempo normal")
	var left := 0
	for n in main.world.get_children():
		if n is FinalBombing or n is FinalScene or n is BombFx or n is SporeFog:
			left += 1
	check(left == 0, "e nada do bombardeio sobra (%d)" % left)
