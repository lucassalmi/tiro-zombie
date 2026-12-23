extends "res://tools/tests/test_base.gd"
## Testa as luzes: as 5 do meio não mudam, cada poste tem luz própria e só uma falha.
## Rodar com: --fixed-fps 60 (a troca de hora é conferida contando quadros).

func _lights(arena: Arena, prefix: String) -> Array[OmniLight3D]:
	var out: Array[OmniLight3D] = []
	for c in arena.lighting.get_children():
		if c is OmniLight3D and String(c.name).begins_with(prefix):
			out.append(c)
	return out

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## A névoa em volume da luta do Rei: desligada de saída, e a hora do dia não mexe nela nem ela na hora.
func _check_spore_fog(arena: Arena) -> void:
	var light := arena.lighting
	var env: Environment = light.env
	check(not light.spore_fog_on() and not env.volumetric_fog_enabled, "a névoa em volume começa desligada")
	light.set_hour(4)
	var fog_density := env.fog_density
	var fog_color := env.fog_light_color
	var sky := env.background_color
	light.set_spore_fog(true)
	check(light.spore_fog_on() and env.volumetric_fog_enabled, "ligada")
	check(is_zero_approx(env.volumetric_fog_density), "sem densidade própria (o resto da arena não ganha névoa)")
	check(is_equal_approx(env.volumetric_fog_length, light.SPORE_FOG_LENGTH), "com o alcance de %.0f m" % light.SPORE_FOG_LENGTH)
	light.set_hour(5)
	check(light.spore_fog_on() and env.volumetric_fog_enabled, "trocar a hora com ela ligada não a desliga")
	light.set_hour(4)
	light.set_spore_fog(false)
	check(not light.spore_fog_on() and not env.volumetric_fog_enabled, "desligada")
	check(is_equal_approx(env.fog_density, fog_density) and env.fog_light_color.is_equal_approx(fog_color) and env.background_color.is_equal_approx(sky), "a névoa comum e o céu ficam como antes")

## Acende/apaga e a troca aos poucos (as horas do dia).
func _check_hours(arena: Arena) -> void:
	var light := arena.lighting
	var env: Environment = light.env
	var centers := _lights(arena, "CenterLight")
	var posts := _lights(arena, "PostLight")

	light.set_hour(1)
	check(env.background_color.is_equal_approx(DayCycle.hour(1)["sky"]), "fase 1: o céu da tarde")
	check(centers.all(func(l: OmniLight3D) -> bool: return not l.visible), "fase 1: luzes do meio apagadas")
	var lit := 0
	for i in 120:
		await process_frame
		lit += posts.filter(func(l: OmniLight3D) -> bool: return l.light_energy > 0.0).size()
	check(lit == 0, "fase 1: postes apagados por 2 s, o que falha também (%d quadros acesos)" % lit)
	check(not light.fireflies.visible, "fase 1: sem vaga-lumes na tela")

	light.set_hour(4)
	check(env.background_color.is_equal_approx(DayCycle.hour(4)["sky"]), "de volta à noite: o céu")
	check(centers.all(func(l: OmniLight3D) -> bool: return l.visible and is_equal_approx(l.light_energy, 1.6)), "de volta à noite: luzes do meio")
	check(posts.all(func(l: OmniLight3D) -> bool: return l == light.flicker_light or is_equal_approx(l.light_energy, 4.5)), "de volta à noite: postes")
	check(light.fireflies.visible, "de volta à noite: vaga-lumes")

	light.set_hour(2)
	light.go_to_hour(3, 6.0)
	await _frames(180)
	check(light.lamps > 0.2 and light.lamps < 0.8 and light.is_changing(), "no meio da troca as luzes estão acendendo (%.2f)" % light.lamps)
	await _frames(192)
	check(is_equal_approx(light.lamps, 1.0) and not light.is_changing(), "a troca termina (%.2f)" % light.lamps)
	check(env.background_color.is_equal_approx(DayCycle.hour(3)["sky"]), "e o céu é o da fase 3")

	light.set_hour(4)
	light.go_to_hour(1, 6.0)
	await _frames(120)
	var before := env.ambient_light_energy
	light.go_to_hour(4, 6.0)
	await process_frame
	check(absf(env.ambient_light_energy - before) < 0.02, "troca no meio de outra: sem pulo (%.3f para %.3f)" % [before, env.ambient_light_energy])

	light.set_hour(1)
	check((light.wall_material.get_shader_parameter("tint") as Color).is_equal_approx(DayCycle.hour(1)["wall_tint"]), "o muro clareia de dia")
	light.set_hour(4)
	check((light.wall_material.get_shader_parameter("tint") as Color).is_equal_approx(DayCycle.hour(4)["wall_tint"]), "e escurece de noite")

func _initialize() -> void:
	await process_frame
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var arena: Arena = main.arena
	arena.lighting.set_hour(4) # as verificações abaixo são as da noite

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
	check(parts.size() >= 1 and arena.lighting.get_node_or_null("Leaves") is Leaves, "tem poeira (%d emissor) e folhas" % parts.size())
	check(arena.lighting.fireflies != null, "e os vaga-lumes (testados em test_fireflies.gd)")
	var total := 0
	for p in parts:
		total += (p as CPUParticles3D).amount
		check((p as CPUParticles3D).cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s sem sombra" % p.name)
	check(total <= 200, "poucas partículas no total (%d)" % total)
	var dust := arena.lighting.get_node("Dust") as CPUParticles3D
	check(((dust.mesh as QuadMesh).material as StandardMaterial3D).albedo_texture != null, "a poeira é um pontinho redondo, não um quadrado")
	check(arena.lighting.find_children("*", "CollisionObject3D", true, false).is_empty(), "luz e partículas sem colisão")

	await _check_hours(arena)
	_check_spore_fog(arena)

	main.queue_free()
	await process_frame
	finish()
