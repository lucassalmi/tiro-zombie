extends "res://tools/tests/test_base.gd"
## Os efeitos da Abominação: olhos vermelhos com feixe curto, sangue molhado, aura na silhueta, brasas e luz
## fraca no chão (mais fortes na investida, apagados na morte). O Rei dos Esporos não muda.
## Rodar com: --fixed-fps 60

var main: Node

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_abominacao_fx.txt" # nunca o recorde de verdade
	root.add_child(main)
	main.pending = 0
	await process_frame
	_test_look()
	await _test_fight()
	finish()

func _mesh(model: Node3D) -> MeshInstance3D:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).get_surface_override_material(0) is StandardMaterial3D:
			return n
	return null

func _test_look() -> void:
	var model := AbominacaoLook.build()
	root.add_child(model)
	var skin := _mesh(model).get_surface_override_material(0) as StandardMaterial3D
	check(skin.emission_enabled and skin.emission == Color.BLACK and skin.emission_texture != null, "os olhos brilham pela máscara")
	var mask := skin.emission_texture.get_image()
	mask.decompress()
	var lit := 0
	for y in range(0, mask.get_height(), 2):
		for x in range(0, mask.get_width(), 2):
			if mask.get_pixel(x, y).r > 0.3:
				lit += 1
	check(lit > 5 and lit < 200, "a máscara acende só os olhos (%d pontos)" % lit)
	check(skin.roughness_texture != null, "o sangue é molhado: rugosidade por textura")
	if skin.roughness_texture != null:
		var rough := skin.roughness_texture.get_image()
		var wet := 0
		var total := 0
		for y in range(0, rough.get_height(), 4):
			for x in range(0, rough.get_width(), 4):
				total += 1
				if rough.get_pixel(x, y).r < 0.5:
					wet += 1
		var share := float(wet) / total
		check(share > 0.02 and share < 0.5, "molhado só onde há sangue (%.2f da pele)" % share)
	check(skin.next_pass is ShaderMaterial and (skin.next_pass as ShaderMaterial).shader.code.contains("instance uniform float aura"), "aura na silhueta, com força por chefe")
	var beam := model.find_children(ZombieEyeBeam.NODE_NAME + "*", "", true, false)
	check(not beam.is_empty() and (beam[0] as Node3D).visible, "feixe vermelho aceso")
	var rei := ReiLook.build()
	root.add_child(rei)
	var rei_skin := _mesh(rei).get_surface_override_material(0) as StandardMaterial3D
	check(rei_skin.next_pass == null and rei_skin.roughness_texture == null, "o Rei dos Esporos não muda")
	model.queue_free()
	rei.queue_free()

func _test_fight() -> void:
	var boss := Abominacao.new()
	boss.setup(main, main.player)
	boss.position = Vector3(0, 0, -8)
	main.world.add_child(boss)
	var fx := boss.aura
	check(not fx.embers.visible and not fx.embers.emitting and not fx.light.visible, "enquanto sai do chão não há brasa nem luz")
	boss.start_walking()
	check(fx.embers.visible and fx.embers.emitting and fx.light.visible and not fx.light.shadow_enabled, "andando: brasas e luz sem sombra")
	var walking := fx.strength
	var ratio := fx.embers.amount_ratio
	boss._set_state("warn")
	check(fx.strength > walking and fx.embers.amount_ratio > ratio, "no aviso tudo aumenta")
	boss._set_state("charge")
	check(fx.strength > walking, "na investida também")
	check(float(_mesh(boss.model).get_instance_shader_parameter("aura")) == fx.strength, "a aura da pele acompanha")
	boss._set_state("walk")
	check(is_equal_approx(fx.strength, walking), "e volta ao normal")
	boss._die(Vector3.FORWARD)
	check(not fx.embers.emitting and not fx.light.visible and float(_mesh(boss.model).get_instance_shader_parameter("aura")) == 0.0, "morto: apaga tudo")
	var beam := boss.model.find_children(ZombieEyeBeam.NODE_NAME + "*", "", true, false)
	check(not (beam[0] as Node3D).visible, "o feixe também")
	await process_frame
	boss.queue_free()
