extends "res://tools/tests/test_base.gd"
## O helicóptero (chegada, decolagem, montagem), o boneco que só segue animação e a M4 nas mãos ou nas costas.
## Rodar com: --fixed-fps 60

const STEP := 0.05
const ROTOR_RADIUS := 7.45
const ROTOR_HEIGHT := 4.4
const DT := 1.0 / 60.0

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _out_of(rest: Transform3D) -> Vector3:
	return Vector3(rest.origin.x, 0.0, rest.origin.z).normalized()

func _yaw(b: Basis) -> float:
	return atan2(b.z.x, b.z.z)

func _initialize() -> void:
	await process_frame
	_test_arrival_points()
	_test_arrival_smooth()
	_test_arrival_clear()
	_test_nose()
	_test_takeoff()
	await _test_build()
	await _test_puppet()
	await _test_gun()
	_test_smoke_and_dust()
	finish()

func _test_arrival_points() -> void:
	var table := {20.0: [140.0, 35.0], 15.0: [60.0, 25.0], 8.0: [10.0, 16.0], 4.0: [0.0, 6.0], 0.0: [0.0, 0.0]}
	for c in 4:
		var rest := ArenaLayout.heli_rest(c)
		var out := _out_of(rest)
		for before in table:
			var xf := Helicopter.arrival_xf(rest, before)
			var want: Vector3 = rest.origin + out * float(table[before][0]) + Vector3.UP * float(table[before][1])
			check(xf.origin.distance_to(want) < 0.01, "canto %d, %.0f s: o ponto da tabela (%s contra %s)" % [c, before, str(xf.origin), str(want)])
		var last := Helicopter.arrival_xf(rest, 0.0)
		check(last.origin.is_equal_approx(rest.origin) and last.basis.is_equal_approx(rest.basis), "canto %d: com 0 é o rest exato" % c)
		check(Helicopter.arrival_xf(rest, 25.0).origin.is_equal_approx(Helicopter.arrival_xf(rest, 20.0).origin), "canto %d: 25 é igual a 20" % c)

func _ground(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)

func _test_arrival_smooth() -> void:
	for c in 4:
		var rest := ArenaLayout.heli_rest(c)
		var prev := Helicopter.arrival_xf(rest, 20.0).origin
		var prev_speed := -1.0
		var worst_jump := 0.0
		var rises := 0
		var grows := 0
		var drift := 0.0
		var before := 20.0 - STEP
		while before >= -0.0001:
			var p := Helicopter.arrival_xf(rest, maxf(before, 0.0)).origin
			var speed := (_ground(p) - _ground(prev)).length() / STEP
			if prev_speed >= 0.0:
				worst_jump = maxf(worst_jump, absf(speed - prev_speed))
			if p.y > prev.y + 0.0001:
				rises += 1
			if (_ground(p) - _ground(rest.origin)).length() > (_ground(prev) - _ground(rest.origin)).length() + 0.0001:
				grows += 1
			if before <= 4.0 and before > 0.0:
				drift = maxf(drift, (_ground(p) - _ground(rest.origin)).length())
			prev = p
			prev_speed = speed
			before -= STEP
		check(worst_jump < 0.5, "canto %d: sem tranco, a velocidade no chão muda %.3f m/s entre amostras" % [c, worst_jump])
		check(rises == 0, "canto %d: a altura nunca sobe" % c)
		check(grows == 0, "canto %d: a distância para fora nunca cresce" % c)
		check(drift < 0.01, "canto %d: dos 4 s ao pouso não sai do lugar no chão (%.3f)" % [c, drift])

func _post_top() -> float:
	var post := (load(ArenaLayout.POSTS[0]["model"]) as PackedScene).instantiate() as Node3D
	var top := SoldierRig.local_aabb(post).end.y
	post.free()
	return top

func _test_arrival_clear() -> void:
	var top := _post_top()
	for c in 4:
		var rest := ArenaLayout.heli_rest(c)
		var before := 20.0
		var high_outside := true
		var walls_ok := true
		var disc_ok := true
		while before >= 0.0:
			var xf := Helicopter.arrival_xf(rest, before)
			var o := xf.origin
			if absf(o.x) > ArenaLayout.HALF_SIZE or absf(o.z) > ArenaLayout.HALF_SIZE:
				high_outside = high_outside and o.y >= 14.0
			var corners := ArenaLayout.heli_outline(xf)
			if o.y < 2.0:
				for p in corners:
					walls_ok = walls_ok and absf(p.x) <= ArenaLayout.HALF_SIZE - 0.4 and absf(p.z) <= ArenaLayout.HALF_SIZE - 0.4
			var tilt := absf(asin(clampf(xf.basis.y.dot(Vector3.UP), -1.0, 1.0)))
			var disc_low := o.y + ROTOR_HEIGHT - ROTOR_RADIUS * sin(tilt)
			for post in ArenaLayout.POSTS:
				var pp: Vector3 = post["pos"]
				if Vector2(pp.x - o.x, pp.z - o.z).length() < ROTOR_RADIUS + 0.3:
					disc_ok = disc_ok and disc_low > top + 0.3
			before -= STEP
		check(high_outside, "canto %d: fora do muro a base fica a pelo menos 14 m" % c)
		check(walls_ok, "canto %d: a pegada nunca encosta no muro" % c)
		check(disc_ok, "canto %d: o disco da hélice nunca encosta em poste" % c)

func _test_nose() -> void:
	for c in 4:
		var rest := ArenaLayout.heli_rest(c)
		var want := _yaw(rest.basis)
		for before in [16.0, 12.0, 8.0, 4.0, 1.0, 0.0]:
			var d := rad_to_deg(wrapf(_yaw(Helicopter.arrival_xf(rest, before).basis) - want, -PI, PI))
			check(absf(d) < 0.5, "canto %d, %.0f s: o nariz está no giro do pouso (%.2f°)" % [c, before, d])

## A conta da prévia (_update_heli), quadro a quadro com o mesmo passo, copiada direto.
func _preview_takeoff(rest: Transform3D, seconds: float) -> Vector3:
	var pos := rest.origin + Vector3(0, 3, 0)
	var yaw := _yaw(rest.basis)
	var t := 3.0
	while t <= 3.0 + seconds + 0.0001: # o quadro de u = 0 também anda (com velocidade 0)
		var u := t - 3.0
		var v := 32.0 * smoothstep(0.0, 5.5, u)
		var vy := 5.5 * smoothstep(0.0, 2.5, u)
		yaw += deg_to_rad(16.0) * smoothstep(0.8, 2.8, u) * DT
		var fwd := Basis(Vector3.UP, yaw) * Vector3(0, 0, -1)
		pos += fwd * v * DT + Vector3.UP * vy * DT
		t += DT
	return pos

func _test_takeoff() -> void:
	var rest := ArenaLayout.heli_rest(0)
	var track := Helicopter.takeoff_track(rest, 9.0)
	check(track[0].origin.is_equal_approx(rest.origin) and track[0].basis.is_equal_approx(rest.basis), "o primeiro ponto da decolagem é o rest")
	var at3 := Helicopter.track_at(track, 3.0)
	check(absf(at3.origin.y - 3.0) < 0.5 and Vector2(at3.origin.x - rest.origin.x, at3.origin.z - rest.origin.z).length() < 0.5, "em 3 s subiu uns 3 m e quase não andou")
	var at9 := Helicopter.track_at(track, 9.0)
	check(Vector2(at9.origin.x - rest.origin.x, at9.origin.z - rest.origin.z).length() > 40.0 and at9.origin.y > 15.0, "em 9 s está a mais de 40 m e 15 m de altura (%s)" % str(at9.origin))
	for s in [4.0, 6.0, 8.0]:
		var want := _preview_takeoff(rest, s - 3.0)
		var got := Helicopter.track_at(track, s).origin
		check(got.distance_to(want) < 0.05, "em %.0f s bate com a conta da prévia (%.3f m de diferença)" % [s, got.distance_to(want)])
	for c in range(1, 4):
		var r := ArenaLayout.heli_rest(c)
		var t := Helicopter.takeoff_track(r, 9.0)
		var wantc := _preview_takeoff(r, 5.0)
		check(Helicopter.track_at(t, 8.0).origin.distance_to(wantc) < 0.05, "canto %d: a decolagem também bate" % c)

func _test_build() -> void:
	var h := Helicopter.new()
	get_root().add_child(h)
	h.build()
	check(h.model != null and h.model.find_child("Corpo", true, false) != null, "build cria o modelo")
	check(h.discs.size() == 2, "e os 2 discos")
	check(h.pilot != null and h.pilot.anim.current_animation == "r/piloto", "e o piloto com a pose")
	check(h.hull_body.collision_layer == 0 and h.tail_body.collision_layer == 0, "os dois bloqueios nascem desligados")
	check(h.hull_body.get_parent() == h and h.tail_body.get_parent() == h, "e são filhos do helicóptero")
	h.set_hull(true)
	check(h.hull_body.collision_layer == 1 and h.tail_body.collision_layer == 1, "set_hull(true) liga os dois na camada 1")
	h.set_hull(false)
	check(h.loop_3d is AudioStreamPlayer3D and h.loop_3d.stream.get("loop") == true, "o som é um aparelho 3D próprio, em loop")
	check(is_equal_approx(h.loop_3d.unit_size, 16.0) and is_equal_approx(h.loop_3d.max_distance, 250.0) and is_equal_approx(h.loop_3d.volume_db, 0.0), "com os números do plano (na partida, 0 dB)")
	check(is_equal_approx(Helicopter.LOOP_DB, -6.0), "a cena final continua com -6 dB")
	h.play_loop()
	await _frames(2)
	check(h.loop_3d.playing, "e toca")
	var before := h.spin_angle()
	h.spin()
	check(is_equal_approx(h.spin_angle() - before, Helicopter.ROTOR_STEP), "spin() avança exatamente um ROTOR_STEP")
	h.global_transform = ArenaLayout.heli_rest(0)
	check(h.door_point().is_equal_approx(ArenaLayout.heli_rest(0) * Helicopter.DOOR), "door_point")
	h.queue_free()
	await process_frame

func _layers(rig: SoldierRig) -> Array[SkeletonModifier3D]:
	return [rig.ik, rig._stance, rig.overlay, rig.hand_grip]

func _test_puppet() -> void:
	var rig := SoldierRig.new()
	get_root().add_child(rig)
	RescuePuppet.add_anims(rig, ["subida_soldado"], [])
	check(rig.anim.has_animation("r/subida_soldado"), "add_anims põe a biblioteca r")
	RescuePuppet.make(rig)
	check(_layers(rig).all(func(m: SkeletonModifier3D) -> bool: return not m.active), "make desliga as 4 camadas do jogo")
	check(not rig.gun_pivot.visible, "e esconde a arma do jogo")
	rig.set_game_layers(true)
	check(_layers(rig).all(func(m: SkeletonModifier3D) -> bool: return m.active and is_equal_approx(m.influence, 1.0)), "ligar volta tudo com força 1")
	rig.set_game_layers(false, 0.3)
	await _frames(9)
	var mid: float = rig.ik.influence
	check(mid > 0.05 and mid < 0.95, "no meio dos 0,3 s a força está a meio caminho (%.2f)" % mid)
	await _frames(15)
	check(_layers(rig).all(func(m: SkeletonModifier3D) -> bool: return is_zero_approx(m.influence) and not m.active), "depois de 0,3 s a força é 0 e as camadas desligam")
	RescuePuppet.release(rig)
	check(_layers(rig).all(func(m: SkeletonModifier3D) -> bool: return m.active and is_equal_approx(m.influence, 1.0)), "release: as 4 camadas voltam com força 1")
	check(rig.gun_pivot.visible and not rig.anim.has_animation_library("r"), "e a arma aparece e a biblioteca r sai")
	rig.queue_free()
	await process_frame

func _test_gun() -> void:
	var rig := SoldierRig.new()
	get_root().add_child(rig)
	RescuePuppet.make(rig)
	var holder := Node3D.new()
	get_root().add_child(holder)
	var gm := GunMount.attach(rig, holder)
	check(rig.skel.get_child(rig.skel.get_child_count() - 1) == gm, "o GunMount é o último filho do esqueleto")
	check(gm.gun.get_parent() == holder, "a M4 fica dentro do pai")
	gm.set_mode("hands")
	await _frames(3)
	var hand := GunMount.bone_pos(rig.skel, "RightHand")
	check(gm.gun.visible and gm.gun.global_position.distance_to(hand) < 0.35, "nas mãos, a M4 segue a mão (%.2f m)" % gm.gun.global_position.distance_to(hand))
	gm.set_mode("back", 0.45)
	var min_head := INF
	for i in 27: # 0,45 s
		await process_frame
		min_head = minf(min_head, gm.muzzle().distance_to(GunMount.bone_pos(rig.skel, "Head")))
	check(min_head > 0.2, "no arco para as costas o cano fica a mais de 0,2 m da cabeça (%.2f)" % min_head)
	await _frames(6)
	var chest := GunMount.bone_pos(rig.skel, "Spine2")
	check(gm.gun.global_position.distance_to(chest) < 0.5, "depois de 0,45 s ela está nas costas (%.2f m)" % gm.gun.global_position.distance_to(chest))
	holder.free()
	check(not is_instance_valid(gm.gun), "apagar o pai apaga a M4")
	rig.queue_free()
	await process_frame

func _test_smoke_and_dust() -> void:
	for p in [Helicopter.make_smoke(), Helicopter.make_dust()]:
		check(not p.emitting and not p.visible, "a fumaça e a poeira saem escondidas e sem soltar")
		p.free()
