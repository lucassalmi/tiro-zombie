extends "res://tools/tests/test_base.gd"
## A mão esquerda na recarga e na bomba: vai aos pontos certos, o braço segue o alvo certo e ela nunca
## fica solta. A anatomia de cada momento é conferida no test_grip.gd.
## Rodar com: --fixed-fps 60

const NEAR := 0.03

var rig: SoldierRig

func _step(n := 40) -> void:
	for i in n:
		rig.update_rig(1.0 / 60.0)
		await process_frame

func _moment(step: String, t: float) -> void:
	rig.state = "reload"
	rig.reload_step = step
	rig.reload_t = t
	await _step()

## Meio da palma da mão da recarga, na pegada pedida (mundo).
func _palm(grip: String) -> Vector3:
	return rig.reload_hand.global_transform * (SoldierRig.GRIPS[grip]["center"] as Vector3)

func _point(name: String) -> Vector3:
	return rig.global_transform * rig.hand_point(name)

## Ponto do corpo (colete ou cinto), a partir do peito.
func _on_body(offset: Vector3) -> Vector3:
	var chest := rig.chest_local()
	return rig.global_transform * (Vector3(0, chest.y, chest.z * 0.5) + offset)

## O alvo do braço esquerdo no IK está em cima deste nó.
func _ik_follows(node: Node3D) -> bool:
	var target := rig.ik.get_node(rig.ik.get_target_node(1)) as Node3D
	return target.global_position.distance_to(node.global_position) < 0.005

func _initialize() -> void:
	await process_frame
	rig = SoldierRig.new()
	get_root().add_child(rig)
	await process_frame
	await _check_points()
	await _check_next_shell()
	await _check_target()
	await _check_pump()
	await _check_pump_part()
	await _check_return()
	await _check_bullpup_reload()
	await _check_interrupt()
	await _check_pole()
	await _check_pump_steps()
	await _check_bullpup_back()
	rig.queue_free()
	await process_frame
	finish()

func _check_points() -> void:
	rig.set_weapon("ak")
	await _moment("mag_in", 1.0)
	check(_palm("mag").distance_to(_point("mag")) <= NEAR, "AK: pente entrando, a mão está no pente (%.3f)" % _palm("mag").distance_to(_point("mag")))
	await _moment("pouch", 0.5)
	var vest := _on_body(SoldierRig.VEST)
	check(_palm("pouch").distance_to(vest) <= NEAR, "AK: a mão vai ao colete (%.3f)" % _palm("pouch").distance_to(vest))
	rig.set_weapon("shotgun")
	await _moment("shell", 0.4)
	var belt := _on_body(SoldierRig.BELT)
	check(_palm("belt").distance_to(belt) <= NEAR, "escopeta: a mão vai ao cinto (%.3f)" % _palm("belt").distance_to(belt))
	await _moment("shell", 1.0)
	check(_palm("port").distance_to(_point("port")) <= NEAR, "escopeta: o cartucho entra na janela (%.3f)" % _palm("port").distance_to(_point("port")))

## Cartuchos seguidos têm o mesmo passo: o seguinte começa de onde a mão está (na janela), sem pular.
func _check_next_shell() -> void:
	rig.set_weapon("shotgun")
	await _moment("shell", 1.0)
	rig.reload_t = 0.02
	await _step(1)
	check(_palm("belt").distance_to(_point("port")) <= 0.06, "o cartucho seguinte começa na janela (%.3f)" % _palm("belt").distance_to(_point("port")))

func _check_target() -> void:
	rig.set_weapon("ak")
	await _moment("pouch", 0.5)
	check(_ik_follows(rig.reload_hand), "recarregando, o braço segue a mão da recarga")
	rig.reload_step = ""
	rig.state = "aim"
	await _step()
	check(_ik_follows(rig.l_target), "mirando, o braço volta para a arma")
	await _moment("mag_in", 0.5)
	rig.state = "throw"
	rig.throw_progress = 0.3
	await _step()
	check(_ik_follows(rig.grenade_hand), "arremessando no meio da recarga, o braço vai para a granada")
	rig.throw_progress = 0.0
	rig.reload_step = ""
	rig.state = "aim"
	await _step()

func _check_pump() -> void:
	rig.set_weapon("shotgun")
	rig.state = "aim"
	rig.pump = 0.0
	await _step()
	var rest := rig.l_target.position
	rig.pump = 0.5
	await _step()
	check(absf(rig.l_target.position.distance_to(rest) - 0.09) <= 0.01, "a mão puxa a bomba 9 cm (%.3f)" % rig.l_target.position.distance_to(rest))
	rig.pump = 0.0
	await _step()
	check(rig.l_target.position.distance_to(rest) <= 0.001, "e volta")

## Onde a peça da bomba está, no espaço da arma.
func _pump_part(k: String) -> Vector3:
	var part: MeshInstance3D = rig.gun_models[k]["pump"]
	var faces := part.mesh.get_faces() # a caixa da malha conta vértices que a peça não usa
	var box := AABB(faces[0], Vector3.ZERO)
	for v in faces:
		box = box.expand(v)
	return rig.gun_pivot.global_transform.affine_inverse() * (part.global_transform * box.get_center())

func _faces(k: String) -> int:
	var n := 0
	for mi in rig.gun_models[k]["node"].find_children("*", "MeshInstance3D", true, false):
		n += (mi as MeshInstance3D).mesh.get_faces().size() / 3
	return n

## A peça da bomba do modelo se mexe junto com a mão: depois do tiro e no fim da recarga vazia.
func _check_pump_part() -> void:
	for k in ["shotgun", "shotgun_combat"]:
		rig.set_weapon(k)
		var model: Node = load(Weapons.TABLE[k]["model"]).instantiate()
		var whole := 0
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			whole += (mi as MeshInstance3D).mesh.get_faces().size() / 3
		model.free()
		check(rig.gun_models[k]["pump"] != null and _faces(k) == whole, "%s: a bomba separada, sem perder face (%d de %d)" % [k, _faces(k), whole])
		if rig.gun_models[k]["pump"] == null:
			continue
		rig.state = "aim"
		rig.reload_step = ""
		rig.pump = 0.0
		await _step()
		var rest := _pump_part(k)
		var at: Vector3 = Weapons.TABLE[k]["hands"]["left"]
		check(absf(rest.z - at.z) < 0.09, "%s: a peça separada é a que a mão segura (z %.3f)" % [k, rest.z])
		rig.pump = 0.5
		await _step()
		check(absf((_pump_part(k) - rest).z - 0.09) <= 0.01, "%s: a bomba vai para trás com a mão (%.3f)" % [k, (_pump_part(k) - rest).z])
		rig.pump = 0.0
		await _step()
		check(_pump_part(k).distance_to(rest) <= 0.001, "%s: e volta" % k)
		await _moment("shell", 1.0) # a mão vem da janela de carga, como no jogo
		await _moment("pump", 0.0)
		check(_pump_part(k).distance_to(rest) <= 0.001, "%s: antes de a mão chegar a bomba não anda" % k)
		await _moment("pump", 0.65)
		check(absf((_pump_part(k) - rest).z - 0.09) <= 0.01, "%s: na recarga vazia a bomba também anda (%.3f)" % [k, (_pump_part(k) - rest).z])
		rig.reload_step = ""
		rig.state = "throw"
		rig.throw_progress = 0.3
		rig.pump = 0.5
		await _step()
		check(absf((_pump_part(k) - rest).z) <= 0.005, "%s: com a mão na granada a bomba não anda sozinha (%.3f)" % [k, (_pump_part(k) - rest).z])
		rig.throw_progress = 0.0
		rig.pump = 0.0
		rig.state = "aim"
		await _step()
	check(rig.gun_models["rifle"]["pump"] == null, "fuzil não tem bomba")

## Bullpup: o pente fica atrás do cabo; para trocar, a arma desencosta do ombro e o cano sobe.
func _check_bullpup_reload() -> void:
	for k in ["bullpup", "bullpup_big"]:
		rig.set_weapon(k)
		rig.state = "aim"
		rig.reload_step = ""
		await _step()
		await _moment("mag_in", 1.0)
		var pitch := rad_to_deg(asin(clampf(-rig.gun_pivot.transform.basis.z.y, -1.0, 1.0)))
		check(pitch >= 30.0, "%s: recarregando, o cano sobe (%.0f graus)" % [k, pitch])
		var mag := rig.hand_point("mag")
		var near := minf(mag.distance_to(rig._bone_at("upper_arm_r").origin), mag.distance_to(rig._bone_at("upper_arm_l").origin))
		check(near >= 0.2, "%s: o pente fica longe do ombro (%.2f m da junta)" % [k, near])
		check(_palm("mag").distance_to(_point("mag")) <= NEAR, "%s: a mão vai ao pente (%.3f)" % [k, _palm("mag").distance_to(_point("mag"))])
		rig.reload_step = ""
		rig.state = "aim"
		await _step()
		var back := rad_to_deg(asin(clampf(-rig.gun_pivot.transform.basis.z.y, -1.0, 1.0)))
		check(absf(back) < 10.0, "%s: depois volta para a mira (%.0f graus)" % [k, back])

## Cortar a recarga com a mão longe da arma (colete, cinto) não pode dar um tranco.
func _check_interrupt() -> void:
	for case in [["ak", "pouch", 0.5], ["shotgun", "shell", 0.4]]:
		rig.set_weapon(case[0])
		await _moment(case[1], case[2])
		rig.reload_step = ""
		rig.state = "aim"
		var last := rig.reload_hand.position
		var jump := 0.0
		for i in 40:
			await _step(1)
			jump = maxf(jump, rig.reload_hand.position.distance_to(last))
			last = rig.reload_hand.position
		check(jump <= 0.13, "%s: recarga cortada, a mão volta sem tranco (%.3f m num quadro)" % [case[0], jump])
		check(rig.reload_hand.position.distance_to(rig.l_target.position) <= 0.005, "%s: e chega na arma" % case[0])

## Voltar para a recarga (depois da granada, da corrida) não pode estalar o cotovelo.
func _check_pole() -> void:
	rig.set_weapon("ak")
	rig.state = "aim"
	rig.reload_step = ""
	await _step()
	var last := rig.l_pole.position
	var jump := 0.0
	rig.state = "reload"
	rig.reload_step = "mag_in"
	rig.reload_t = 0.5
	for i in 40:
		await _step(1)
		jump = maxf(jump, rig.l_pole.position.distance_to(last))
		last = rig.l_pole.position
	check(jump <= 0.15, "o cotovelo muda de lado aos poucos (%.3f m num quadro)" % jump)
	rig.reload_step = ""
	rig.state = "aim"
	await _step()

## Na recarga de verdade, quadro a quadro, a bomba nunca pula.
func _check_pump_steps() -> void:
	for k in ["shotgun", "shotgun_combat"]:
		rig.set_weapon(k)
		rig.state = "aim"
		rig.reload_step = ""
		await _step()
		var r := Reloader.new()
		r.start(Weapons.TABLE[k], 0, 100)
		rig.state = "reload"
		var last := _pump_part(k)
		var jump := 0.0
		while r.active():
			r.tick(1.0 / 60.0)
			rig.reload_step = r.step()
			rig.reload_t = r.step_progress()
			await _step(1)
			var now := _pump_part(k)
			jump = maxf(jump, now.distance_to(last))
			last = now
		check(jump <= 0.022, "%s: a bomba anda sem pulo (%.3f m num quadro)" % [k, jump])
		rig.reload_step = ""
		rig.state = "aim"
		await _step()

## Voltando da recarga, a arma vai para o ombro sem subir na frente da cara.
func _check_bullpup_back() -> void:
	for k in ["bullpup", "bullpup_big"]:
		rig.set_weapon(k)
		rig.state = "aim"
		rig.reload_step = ""
		await _step()
		var aim_y := rig.gun_pivot.position.y
		await _moment("mag_in", 1.0)
		var reload_y := rig.gun_pivot.position.y
		rig.reload_step = ""
		rig.state = "aim"
		var top := -INF
		for i in 40:
			await _step(1)
			top = maxf(top, rig.gun_pivot.position.y)
		var over := top - maxf(aim_y, reload_y)
		check(over <= 0.02, "%s: voltando da recarga a arma não pula (%.3f m acima)" % [k, over])

func _check_return() -> void:
	for k in Weapons.TABLE:
		rig.set_weapon(k)
		var r := Reloader.new()
		r.start(Weapons.TABLE[k], 0, 100)
		rig.state = "reload"
		while r.active():
			r.tick(1.0 / 60.0)
			rig.reload_step = r.step()
			rig.reload_t = r.step_progress()
			await _step(1)
		rig.state = "aim"
		await _step()
		var grip: String = "cup" if Weapons.TABLE[k]["hold"] == "pistol" else Weapons.TABLE[k].get("support_grip", "support")
		var at := rig.l_target.global_transform * (SoldierRig.GRIPS[grip]["center"] as Vector3)
		check(_ik_follows(rig.l_target) and at.distance_to(_point("left")) <= 0.001, "%s: depois da recarga a mão volta para a arma" % k)
