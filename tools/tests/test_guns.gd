extends "res://tools/tests/test_base.gd"
## Testa as armas novas (Ultimate Gun Pack): caminho, tamanho, boca do cano, layer da lanterna e troca de arma.

func _meshes(n: Node) -> Array:
	return n.find_children("*", "MeshInstance3D", true, false)

## Caixa da arma no espaço do gun_pivot.
func _box(rig: SoldierRig, k: String) -> AABB:
	var holder: Node3D = rig.gun_models[k]["node"]
	var box := AABB()
	var first := true
	for mi in _meshes(holder):
		var m := mi as MeshInstance3D
		var t: Transform3D = rig.gun_pivot.global_transform.affine_inverse() * m.global_transform
		var b: AABB = t * m.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

func _initialize() -> void:
	await process_frame
	var rig := SoldierRig.new()
	get_root().add_child(rig)
	await process_frame
	var lengths := {"pistol": 0.30, "rifle": 1.0}
	for k in lengths:
		check(String(SoldierRig.GUNS[k]["path"]).begins_with("res://assets/models/guns/"), "%s: arquivo em assets/models/guns/" % k)
		rig.set_weapon(k)
		var b := _box(rig, k)
		check(absf(b.size.z - lengths[k]) <= 0.02, "%s: comprimento %.3f m (esperado %.2f ± 0,02)" % [k, b.size.z, lengths[k]])
		var front := b.position.z # frente = -Z
		check(absf(rig.muzzle.position.z - front) <= 0.03, "%s: boca do cano a %.3f da frente (±3 cm)" % [k, rig.muzzle.position.z - front])
		check(rig.muzzle.position.y >= b.position.y + b.size.y * 0.35 and rig.muzzle.position.y <= b.end.y,
			"%s: boca do cano na altura do cano (y=%.3f, arma de %.3f a %.3f)" % [k, rig.muzzle.position.y, b.position.y, b.end.y])
	rig.set_weapon("pistol")
	check(rig.gun_models["pistol"]["node"].visible and not rig.gun_models["rifle"]["node"].visible, "pistola ligada: só ela aparece")
	rig.set_weapon("rifle")
	check(rig.gun_models["rifle"]["node"].visible and not rig.gun_models["pistol"]["node"].visible, "M4 ligada: só ela aparece")
	rig.free()

	# no jogo, as armas ficam na layer do soldado (sem sombra na lanterna)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	var bad := 0
	var total := 0
	for k in main.player.rig.gun_models:
		for mi in _meshes(main.player.rig.gun_models[k]["node"]):
			total += 1
			if (mi as MeshInstance3D).layers != Player.PLAYER_RENDER_LAYER:
				bad += 1
	check(total > 0 and bad == 0, "malhas das armas na layer do soldado (%d de %d erradas)" % [bad, total])
	main.queue_free()
	await process_frame
	finish()
