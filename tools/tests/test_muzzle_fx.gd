extends "res://tools/tests/test_base.gd"
## Clarão do cano com formato por tipo de arma, alinhado ao cano, e a fumacinha que só sai depois que a rajada para.
## Rodar com: --fixed-fps 60

var fx: Fx

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _flashes() -> Array:
	return fx.get_children().filter(func(c: Node) -> bool: return c is MeshInstance3D and c.visible and c.has_meta("muzzle"))

func _at(pos: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), pos)

func _initialize() -> void:
	await process_frame
	seed(5)
	_check_shapes()
	fx = Fx.new()
	root.add_child(fx)
	await _frames(60)
	check(_flashes().is_empty() and not fx.smoke.visible, "depois do ensaio, nada à vista")
	await _check_flash()
	await _check_smoke()
	await _check_follows_muzzle()
	await _check_muzzle_leaves()
	fx.queue_free()
	await process_frame
	await _check_game()
	finish()

## A arma sai de cena antes de a fumaça sair (o atirador é tirado no fim do resgate): fica o ponto do tiro.
func _check_muzzle_leaves() -> void:
	var tip := Node3D.new()
	root.add_child(tip)
	tip.position = Vector3(4, 1, 4)
	fx.muzzle_flash(_at(tip.position), "rifle", tip)
	root.remove_child(tip)
	await _frames(30)
	check(fx.smoke.last_origin.distance_to(Vector3(4, 1, 4)) < 0.1, "a fumaça sai do ponto do tiro (%s)" % fx.smoke.last_origin)
	tip.free()

func _check_shapes() -> void:
	var size := {}
	for kind: String in ["pistol", "rifle", "shotgun"]:
		size[kind] = MuzzleShapes.build(kind).get_aabb().size
	check(size["rifle"].z > size["rifle"].x * 2.0, "fuzil: cone comprido e estreito (%s)" % size["rifle"])
	check(size["shotgun"].x > size["shotgun"].z, "escopeta: leque mais largo que comprido (%s)" % size["shotgun"])
	check(size["shotgun"].x > size["rifle"].x, "o leque é mais largo que o cone")
	check(maxf(size["pistol"].x, size["pistol"].z) < size["rifle"].z, "pistola: estrela pequena (%s)" % size["pistol"])

func _check_flash() -> void:
	for kind: String in ["pistol", "rifle", "shotgun"]:
		fx.muzzle_flash(_at(Vector3(1, 1.3, 2), 1.2), kind)
		var on := _flashes()
		check(on.size() == 1 and on[0].get_meta("muzzle") == kind, "%s: aparece o clarão dele" % kind)
		if on.size() == 1:
			var node: Node3D = on[0]
			check(node.position.is_equal_approx(Vector3(1, 1.3, 2)), "%s: na boca do cano" % kind)
			check((-node.basis.z).normalized().dot(-_at(Vector3.ZERO, 1.2).basis.z) > 0.99, "%s: apontado para onde o cano aponta" % kind)
		await _frames(5)
		check(_flashes().is_empty(), "%s: dura um ou dois quadros" % kind)
	await _frames(120)

func _check_smoke() -> void:
	var born: int = fx.smoke.wisps_born
	for i in 10: # rajada de 1 s
		fx.muzzle_flash(_at(Vector3(0, 1.3, 0)), "rifle")
		await _frames(6)
	check(fx.smoke.wisps_born == born, "atirando sem parar não sai fumaça")
	await _frames(int(GunSmoke.QUIET_TIME * 60.0) + 2)
	var n: int = fx.smoke.wisps_born - born
	check(n >= 3 and n <= 5 and fx.smoke.visible, "a rajada parou: saem de 3 a 5 fiapos (%d)" % n)
	await _frames(30)
	check(fx.smoke.wisps_born - born == n, "uma vez só")
	await _frames(int(GunSmoke.LIFE * 60.0) + 30)
	check(not fx.smoke.visible, "e somem")
	var count := fx.find_children("*", "", true, false).size()
	for i in 60:
		fx.muzzle_flash(_at(Vector3(0, 1.3, 0)), "pistol")
		await _frames(20)
	check(fx.find_children("*", "", true, false).size() == count, "60 fumacinhas não criam nós")
	await _frames(120)

## Com o nó da boca, a fumaça sai de onde ele estiver quando ela começa.
func _check_follows_muzzle() -> void:
	var muzzle := Node3D.new()
	root.add_child(muzzle)
	muzzle.global_position = Vector3(0, 1.3, 0)
	fx.muzzle_flash(muzzle.global_transform, "rifle", muzzle)
	muzzle.global_position = Vector3(4, 1.3, 0)
	await _frames(int(GunSmoke.QUIET_TIME * 60.0) + 2)
	check(fx.smoke.last_origin.distance_to(Vector3(4, 1.3, 0)) < 0.05, "a fumaça sai do cano de agora (%s)" % fx.smoke.last_origin)
	muzzle.queue_free()
	await _frames(120)

## No jogo, cada arma usa o clarão do seu tipo.
func _check_game() -> void:
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(40)
	main.pending = 0
	fx = main.fx
	var p: Player = main.player
	main.auto_aim = Vector3(0, 1.35, -12)
	for id: String in ["pistol", "rifle", "shotgun"]:
		if id == "pistol":
			p._switch("pistol")
		else:
			p.give_primary(id)
		await _frames(20)
		p._shoot()
		var on := _flashes()
		check(on.size() == 1 and on[0].get_meta("muzzle") == Weapons.TABLE[id]["kind"], "%s no jogo: clarão de %s" % [id, Weapons.TABLE[id]["kind"]])
		await _frames(10)
	main.queue_free()
	await process_frame
