extends "res://tools/tests/test_base.gd"
## Testa as armas (uzi, M4, calibre 12 e sniper): caminho, tamanho, boca do cano, pedaços soltos,
## mão de apoio, layer da lanterna e troca de arma.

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
	check(SoldierRig.GUNS.size() == Player.WEAPON_ORDER.size() - 1, "uma arma para cada espaço da roda, fora a granada")
	for k in SoldierRig.GUNS:
		check(Player.WEAPONS.has(k), "%s: a arma existe em Player.WEAPONS" % k)
		var length: float = SoldierRig.GUNS[k]["length"]
		check(String(SoldierRig.GUNS[k]["path"]).begins_with("res://assets/models/guns/"), "%s: arquivo em assets/models/guns/" % k)
		rig.set_weapon(k)
		var b := _box(rig, k)
		check(absf(b.size.z - length) <= 0.02, "%s: comprimento %.3f m (esperado %.2f ± 0,02)" % [k, b.size.z, length])
		var front := b.position.z # frente = -Z
		check(absf(rig.muzzle.position.z - front) <= 0.03, "%s: boca do cano a %.3f da frente (±3 cm)" % [k, rig.muzzle.position.z - front])
		check(rig.muzzle.position.y >= b.position.y + b.size.y * 0.3 and rig.muzzle.position.y <= b.end.y,
			"%s: boca do cano na altura do cano (y=%.3f, arma de %.3f a %.3f)" % [k, rig.muzzle.position.y, b.position.y, b.end.y])
		# o pente/munição solto que veio no modelo do Sketchfab não pode aparecer no jogo
		for loose_name in SoldierRig.GUNS[k].get("hide", []):
			check(rig.gun_models[k]["node"].find_children(loose_name, "Node3D", true, false).is_empty(),
				"%s: o pedaço solto '%s' saiu do modelo" % [k, loose_name])
		# a mão esquerda apoia à frente da empunhadura, dentro da arma
		check(rig.l_target.position.z < 0.0 and rig.l_target.position.z >= front,
			"%s: mão esquerda apoiando no cano (z=%.3f, boca em %.3f)" % [k, rig.l_target.position.z, front])
	rig.set_weapon("uzi")
	check(rig.gun_models["uzi"]["node"].visible and not rig.gun_models["rifle"]["node"].visible, "uzi ligada: só ela aparece")
	rig.set_weapon("sniper")
	check(rig.gun_models["sniper"]["node"].visible and not rig.gun_models["uzi"]["node"].visible, "sniper ligada: só ela aparece")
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
