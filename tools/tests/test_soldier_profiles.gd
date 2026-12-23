extends "res://tools/tests/test_base.gd"
## Testa os perfis do SoldierRig (hoje só o Mixamo): ossos, animações, direção de corrida, altura e camada.

func _height(n: Node3D) -> float:
	var lo := 9999.0
	var hi := -9999.0
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var b := m.global_transform * m.get_aabb()
		lo = minf(lo, b.position.y)
		hi = maxf(hi, b.end.y)
	return hi - lo

## Farda de selva: o pano camuflado, o equipamento verde-oliva, sem a tinta azul nem brilho próprio azul.
func _check_uniform(rig: SoldierRig) -> void:
	var tinted := 0
	for mi in rig.model.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		for i in m.mesh.get_surface_count():
			var mat := m.get_active_material(i) as BaseMaterial3D
			if mat == null:
				continue
			var c := mat.albedo_color
			var glow := mat.emission
			if c.b > c.r + 0.05 or (mat.emission_enabled and glow.b > glow.r + 0.05):
				tinted += 1
	check(tinted == 0, "mixamo: sem tinta nem brilho azul (%d materiais)" % tinted)
	var cloth := material_named(rig.model, "Ch15_body")
	check_jungle_camo(cloth.albedo_texture if cloth != null else null, "farda")
	var gear := material_named(rig.model, "Ch15_body1")
	check(gear != null, "mixamo: tem o material do equipamento")
	if gear != null:
		var img := gear.albedo_texture.get_image()
		if img.is_compressed():
			img.decompress()
		var mean := mean_color(img)
		check(mean.g > mean.r and mean.r > mean.b, "mixamo: equipamento verde-oliva (média %.2f %.2f %.2f)" % [mean.r, mean.g, mean.b])

func _initialize() -> void:
	await process_frame
	for prof in SoldierRig.PROFILES:
		var rig := SoldierRig.new()
		rig.profile = prof
		get_root().add_child(rig)
		await process_frame
		var missing: Array = []
		for key in SoldierRig.PROFILES[prof]["bones"]:
			if rig.skel.find_bone(rig._bone(key)) < 0:
				missing.append(rig._bone(key))
		check(missing.is_empty(), "%s: todos os ossos do perfil existem (faltando: %s)" % [prof, missing])
		for a in ["Idle_Gun", "Run", "Run_Back", "Run_Left", "Run_Right", "Death"]:
			check(rig.anim.has_animation(rig._an(a)), "%s: tem a animação %s" % [prof, a])
		# direção de corrida em relação à mira
		rig.state = "aim"
		rig.move_speed = 5.0
		rig.move_local = Vector2(0, -1)
		rig.update_rig(0.05)
		check(rig._cur_anim == rig._an("Run_Back"), "%s: andar para trás toca Run_Back" % prof)
		rig.move_local = Vector2(-1, 0)
		rig.update_rig(0.05)
		check(rig._cur_anim == rig._an("Run_Left"), "%s: andar para a esquerda toca Run_Left" % prof)
		rig.move_local = Vector2(1, 0)
		rig.update_rig(0.05)
		check(rig._cur_anim == rig._an("Run_Right"), "%s: andar para a direita toca Run_Right" % prof)
		rig.move_local = Vector2(0, 1)
		rig.update_rig(0.05)
		check(rig._cur_anim == rig._an("Run"), "%s: andar para frente toca Run" % prof)
		rig.move_speed = 0.0
		rig.update_rig(0.05)
		check(rig._cur_anim == rig._an("Idle_Gun"), "%s: parado toca Idle_Gun" % prof)
		rig.anim.play(rig._an("Idle_Gun"))
		rig.anim.advance(0.01)
		var h := _height(rig.skel.get_parent() as Node3D)
		check(h >= 1.7 and h <= 1.95, "%s: altura entre 1,7 e 1,95 m (%.2f)" % [prof, h])
		if prof == "mixamo":
			_check_uniform(rig)
		rig.free()
	# no jogo, o soldado fica na camada de render do jogador
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var bad := 0
	for mi in main.player.rig.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).layers != Player.PLAYER_RENDER_LAYER:
			bad += 1
	check(bad == 0, "todas as malhas do soldado na camada do jogador (%d erradas)" % bad)
	check(SoldierRig.SOLDIER_PROFILE == "mixamo" and main.player.rig.profile == "mixamo", "o jogo usa o soldado novo")
	main.queue_free()
	await process_frame
	finish()
