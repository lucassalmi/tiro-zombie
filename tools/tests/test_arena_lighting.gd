extends "res://tools/tests/test_base.gd"
## Testa as luzes: as 5 do meio não mudam, cada poste tem luz própria e só uma falha.

func _lights(arena: Arena, prefix: String) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for c in arena.lighting.get_children():
		if c is OmniLight3D and String(c.name).begins_with(prefix):
			out.append(c)
	return out

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var arena: Arena = main.arena

	# as 5 luzes do meio continuam idênticas
	var centers := _lights(arena, "CenterLight")
	check(centers.size() == ArenaLayout.CENTER_LIGHTS.size(), "5 luzes do meio (%d)" % centers.size())
	for i in centers.size():
		var l := centers[i]
		var p: Vector3 = ArenaLayout.CENTER_LIGHTS[i]
		check(l.position.is_equal_approx(p + Vector3(0, 5.5, 0)), "luz %d na mesma posição" % i)
		check(l.light_color.is_equal_approx(Color(1.0, 0.62, 0.3)), "luz %d mesma cor" % i)
		check(is_equal_approx(l.light_energy, 1.6), "luz %d mesma energia" % i)
		check(is_equal_approx(l.omni_range, 11.0), "luz %d mesmo alcance" % i)
		check(is_equal_approx(l.omni_attenuation, 1.2), "luz %d mesma atenuação" % i)
		check(not l.shadow_enabled, "luz %d sem sombra" % i)

	# postes
	var posts := _lights(arena, "PostLight")
	check(posts.size() == ArenaLayout.POSTS.size(), "uma luz por poste (%d de %d)" % [posts.size(), ArenaLayout.POSTS.size()])
	for l in posts:
		check(not l.shadow_enabled, "%s sem sombra" % l.name)
	check(arena.lighting.flicker_light != null, "existe a luz que falha")
	var flickers := 0
	for i in ArenaLayout.POSTS.size():
		if ArenaLayout.POSTS[i]["flicker"]:
			flickers += 1
			check(posts[i] == arena.lighting.flicker_light, "a luz que falha é a do poste marcado")
	check(flickers == 1, "exatamente 1 poste falhando")

	# a energia da luz que falha muda ao longo de 2 s
	var lo := INF
	var hi := -INF
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		await process_frame
		var e := arena.lighting.flicker_light.light_energy
		lo = minf(lo, e)
		hi = maxf(hi, e)
	check(hi - lo > 0.05, "energia da luz que falha varia em 2 s (%.2f a %.2f)" % [lo, hi])
	# poste normal fica estável
	var steady: OmniLight3D = posts[1] if posts[1] != arena.lighting.flicker_light else posts[2]
	var e0 := steady.light_energy
	await process_frame
	check(is_equal_approx(steady.light_energy, e0), "poste normal não pisca")

	# partículas leves, sem colisão e sem sombra
	var parts := arena.lighting.find_children("*", "CPUParticles3D", true, false)
	check(parts.size() >= 3, "tem vaga-lumes, poeira e folhas (%d emissores)" % parts.size())
	var total := 0
	for p in parts:
		total += (p as CPUParticles3D).amount
		check((p as CPUParticles3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s sem sombra" % p.name)
	check(total <= 200, "poucas partículas no total (%d)" % total)
	check(arena.lighting.find_children("*", "CollisionObject3D", true, false).is_empty(), "luz e partículas sem colisão")

	main.queue_free()
	await process_frame
	finish()
