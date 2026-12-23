extends "res://tools/tests/test_base.gd"
## O sangue seco no muro: pouco, irregular, só no topo e na face de dentro, fora das bocas de túnel, uma chamada de
## desenho, sem sombra, sem colisão e sem clarear nada.

func _initialize() -> void:
	await process_frame
	var half := ArenaLayout.HALF_SIZE
	var h := ArenaLayout.WALL_HEIGHT

	check(WallBlood.SPOTS.size() == 4, "manchas nos quatro muros")
	for side in WallBlood.SPOTS.size():
		var spots: Array = WallBlood.SPOTS[side]
		var inward := WallBlood.INWARD[side]
		var right := Vector3.UP.cross(inward)
		check(spots.size() >= 6 and spots.size() <= 12, "muro %d: um pouco (%d manchas em 56 m)" % [side, spots.size()])
		var gaps: Array[float] = []
		for i in spots.size():
			var at: float = spots[i][0]
			var reach: float = WallBlood.CELL_WIDTH * spots[i][2] / 2.0
			check(absf(at) + reach <= half, "muro %d, mancha %d: antes do canto" % [side, i])
			for t: Dictionary in ArenaLayout.TUNNELS:
				var p: Vector3 = t["pos"]
				if (p + inward * half).length() < half and absf(p.dot(inward) + half) < 0.1:
					check(absf(at - p.dot(right)) >= reach + ArenaLayout.TUNNEL_WIDTH / 2.0, "muro %d, mancha %d: fora da boca do túnel" % [side, i])
			var near := spots.filter(func(s: Array) -> bool: return float(s[0]) >= at and float(s[0]) < at + 25.0).size()
			check(near <= 6, "muro %d: no máximo 6 manchas em 25 m (%d a partir de %.1f)" % [side, near, at])
			if i > 0:
				gaps.append(at - float(spots[i - 1][0]))
				check(spots[i][1] != spots[i - 1][1], "muro %d, mancha %d: diferente da vizinha" % [side, i])
		check(gaps.min() >= 2.2, "muro %d: espaço limpo entre elas (%.1f m)" % [side, gaps.min()])
		check(gaps.max() - gaps.min() >= 2.0, "muro %d: distâncias irregulares" % side)

	var world := Node3D.new()
	root.add_child(world)
	var arena := Arena.new()
	world.add_child(arena)
	arena.build()
	var found := arena.find_children(WallBlood.NODE_NAME, "MeshInstance3D", false, false)
	check(found.size() == 1, "uma peça só")
	var blood := found[0] as MeshInstance3D
	check(blood.mesh.get_surface_count() == 1 and blood.material_override != null, "uma chamada de desenho")
	check(blood.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra")
	check(blood.get_child_count() == 0 and arena.find_children("*", "Decal", true, false).is_empty(), "sem colisão e sem Decal")

	var wrong := 0
	var on_top := 0
	var on_face := 0
	for v: Vector3 in blood.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var out := maxf(absf(v.x), absf(v.z)) - half # quanto está para fora da face de dentro
		var top := absf(v.y - h) < 0.01 and out > -0.01 and out <= ArenaLayout.WALL_THICKNESS + 0.001
		var face := out < 0.0 and out > -0.01 and v.y > 0.1 and v.y < h + 0.01
		on_top += int(top)
		on_face += int(v.y < h - 0.2 and face)
		wrong += int(not top and not face)
	check(wrong == 0 and on_top > 0 and on_face > 0, "só no topo e na face de dentro (%d pontos fora)" % wrong)

	var code := (blood.material_override as ShaderMaterial).shader.code
	check(code.contains("blend_mul") and code.contains("unshaded"), "só escurece o concreto: a textura aparece por baixo e não acende")
	check(not code.contains("TIME"), "seco: não se mexe")

	var atlas := (blood.material_override as ShaderMaterial).get_shader_parameter("atlas") as ImageTexture
	check(atlas.get_image().has_mipmaps(), "com mipmaps, para não piscar de longe")
	world.queue_free()
	await process_frame
	finish()
