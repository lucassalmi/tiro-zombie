extends "res://tools/tests/test_base.gd"
## O atirador do helicóptero: o relógio das rajadas, a escolha do alvo, o dano, o tiro da cena e os modos.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0

var main: Node
var p: Player
var heli: Helicopter
var gun: DoorGunner
var cam: Camera3D

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_atirador.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	await _frames(5)

func _clear_zombies() -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

## Um infectado parado (sem física: nem anda, nem ataca), já fora do chão.
func _zombie_at(pos: Vector3, state := "chase") -> Zombie:
	var z: Zombie = main._make_zombie(pos)
	z.global_position = pos
	z.state = state
	z.set_physics_process(false)
	z.killed.connect(func(zz: Zombie) -> void:
		main._on_zombie_killed(zz)
		main.pending = 0) # as mortes chamam mais infectados de verdade: aqui só a conta importa
	return z

func _make_heli(origin: Vector3) -> void:
	if heli != null and is_instance_valid(heli):
		heli.free()
	heli = Helicopter.new()
	main.world.add_child(heli)
	heli.build()
	heli.global_transform = Transform3D(Basis.IDENTITY, origin)
	gun = DoorGunner.new()
	gun.setup(main, heli)

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900) # sem janela a tela é um quadradinho: o "está na tela" precisa do formato de verdade
	_test_burst_clock()
	await _new_main()
	_test_pick_target()
	await _test_damage()
	_test_scene_shot()
	await _test_flash_aim()
	await _test_smoke_follows_gun()
	await _test_modes()
	await _test_in_game()
	await _test_seamless()
	finish()

func _test_burst_clock() -> void:
	var g := DoorGunner.new()
	var frames: Array[int] = []
	for k in 600: # 10 s
		if g.tick_burst(DT):
			frames.append(k)
	check(frames.size() >= 4 and frames[0] == 0, "o primeiro tiro sai no quadro 0 (%s)" % str(frames.slice(0, 6)))
	check(frames[1] in [7, 8] and frames[2] == 15 and frames[3] in [22, 23], "4 tiros a cada 1/8 s (%s)" % str(frames.slice(0, 4)))
	check(absi((frames[4] - frames[3]) - 36) <= 1, "o quinto sai 0,6 s depois do quarto (%d quadros)" % (frames[4] - frames[3]))
	var bursts := 0
	var in_burst := 0
	var gaps_ok := true
	for i in range(1, frames.size()):
		var gap := frames[i] - frames[i - 1]
		in_burst += 1
		if in_burst == DoorGunner.BURST:
			in_burst = 0
			bursts += 1
			gaps_ok = gaps_ok and absi(gap - 36) <= 1
		else:
			gaps_ok = gaps_ok and gap in [7, 8]
	check(gaps_ok, "em 10 s todos os intervalos são 1/8 s ou 0,6 s")
	check(frames.size() >= 40 and frames.size() <= 44 and frames.size() % DoorGunner.BURST in [0, 1, 2, 3], "em 10 s saem de 40 a 44 tiros (%d)" % frames.size())
	g.free()

func _test_pick_target() -> void:
	_clear_zombies()
	cam = Camera3D.new()
	root.add_child(cam)
	cam.global_position = Vector3(0, 12, 12)
	cam.look_at(Vector3.ZERO)
	cam.make_current()
	var from := Vector3(0, 1.5, 0)
	var facing := Vector3.RIGHT
	var soldier := Vector3(-30, 0, 0)
	var za := _zombie_at(Vector3(3, 0, 0))
	var zb := _zombie_at(Vector3(5, 0, 2))
	var zc := _zombie_at(Vector3(7, 0, -2))
	var zoff := _zombie_at(Vector3(2, 40, 0)) # mais perto do soldado, mas fora da tela (lá no alto)
	var zarc := _zombie_at(Vector3(2, 0, -3.5)) # 60° para o lado, mais perto do soldado que o za
	var zdead := _zombie_at(Vector3(1, 0, 0.2), "dead")
	var zrise := _zombie_at(Vector3(1, 0, -0.2), "rise")
	for z in [za, zb, zc, zarc]:
		check(BossScreen.on_screen(cam, z.global_position + Vector3(0, 1, 0)), "o infectado em %s está na tela" % str(z.global_position))
	check(not BossScreen.on_screen(cam, zoff.global_position + Vector3(0, 1, 0)), "o do alto está fora da tela")
	var all := [za, zb, zc, zoff, zarc, zdead, zrise]
	check(DoorGunner.pick_target(cam, all, soldier, from, facing, 35.0) == za, "escolhe o da tela e do arco mais perto do soldado (sem o fora da tela, o fora do arco, o morto e o saindo do chão)")
	check(DoorGunner.pick_target(cam, [zoff, zarc, zdead, zrise], soldier, from, facing, 35.0) == null, "sem ninguém que sirva, null")
	check(DoorGunner.pick_target(cam, [zarc], soldier, from, facing, 70.0) == zarc, "com o arco maior, o do lado entra")
	var zatk := _zombie_at(Vector3(2.5, 0, 0.3), "attack")
	check(DoorGunner.pick_target(cam, [zatk, zb], soldier, from, facing, 35.0) == zatk, "quem está atacando também vale")
	# o soldado no caminho do tiro
	var s2 := Vector3(5, 0, 0.2)
	var zx := _zombie_at(Vector3(10, 0, 0))
	var zy := _zombie_at(Vector3(10, 0, 4))
	check(BossScreen.on_screen(cam, zx.global_position + Vector3(0, 1, 0)) and BossScreen.on_screen(cam, zy.global_position + Vector3(0, 1, 0)), "o x e o y estão na tela")
	check(DoorGunner.pick_target(cam, [zx], s2, from, facing, 35.0) == null, "com o soldado no meio do caminho, null")
	check(DoorGunner.pick_target(cam, [zx, zy], s2, from, facing, 35.0) == zy, "e escolhe o outro, que não passa por ele")
	check(DoorGunner.pick_target(cam, [zx, zy], Vector3(5, 0, 1.0), from, facing, 35.0) == zx, "a 1 m do caminho (mais que 0,7 m), o tiro é livre")
	_clear_zombies()

func _test_damage() -> void:
	_clear_zombies()
	_make_heli(p.global_position + Vector3(-12, 0, 0))
	var shots: Array[Zombie] = []
	gun.shot.connect(func(z: Zombie) -> void: shots.append(z))
	var z := _zombie_at(heli.global_position + Vector3(14, 0, 0))
	var hp0: float = z.hp
	for pl in main.sfx._pool3d:
		pl.stop()
	gun.fire_at(z, DoorGunner.DAMAGE)
	var loud: Array = main.sfx._pool3d.filter(func(pl: AudioStreamPlayer3D) -> bool: return pl.playing and is_equal_approx(pl.volume_db, 0.0))
	check(loud.size() == 1, "na partida o tiro dele sai a 0 dB (%d)" % loud.size())
	check(is_equal_approx(DoorGunner.SOUND_DB, -7.0), "a cena final continua com -7 dB")
	check(is_equal_approx(z.hp, hp0 - 24.0), "um tiro tira 24 de vida (%.1f -> %.1f)" % [hp0, z.hp])
	check(z.last_hit_by == DoorGunner.SOURCE and DoorGunner.SOURCE == "atirador", "grava quem acertou")
	check(shots.size() == 1 and shots[0] == z, "emite o shot")
	var z2 := _zombie_at(heli.global_position + Vector3(14, 0, 2))
	main.start_phase(7)
	_clear_zombies()
	var z7 := _zombie_at(heli.global_position + Vector3(14, 0, -2))
	var hp7: float = z7.hp
	var n := 0
	while z7.state != "dead" and n < 100:
		gun.fire_at(z7, DoorGunner.DAMAGE)
		n += 1
	check(n == int(ceil(hp7 / 24.0)), "morre em ceil(vida/24) tiros:%d tiros para %.0f de vida" % [n, hp7])
	z2.queue_free()
	_clear_zombies()

func _test_scene_shot() -> void:
	_clear_zombies()
	var z := _zombie_at(heli.global_position + Vector3(14, 0, 0))
	var hp0: float = z.hp
	var muzzle := gun.mount.muzzle()
	for pl in main.sfx._pool3d: # sem som de verdade, os tiros de antes ficam "tocando" para sempre
		pl.stop()
	var played: Array = []
	var cb := func(n: String, positional: bool) -> void: played.append([n, positional])
	main.sfx.played.connect(cb)
	var killed := DoorGunner.shoot(main, muzzle, null, Vector3(8, 0, 3), 20.0)
	check(not killed and is_equal_approx(z.hp, hp0) and z.state == "chase", "sem alvo não fere ninguém e devolve false")
	check(played.size() >= 1 and played[0] == ["rifle", true], "com `positional` o som tem posição (%s)" % str(played))
	played.clear()
	DoorGunner.shoot(main, muzzle, null, Vector3(8, 0, 3), 20.0, "cine", -10.0, false)
	check(played.size() >= 1 and played[0] == ["rifle", false], "sem `positional` o som sai sem posição (%s)" % str(played))
	main.sfx.played.disconnect(cb)
	check(not DoorGunner.shoot(main, muzzle, z, Vector3.ZERO, 20.0, "cine"), "um tiro que não mata devolve false")
	check(DoorGunner.shoot(main, muzzle, z, Vector3.ZERO, z.hp + 1.0, "cine") and z.state == "dead", "com z.hp + 1 de dano devolve true e ele cai")
	_clear_zombies()

## O clarão aponta para onde o risco vai, mesmo com a base da arma torta.
func _test_flash_aim() -> void:
	_clear_zombies()
	await _frames(60)
	var muzzle := gun.mount.muzzle()
	var ground := muzzle + Vector3(8, -2, 1)
	var crooked := Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.3), muzzle)
	DoorGunner.shoot(main, muzzle, null, ground, 1.0, "cine", -10.0, false, crooked)
	var flash: Node3D = main.fx.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c.visible and c.has_meta("muzzle"))[0]
	var tracer: Tracer = main.fx._tracers.filter(func(t: Tracer) -> bool: return t.is_active())[0]
	var deg := rad_to_deg((-flash.basis.z).normalized().angle_to(tracer._dir))
	check(deg < 1.0, "o clarão sai na direção do traço (%.1f°)" % deg)
	await _frames(60)

## A fumacinha do fim da rajada sai de onde a arma dele está nessa hora, não de onde estava no último tiro.
func _test_smoke_follows_gun() -> void:
	_clear_zombies()
	var z := _zombie_at(heli.global_position + Vector3(14, 0, 0))
	for i in 40:
		await process_frame
	gun.fire_at(z, 1.0)
	var at_shot := gun.mount.muzzle()
	_clear_zombies() # sem alvo, a rajada para nesse tiro
	var home: Vector3 = heli.global_position
	heli.global_position += Vector3(0, 0, 6) # o helicóptero anda depois do último tiro
	for i in int((GunSmoke.QUIET_TIME + 0.1) * 60.0):
		await process_frame
	var now := gun.mount.muzzle()
	check(at_shot.distance_to(now) > 3.0, "a arma andou depois do tiro (%.1f m)" % at_shot.distance_to(now))
	check(main.fx.smoke.last_origin.distance_to(now) < 0.5, "a fumaça sai da arma onde ela está (%.2f m)" % main.fx.smoke.last_origin.distance_to(now))
	heli.global_position = home
	_clear_zombies()

## Soltou-se uma horda de infectados parados na frente da porta.
func _horde(n: int) -> Array[Zombie]:
	_clear_zombies()
	var out: Array[Zombie] = []
	for i in n:
		var z_off := -(2.4 + 0.3 * (i % 4)) if i % 2 == 0 else 2.3
		out.append(_zombie_at(p.global_position + Vector3(3.8 + 0.5 * i, 0, z_off)))
	return out

func _shots_in(frames: int) -> int:
	var count := [0]
	var cb := func(_z: Zombie) -> void: count[0] += 1
	gun.shot.connect(cb)
	await _frames(frames)
	gun.shot.disconnect(cb)
	return count[0]

func _test_modes() -> void:
	main.start_phase(7)
	main.pending = 0
	TestImmortal.set_on(p, true)
	_make_heli(p.global_position + Vector3(-7.5, 0, 0))
	_horde(8)
	await _frames(3)
	for m in ["seated", "standing"]:
		gun.set_mode(m)
		var n := await _shots_in(150)
		check(n > 0, "%s: atira (%d tiros em 2,5 s)" % [m, n])
		_horde(8)
	for m in ["lowering", "descending"]:
		gun.set_mode(m)
		var n := await _shots_in(120)
		check(n == 0, "%s: não atira (%d tiros)" % [m, n])
	gun.set_mode("descending")
	await _frames(180) # a descida dura 2,6 s
	check(gun.mode == "standing", "terminada a descida, ele fica de pé (%s)" % gun.mode)
	check(gun.rig.anim.current_animation == DoorGunner.IDLE_ANIM, "com o Idle_Gun do jogo (%s)" % gun.rig.anim.current_animation)
	_clear_zombies()

func _test_in_game() -> void:
	main.start_phase(7)
	main.pending = 0
	TestImmortal.set_on(p, false)
	p.health = p.max_health
	_make_heli(p.global_position + Vector3(-7.5, 0, 0))
	gun.set_mode("standing")
	var horde := _horde(10)
	await _frames(3)
	var seen := 0
	for z in horde:
		if BossScreen.on_screen(main.cam, z.global_position + Vector3(0, 1, 0)):
			seen += 1
	check(seen >= 6, "a horda está na tela (%d de 10)" % seen)
	var kills_before: int = main.kills
	var health_before := p.health
	await _frames(600) # 10 s
	var dead := 0
	for z in horde:
		if is_instance_valid(z) and z.state == "dead":
			dead += 1
	check(dead >= 3, "em 10 s o atirador derruba vários (%d de 10)" % dead)
	check(is_equal_approx(p.health, health_before) and not p.dead, "o soldado não perde vida (%.1f)" % p.health)
	check(main.kills == kills_before, "as mortes dele não somam nas MORTES (%d)" % (main.kills - kills_before))
	# as caixas saem como sempre: o mesmo sorteio, com ou sem atirador
	var z := _zombie_at(p.global_position + Vector3(20, 0, 20))
	var results: Array[int] = []
	for c in main.world.get_children(): # as caixas que a luta já soltou
		if c is Pickup:
			c.queue_free()
	await _frames(2)
	for who in [DoorGunner.SOURCE, ""]:
		p.reserve[p.primary] = 0
		p.grenades = 0
		z.last_hit_by = who
		seed(7)
		for i in 60:
			main._on_zombie_killed(z)
		var boxes := 0
		for c in main.world.get_children():
			if c is Pickup:
				boxes += 1
				c.queue_free()
		results.append(boxes)
		await _frames(2)
	check(results[0] > 0 and results[0] == results[1], "as caixas saem como sempre (%d com o atirador, %d sem)" % [results[0], results[1]])
	_clear_zombies()

func _test_seamless() -> void:
	main.start_phase(7)
	_clear_zombies()
	_make_heli(p.global_position + Vector3(-7.5, 0, 0))
	gun.set_mode("lowering")
	await _frames(250) # 4,0 s e uma folga: a animação fica no último quadro
	gun.rig.skel.force_update_all_bone_transforms()
	var before := GunMount.bone_pos(gun.rig.skel, "Hips")
	var spine_before := GunMount.bone_pos(gun.rig.skel, "Head")
	gun.set_mode("descending")
	gun.rig.anim.speed_scale = 0.0
	await _frames(2)
	gun.rig.skel.force_update_all_bone_transforms()
	var after := GunMount.bone_pos(gun.rig.skel, "Hips")
	var spine_after := GunMount.bone_pos(gun.rig.skel, "Head")
	check(before.distance_to(after) < 0.001, "o quadril não pula na troca (%.2f mm)" % (before.distance_to(after) * 1000.0))
	check(spine_before.distance_to(spine_after) < 0.001, "a cabeça também não (%.2f mm)" % (spine_before.distance_to(spine_after) * 1000.0))
