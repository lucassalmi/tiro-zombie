extends SceneTree
# Mostra tamanho e eixos de uma arma (AABB em metros). Uso: -s res://tools/gun_inspect.gd -- res://assets/models/guns/rifle.fbx
func _initialize() -> void:
	var g := (load(OS.get_cmdline_user_args()[0]) as PackedScene).instantiate() as Node3D
	root.add_child(g)
	await process_frame
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		print(m.name, " ", m.global_transform * m.get_aabb(), " layers=", m.layers)
		# altura (y) e lado (z) dos vértices mais à frente (boca do cano)
		var maxx := -1e9
		var verts := PackedVector3Array()
		for si in m.mesh.get_surface_count():
			for v in (m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX] as PackedVector3Array): verts.append(m.global_transform * v)
		for v in verts:
			maxx = maxf(maxx, v.x)
		var ys := []
		var zs := []
		for v in verts:
			if v.x > maxx - 0.02:
				ys.append(v.y)
				zs.append(v.z)
		print("boca x=", maxx, " y de ", ys.min(), " a ", ys.max(), " z de ", zs.min(), " a ", zs.max())
	quit()
