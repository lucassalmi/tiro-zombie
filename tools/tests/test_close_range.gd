extends "res://tools/tests/test_base.gd"
## Casos de curta distância: traço do tiro nunca anda para trás; zumbi olha para onde anda (e para o alvo quando perto).

func _initialize() -> void:
	await process_frame
	var dir := Vector3(0, 0, -1)
	var muzzle := Vector3(0, 1.35, -1.06) # cano do rifle, 1,06 m à frente do soldado

	# alvo longe: o traço sai do cano
	var far_end := Vector3(0, 1.35, -20)
	check(Tracer.safe_start(muzzle, far_end, dir) == muzzle, "alvo longe: traço sai do cano")
	# alvo mais perto que o cano (zumbi colado, encostado em parede): nada de traço para trás
	var near_end := Vector3(0, 1.35, -0.6)
	var s := Tracer.safe_start(muzzle, near_end, dir)
	check((near_end - s).dot(dir) > 0.0, "alvo atrás do cano: traço aponta para frente (%.2f)" % (near_end - s).dot(dir))
	check((near_end - s).length() <= Tracer.CLOSE_STREAK + 0.001, "alvo atrás do cano: risco curto (%.2f m)" % (near_end - s).length())
	# alvo logo à frente do cano, mas curto demais
	var tiny_end := muzzle + dir * 0.05
	s = Tracer.safe_start(muzzle, tiny_end, dir)
	check((tiny_end - s).dot(dir) > 0.0, "alvo a 5 cm do cano: traço ainda aponta para frente")

	# zumbi: olhar
	var to_target := Vector3(0, 0, -10)
	var move := Vector3(1, 0, 0) # contornando: anda de lado
	check(Zombie.look_direction(to_target, move, 10.0, 1.7) == move, "longe e contornando: olha para onde anda")
	check(Zombie.look_direction(to_target, to_target.normalized(), 10.0, 1.7) == to_target.normalized(), "campo aberto: olha para onde anda (= para o soldado)")
	check(Zombie.look_direction(Vector3(0, 0, -1), move, 1.0, 1.7) == Vector3(0, 0, -1), "perto (ataque): olha para o soldado")
	check(Zombie.look_direction(to_target, Vector3.ZERO, 10.0, 1.7) == to_target, "sem movimento: olha para o soldado")
	finish()
