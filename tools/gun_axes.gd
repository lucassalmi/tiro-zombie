extends SceneTree
# Mede uma arma já ajustada (com o "fix" de SoldierRig.GUNS aplicado): o cano fica em +X,
# a empunhadura deve ficar no zero e a boca na ponta. Serve para acertar fix_rot, fix_pos e muzzle_y.
# Uso: godot --headless --path . -s res://tools/gun_axes.gd -- uzi rifle shotgun sniper
# Em cada fatia ao longo de X mostra a largura (Z) e a altura (Y) dos vértices:
# o cano é a fatia fina e comprida, a empunhadura/pente é onde o Y desce mais.

const SLICES := 18

func _initialize() -> void:
	for gun in OS.get_cmdline_user_args():
		if not SoldierRig.GUNS.has(gun):
			printerr("arma desconhecida: " + gun)
			continue
		var info: Dictionary = SoldierRig.GUNS[gun]
		var model := SoldierRig._load_gun(info)
		model.transform = Transform3D(Basis.from_euler(info["fix_rot"] * (PI / 180.0)), info["fix_pos"])
		var holder := Node3D.new()
		holder.add_child(model)
		get_root().add_child(holder)
		await process_frame
		var box := SoldierRig._local_aabb(model)
		box = model.transform * box
		var scale: float = info["length"] / box.size.x
		print("== %s  comprimento %.2f m  escala %.4f" % [gun, info["length"], scale])
		print("   caixa x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f (unidades do modelo)" % [
			box.position.x, box.end.x, box.position.y, box.end.y, box.position.z, box.end.z])
		print("   empunhadura (x=0) a %.3f m da boca; boca do cano em y=%.2f" % [box.end.x * scale, info["muzzle_y"]])
		_profile(holder, box)
		holder.free()
	quit()

func _profile(root: Node3D, box: AABB) -> void:
	var lo := box.position.x
	var step: float = maxf(box.size.x / SLICES, 0.0001)
	var min_y := PackedFloat32Array()
	var max_y := PackedFloat32Array()
	var min_z := PackedFloat32Array()
	var max_z := PackedFloat32Array()
	var count := PackedInt32Array()
	for i in SLICES:
		min_y.append(1e9)
		max_y.append(-1e9)
		min_z.append(1e9)
		max_z.append(-1e9)
		count.append(0)
	var meshes := root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		meshes.append(root)
	for mi in meshes:
		var m := mi as MeshInstance3D
		var xf: Transform3D = root.global_transform.affine_inverse() * m.global_transform
		for s in m.mesh.get_surface_count():
			for v in (m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				var p: Vector3 = xf * v
				var i := clampi(int((p.x - lo) / step), 0, SLICES - 1)
				count[i] += 1
				min_y[i] = minf(min_y[i], p.y)
				max_y[i] = maxf(max_y[i], p.y)
				min_z[i] = minf(min_z[i], p.z)
				max_z[i] = maxf(max_z[i], p.z)
	for i in SLICES:
		if count[i] == 0:
			continue
		print("   x %6.2f..%6.2f  y %6.2f..%6.2f  z %6.2f..%6.2f  verts=%d" % [
			lo + i * step, lo + (i + 1) * step, min_y[i], max_y[i], min_z[i], max_z[i], count[i]])
