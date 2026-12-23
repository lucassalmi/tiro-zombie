extends "res://tools/tests/test_base.gd"
## O caminhão militar (Vehicle_Truck_Armored do kit) com a lataria no camuflado de selva: pneus, vidros e grades sem
## camuflado, faróis e lanternas apagados, e o mesmo tamanho e origem do original.

const PATH := "res://assets/models/arena/caminhao_militar.glb"

func _initialize() -> void:
	await process_frame
	var scene: PackedScene = load(PATH) if ResourceLoader.exists(PATH) else null
	check(scene != null, "o caminhão carrega")
	if scene == null:
		finish()
		return
	var truck := scene.instantiate() as Node3D
	get_root().add_child(truck)
	var paint := material_named(truck, "CamoSelva")
	check_jungle_camo(paint.albedo_texture if paint != null else null, "caminhão")
	var atlas := material_named(truck, "Atlas")
	check(atlas != null, "o resto do caminhão continua com as cores do kit")
	var front := material_named(truck, "FarolApagado")
	var rear := material_named(truck, "LanternaTraseira")
	check(front != null and not front.emission_enabled and front.albedo_color.get_luminance() < 0.5, "faróis apagados")
	check(rear != null and not rear.emission_enabled and rear.albedo_color.r > 2.0 * maxf(rear.albedo_color.g, rear.albedo_color.b), "lanternas vermelhas e apagadas")
	var box := AABB()
	var wheels := 0
	for node in truck.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var b: AABB = (truck.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
		if String(mi.name).contains("Wheel"):
			wheels += 1
			for s in mi.mesh.get_surface_count():
				check(mi.get_active_material(s).resource_name != "CamoSelva", "pneu sem camuflado (%s)" % mi.name)
	check(wheels == 3, "as três peças de rodas do original (%d)" % wheels)
	check(box.position.is_equal_approx(Vector3(-1.49, 0.0, -3.06)) or box.position.distance_to(Vector3(-1.49, 0.0, -3.06)) < 0.05, "origem no chão, como no original (%s)" % box.position)
	check(box.size.distance_to(Vector3(2.98, 2.9, 5.58)) < 0.1, "o tamanho do original (%s)" % box.size)
	_check_plow(truck)
	truck.free()
	finish()

## A pá de aço da frente (a chapa inclinada com rebites e a lâmina curva com nervuras; a frente do caminhão é o +z) é
## toda preta, de aço pintado fosco: sem camuflado e sem remendo laranja, com brilho bastante para as nervuras aparecerem.
func _check_plow(truck: Node3D) -> void:
	var steel := material_named(truck, "PaPreta")
	check(steel != null, "a pá tem o aço preto")
	if steel == null:
		return
	var c := steel.albedo_color
	check(steel.albedo_texture == null and not steel.emission_enabled, "pá: cor lisa, sem textura nem brilho próprio")
	check(c.get_luminance() > 0.05 and c.get_luminance() < 0.18 and c.r <= c.b and c.b - c.r < 0.09,
		"pá: preta, mas não um buraco, e sem puxar para o marrom no sol (cor %s)" % c)
	check(steel.roughness >= 0.35 and steel.roughness <= 0.7, "pá: fosca com um resto de brilho (%.2f)" % steel.roughness)
	# tudo o que há na frente, abaixo do para-brisa e além dos faróis, é da pá ou grade preta do kit
	var others := 0
	var plow := 0
	for node in truck.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		var to_truck := truck.global_transform.affine_inverse() * mi.global_transform
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s).resource_name
			var arrays := mi.mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for i in range(0, index.size(), 3):
				var p := to_truck * ((verts[index[i]] + verts[index[i + 1]] + verts[index[i + 2]]) / 3.0)
				if p.z > 2.2 and p.y < 1.4:
					plow += int(mat == "PaPreta")
					others += int(mat == "CamoSelva")
	check(plow > 300, "pá: a frente é de aço preto (%d triângulos)" % plow)
	check(others == 0, "pá: nada de camuflado nela (%d triângulos)" % others)
