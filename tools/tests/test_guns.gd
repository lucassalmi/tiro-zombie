extends "res://tools/tests/test_base.gd"
## Testa as 7 armas na mão do soldado: tamanho, boca do cano, pontos das mãos, coronha no ombro e layer.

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

# medidos com o código de antes das 7 armas: nada muda na M4 e na pistola
const M4_LEFT := Vector3(-0.02, -0.05, -0.335165)
const PISTOL_LEFT := Vector3(-0.05, -0.06, 0.05)
const M4_STOCK_Z := -0.0045 # ponta de trás da M4 (espaço do rig), mirando: a coronha no ombro
const MAG_POINTS := ["left", "mag", "bolt"]
const SHOTGUN_POINTS := ["left", "port"]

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
		check(rig.l_target.position.is_equal_approx(hands.get("left", Vector3.INF)), "%s: mão esquerda no ponto da arma" % k)
		if k != "rifle" and k != "pistol": # as duas de antes ficam como estavam
			check(b.has_point(rig.r_target.position), "%s: a mão direita segura o cabo" % k)
		check(rig.hand_point("left").is_equal_approx(rig.gun_pivot.transform * hands.get("left", Vector3.ZERO)), "%s: hand_point no espaço do soldado" % k)
		if w["hold"] == "rifle" and k != "shotgun_combat":
			var stock_z: float = (rig.gun_pivot.transform * Vector3(0, 0, b.end.z)).z
			check(absf(stock_z - M4_STOCK_Z) <= 0.06, "%s: coronha no ombro (z=%.3f, M4 %.3f)" % [k, stock_z, M4_STOCK_Z])
	check(Vector3(Weapons.TABLE["rifle"]["hands"].get("left", Vector3.ZERO)).distance_to(M4_LEFT) <= 0.001, "M4: mão esquerda como antes")
	check(Vector3(Weapons.TABLE["pistol"]["hands"].get("left", Vector3.ZERO)).distance_to(PISTOL_LEFT) <= 0.001, "pistola: mão esquerda como antes")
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
