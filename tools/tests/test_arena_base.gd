extends "res://tools/tests/test_base.gd"
## Testa que a arena (chão, muros, luzes, lua, ambiente) mora no nó Arena e é igual à de antes.

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var world: Node = main.get_node("World")
	var arena: Node = world.find_children("*", "Arena", false, false).front() if world.find_children("*", "Arena", false, false).size() > 0 else null
	check(arena != null, "existe um nó Arena dentro do World")
	if arena == null:
		finish()
		return
	arena.lighting.set_hour(4) # o jogo começa de tarde; as luzes conferidas aqui são as da noite

	var h := ArenaLayout.HALF_SIZE
	var t := ArenaLayout.WALL_THICKNESS
	var want := [Vector3(0, 0, -(h + t / 2)), Vector3(0, 0, h + t / 2), Vector3(-(h + t / 2), 0, 0), Vector3(h + t / 2, 0, 0)]
	var walls := arena.get_children().filter(func(c: Node) -> bool: return c is StaticBody3D and c.collision_layer == 1 and (c as Node3D).position.y > 0.1 and (c as Node3D).position.y < 1.0)
	check(walls.size() == 4, "4 muros na camada 1 (tem %d)" % walls.size())
	for w in want:
		var found := false
		for b in walls:
			var p: Vector3 = (b as Node3D).position
			if absf(p.x - w.x) < 0.01 and absf(p.z - w.z) < 0.01:
				found = true
		check(found, "muro em %s" % str(w))
	# textura de pedra (PBR) nos muros, repetindo a cada 4 m no mundo todo (sem esticar)
	for b in walls:
		var mi := (b as Node).get_child(1) as MeshInstance3D
		var m := mi.material_override as StandardMaterial3D
		check(m != null and m.albedo_texture != null and m.normal_enabled and m.normal_texture != null and m.roughness_texture != null, "muro com textura de cor, relevo e aspereza")
		check(m != null and m.uv1_triplanar and m.uv1_world_triplanar and absf(m.uv1_scale.x - 0.25) < 0.001, "textura do muro em triplanar de mundo, 4 m por repetição")

	# só as luzes do meio (os postes têm luzes próprias, testadas em test_arena_lighting.gd)
	var lights := arena.find_children("CenterLight*", "OmniLight3D", true, false)
	check(lights.size() == 5, "5 luzes do meio (tem %d)" % lights.size())
	for pos in ArenaLayout.CENTER_LIGHTS:
		var ok := false
		for l in lights:
			var ol := l as OmniLight3D
			if ol.position.distance_to(pos + Vector3(0, 5.5, 0)) < 0.01 \
					and ol.light_color.is_equal_approx(Color(1.0, 0.62, 0.3)) \
					and is_equal_approx(ol.light_energy, 1.6) and is_equal_approx(ol.omni_range, 11.0) \
					and is_equal_approx(ol.omni_attenuation, 1.2) and not ol.shadow_enabled:
				ok = true
		check(ok, "luz do meio em %s com cor, energia, alcance e atenuação de sempre" % str(pos))

	var envs := arena.find_children("*", "WorldEnvironment", true, false)
	check(envs.size() == 1 and (envs[0] as WorldEnvironment).environment.glow_enabled, "WorldEnvironment com glow")
	var moons := arena.find_children("*", "DirectionalLight3D", true, false)
	check(moons.size() == 1 and (moons[0] as DirectionalLight3D).shadow_enabled, "lua com sombra")

	var floor_ok := false
	for c in arena.find_children("*", "StaticBody3D", true, false):
		if c.collision_layer == 1 and (c as Node3D).position.y == 0.0 and (c as Node3D).get_parent() is ArenaGround:
			floor_ok = true
	check(floor_ok, "chão com colisão na camada 1")

	main.queue_free()
	await process_frame
	finish()
