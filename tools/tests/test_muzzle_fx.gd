extends "res://tools/tests/test_base.gd"
## Clarão do cano com formato por tipo de arma, alinhado ao cano, e a fumaça que só começa a sair depois que a rajada
## para (o resto dela é de test_gun_smoke.gd).
## Rodar com: --fixed-fps 60

var fx: Fx

## Mede depois do `_process` de todo mundo (o `await process_frame` volta antes dele).
class Probe extends Node:
	var measure := Callable()
	func _init() -> void:
		process_priority = 1000
	func _process(_delta: float) -> void:
		if measure.is_valid():
			var m := measure
			measure = Callable()
			m.call_deferred.call_deferred() # no fim do quadro: o clarão só vai para a boca depois de tudo se mexer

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
	await _check_flash_follows()
	fx.queue_free()
	await process_frame
	await _check_game()
	finish()

## Clarão e luz andam com a boca enquanto acesos; o giro continua o do tiro.
func _check_flash_follows() -> void:
	var tip := Node3D.new()
	root.add_child(tip)
	tip.position = Vector3(2, 1.3, 2)
	await _frames(10)
	fx.muzzle_flash(_at(tip.position, 1.2), "rifle", tip)
	var flash: Node3D = _flashes()[0]
	var light: OmniLight3D = fx._pools["light_muzzle"].filter(func(k: Fx.Kept) -> bool: return k.left > 0.0)[0].node
	var basis := flash.basis
	tip.position = Vector3(2.3, 1.35, 1.8)
	await _frames(1)
	check(flash.visible and flash.global_position.distance_to(tip.position) < 0.01, "o clarão segue a boca (%.2f m)" % flash.global_position.distance_to(tip.position))
	check(light.visible and light.global_position.distance_to(tip.position) < 0.01, "a luz segue a boca (%.2f m)" % light.global_position.distance_to(tip.position))
	check(flash.basis.is_equal_approx(basis), "o giro continua o do tiro")
	await _frames(10)
	# a boca sai da árvore, e depois é liberada, com o clarão aceso: ele fica onde está
	for release in [false, true]:
		tip.position = Vector3(3, 1.3, 3)
		fx.muzzle_flash(_at(tip.position), "rifle", tip)
		flash = _flashes()[0]
		if release:
			tip.free()
		else:
			root.remove_child(tip)
		await _frames(1)
		check(flash.visible and flash.position.is_equal_approx(Vector3(3, 1.3, 3)), "boca %s: o clarão fica onde estava" % ("liberada" if release else "fora da árvore"))
		if not release:
			root.add_child(tip)
		await _frames(10)
	# reaproveitado sem boca, não segue a antiga
	var other := Node3D.new()
	root.add_child(other)
	fx.muzzle_flash(_at(Vector3.ZERO), "rifle", other)
	await _frames(10)
	fx.muzzle_flash(_at(Vector3(1, 1, 1)), "rifle")
	other.position = Vector3(5, 5, 5)
	await _frames(1)
	check(_flashes()[0].position.is_equal_approx(Vector3(1, 1, 1)), "clarão reaproveitado sem boca fica no ponto do tiro")
	other.free()
	await _frames(120)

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
	# somado por cima da cena: com a neblina a chapa inteira virava um quadrado cinza
	var code: String = load("res://scripts/fx/muzzle_flash.gdshader").code
	var mode := code.get_slice("render_mode", 1).get_slice(";", 0)
	check(mode.contains("fog_disabled"), "o clarão não recebe a neblina do cenário (render_mode:%s)" % mode)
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
	var born: int = fx.smoke.strands_born
	for i in 10: # rajada de 1 s
		fx.muzzle_flash(_at(Vector3(0, 1.3, 0)), "rifle")
		await _frames(6)
	check(fx.smoke.strands_born == born, "atirando sem parar não sai fumaça")
	await _frames(int(GunSmoke.QUIET_TIME * 60.0) + 2)
	check(fx.smoke.strands_born - born == 1 and fx.smoke.visible, "a rajada parou: sai um fio (%d)" % (fx.smoke.strands_born - born))
	await _frames(30)
	check(fx.smoke.strands_born - born == 1, "um fio só")
	await _frames(int((GunSmoke.KINDS["rifle"]["time"].y + GunSmoke.LIFE) * 60.0) + 30)
	check(not fx.smoke.visible, "e somem")
	var count := fx.find_children("*", "", true, false).size()
	for i in 60:
		fx.muzzle_flash(_at(Vector3(0, 1.3, 0)), "pistol")
		await _frames(20)
	check(fx.find_children("*", "", true, false).size() == count, "60 fumacinhas não criam nós")
	await _frames(120)

## Com o nó da boca, a fumaça sai de onde ele estiver quando ela começa.
func _check_follows_muzzle() -> void:
	var gun := Node3D.new()
	root.add_child(gun)
	gun.global_position = Vector3(0, 1.3, 0)
	var muzzle := Node3D.new() # a boca, presa na arma
	gun.add_child(muzzle)
	fx.muzzle_flash(muzzle.global_transform, "rifle", muzzle)
	gun.global_position = Vector3(1, 1.3, 0)
	await _frames(int(GunSmoke.QUIET_TIME * 60.0) + 2)
	check(fx.smoke.last_origin.distance_to(Vector3(1, 1.3, 0)) < 0.05, "a fumaça sai do cano de agora (%s)" % fx.smoke.last_origin)
	gun.queue_free()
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
	await _check_walking(main, p)
	main.queue_free()
	await process_frame

## Atirando andando: o clarão fica na boca da arma e aponta para onde a bala vai.
func _check_walking(main: Node, p: Player) -> void:
	var probe := Probe.new()
	root.add_child(probe)
	Input.action_press("move_right")
	for id: String in ["rifle", "shotgun"]:
		p.give_primary(id)
		p.global_position = Vector3.ZERO
		await _frames(30)
		check(p.velocity.length() > 3.0, "%s: está andando" % id)
		for t: Tracer in fx._tracers:
			t._active = false
		p._shoot()
		var flash: Node3D = _flashes()[0]
		var t: Tracer = fx._tracers.filter(func(o: Tracer) -> bool: return o.is_active())[0]
		if id == "rifle":
			var deg := rad_to_deg((-flash.basis.z).normalized().angle_to(t._dir))
			check(deg < 1.0, "fuzil: o clarão segue a linha da bala (%.1f°)" % deg)
		var seen := [0.0, 0]
		for i in 2:
			probe.measure = func() -> void:
				if flash.visible:
					seen[0] = maxf(seen[0], flash.global_position.distance_to(p.rig.muzzle.global_position))
					seen[1] += 1
			await _frames(1)
		await _frames(1)
		check(seen[1] >= 1 and seen[0] < 0.03, "%s andando: o clarão fica na boca (%.1f cm em %d quadros)" % [id, seen[0] * 100.0, seen[1]])
		await _frames(30)
	Input.action_release("move_right")
	probe.free()
