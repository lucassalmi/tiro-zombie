extends "res://tools/tests/test_base.gd"
## Testa as luzes: uma por linha da tabela do mapa, cada poste com luz própria, só uma falha,
## as brechas com luz vermelha pulsando e poucas partículas.

func _lights(arena: Arena, prefix: String) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for c in arena.lighting.get_children():
		if c is OmniLight3D and String(c.name).begins_with(prefix):
			out.append(c)
	return out

func _initialize() -> void:
	await process_frame
	ArenaLayout.use("base")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var arena: Arena = main.arena
	var amb := ArenaLayout.ambience()

	# luzes do meio: uma por linha, com os valores do mapa
	var centers := _lights(arena, "CenterLight")
	check(centers.size() == ArenaLayout.center_lights().size(), "uma luz do meio por linha (%d)" % centers.size())
	for i in centers.size():
		var l := centers[i]
		var p: Vector3 = ArenaLayout.center_lights()[i]
		check(l.position.is_equal_approx(p + Vector3(0, ArenaLighting.LAMP_HEIGHT, 0)), "luz %d na posição da tabela" % i)
		check(l.light_color.is_equal_approx(amb["lampada_cor"]), "luz %d com a cor do mapa" % i)
		check(is_equal_approx(l.light_energy, amb.get("lampada_energia", ArenaLighting.LAMP_ENERGY)), "luz %d com a energia do mapa" % i)
		check(not l.shadow_enabled, "luz %d sem sombra" % i)

	# postes
	var posts := _lights(arena, "PostLight")
	check(posts.size() == ArenaLayout.posts().size(), "uma luz por poste (%d de %d)" % [posts.size(), ArenaLayout.posts().size()])
	for l in posts:
		check(not l.shadow_enabled, "%s sem sombra" % l.name)
	check(arena.lighting.flicker_light != null, "existe a luz que falha")
	var flickers := 0
	for i in ArenaLayout.posts().size():
		if ArenaLayout.posts()[i].get("pisca", false):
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
	var steady: OmniLight3D = posts[1] if posts[1] != arena.lighting.flicker_light else posts[2]
	var e0 := steady.light_energy
	await process_frame
	check(is_equal_approx(steady.light_energy, e0), "poste normal não pisca")

	# brechas: uma luz vermelha por brecha, pulsando
	check(arena.gate_lights.size() == ArenaLayout.gates().size(), "uma luz por brecha (%d)" % arena.gate_lights.size())
	# cada brecha pulsa fora de fase da outra: num mesmo instante as energias são diferentes
	await process_frame
	var glo := INF
	var ghi := -INF
	for l in arena.gate_lights:
		glo = minf(glo, l.light_energy)
		ghi = maxf(ghi, l.light_energy)
	check(ghi - glo > 0.3, "as luzes das brechas pulsam fora de fase (%.2f a %.2f)" % [glo, ghi])

	# partículas leves, sem colisão e sem sombra
	var parts := arena.lighting.find_children("*", "CPUParticles3D", true, false)
	check(parts.size() >= 2, "tem vaga-lumes e poeira (%d emissores)" % parts.size())
	var total := 0
	for p in parts:
		total += (p as CPUParticles3D).amount
		check((p as CPUParticles3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s sem sombra" % p.name)
	check(total <= 250, "poucas partículas no total (%d)" % total)
	check(arena.lighting.find_children("*", "CollisionObject3D", true, false).is_empty(), "luz e partículas sem colisão")

	main.queue_free()
	await process_frame
	finish()
