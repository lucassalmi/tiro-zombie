extends "res://tools/tests/test_base.gd"
## Testa as 7 armas na mão do soldado: tamanho, boca do cano, pontos das mãos e layer.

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

# a pegada das mãos e a coronha no ombro são conferidas no test_grip.gd
const MAG_POINTS := ["right", "left", "mag", "bolt"]
const SHOTGUN_POINTS := ["right", "left", "port"]

## Metal e plástico bem escuros; a madeira num marrom quente de madeira (não bege).
func _check_colors(rig: SoldierRig) -> void:
	var wood := 0
	var dark := 0
	for k in Weapons.TABLE:
		for mi in _meshes(rig.gun_models[k]["node"]):
			var m := mi as MeshInstance3D
			for i in m.mesh.get_surface_count():
				var orig := m.mesh.surface_get_material(i) as BaseMaterial3D
				var now := m.get_active_material(i) as BaseMaterial3D
				var label := "%s/%s" % [k, orig.resource_name]
				if orig.resource_name.contains("Wood"):
					wood += 1
					var c := now.albedo_color
					check(c.r > c.g and c.g > c.b and c.b <= c.r * 0.45, "%s: marrom de madeira (#%s)" % [label, c.to_html(false)])
					check(c.get_luminance() < orig.albedo_color.get_luminance() * 0.75, "%s: madeira mais escura que no modelo" % label)
				else:
					dark += 1
					var ratio := now.albedo_color.get_luminance() / orig.albedo_color.get_luminance()
					check(ratio <= 0.3 and ratio >= 0.15, "%s: escurecido (%.2f da cor do modelo)" % [label, ratio])
	check(wood >= 4 and dark >= 20, "achou madeira (%d) e o resto (%d)" % [wood, dark])

func _initialize() -> void:
	await process_frame
	var rig := SoldierRig.new()
	get_root().add_child(rig)
	await process_frame
	check(rig.gun_models.size() == 7, "o soldado carrega as 7 armas")
	for k in Weapons.TABLE:
		var w: Dictionary = Weapons.TABLE[k]
		check(String(w["model"]).begins_with("res://assets/models/guns/"), "%s: arquivo em assets/models/guns/" % k)
		rig.set_weapon(k)
		for i in 60:
			rig.update_rig(1.0 / 60.0)
		for other in Weapons.TABLE:
			check(rig.gun_models[other]["node"].visible == (other == k), "%s ligada: só ela aparece (%s)" % [k, other])
		var b := _box(rig, k)
		check(absf(b.size.z - w["length"]) <= 0.02, "%s: comprimento %.3f m (esperado %.2f ± 0,02)" % [k, b.size.z, w["length"]])
		var front := b.position.z # frente = -Z
		check(absf(rig.muzzle.position.z - front) <= 0.03, "%s: boca do cano a %.3f da frente (±3 cm)" % [k, rig.muzzle.position.z - front])
		check(rig.muzzle.position.y >= b.position.y + b.size.y * 0.35 and rig.muzzle.position.y <= b.end.y,
			"%s: boca do cano na altura do cano (y=%.3f, arma de %.3f a %.3f)" % [k, rig.muzzle.position.y, b.position.y, b.end.y])
		var reach := b.grow(0.06)
		var hands: Dictionary = w["hands"]
		for p in (SHOTGUN_POINTS if w["kind"] == "shotgun" else MAG_POINTS):
			check(hands.has(p) and reach.has_point(hands.get(p, Vector3.INF)), "%s: ponto da mão '%s' na arma" % [k, p])
		check(rig.hand_point("left").is_equal_approx(rig.gun_pivot.transform * hands.get("left", Vector3.ZERO)), "%s: hand_point no espaço do soldado" % k)
	_check_colors(rig)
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
