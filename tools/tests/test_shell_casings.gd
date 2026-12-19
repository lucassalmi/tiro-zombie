extends "res://tools/tests/test_base.gd"
## Cápsulas: o calibre de cada arma, a hora em que saem (a escopeta de bomba só na bombada), sem nós novos e com as vagas guardadas.
## Rodar com: --fixed-fps 60

const CALIBER_OF := {"pistol": "9mm", "rifle": "556", "ak": "762", "bullpup": "556", "bullpup_big": "556", "shotgun": "12", "shotgun_combat": "12"}

var main: Node
var p: Player
var casings: ShellCasings
var out: Array[Dictionary] = [] # o que saiu: caliber, at, velocity

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await physics_frame
		await process_frame

func _wait_pump() -> void:
	await _frames(int(Player.PUMP_ANIM * 60.0) + 4)

func _count(root_node: Node) -> int:
	return root_node.find_children("*", "", true, false).size()

func _take(id: String) -> void:
	if id == "pistol":
		p._switch("pistol")
	else:
		p.give_primary(id)
	p.ammo[id] = Weapons.TABLE[id]["mag"]
	p.reserve[id] = Weapons.TABLE[id]["start_reserve"]
	await _frames(20)
	out.clear()

func _initialize() -> void:
	await process_frame
	_check_table()
	_check_meshes()
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	await process_frame
	main.pending = 0
	p = main.player
	p.global_position = Vector3.ZERO
	main.auto_aim = Vector3(0, 1.35, -12)
	p.aim_point = main.auto_aim
	casings = main.fx.casings
	casings.ejected.connect(func(caliber: String, at: Vector3, velocity: Vector3) -> void: out.append({"caliber": caliber, "at": at, "velocity": velocity}))
	check(casings.shown().is_empty() or casings.is_warming_up(), "antes do primeiro tiro, nada à vista além do ensaio")
	await _frames(60)
	check(casings.shown().is_empty(), "depois do ensaio, nada à vista (%s)" % str(casings.shown()))
	await _check_each_weapon()
	await _check_pump()
	await _check_last_shell()
	await _check_reload_during_pump()
	await _check_reload_pump()
	await _check_pool()
	await _check_gunner()
	await _check_gone()
	_check_holes()
	main.queue_free()
	await process_frame
	check(ShellCasings.MAX_LIFE >= 9.0, "o estojo que cai do helicóptero tem tempo de pousar, ficar deitado e afundar (%.1f s)" % ShellCasings.MAX_LIFE)
	finish()

## Os buracos das bocas de túnel: sem chão ali, o estojo cai para dentro em vez de ficar no ar.
func _check_holes() -> void:
	for caliber: String in ShellCasings.SLOTS:
		var mat := (casings.get_node("Casings" + caliber) as MultiMeshInstance3D).material_override as ShaderMaterial
		var holes: Variant = mat.get_shader_parameter("holes")
		var n: Variant = mat.get_shader_parameter("hole_count")
		var ok := holes != null and n != null and int(n) == ArenaLayout.TUNNELS.size()
		if ok:
			for i in ArenaLayout.TUNNELS.size():
				var r := ArenaLayout.tunnel_hole_rect(ArenaLayout.TUNNELS[i])
				ok = ok and (holes as PackedVector4Array)[i].is_equal_approx(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
		check(ok, "o estojo %s conhece os buracos dos túneis" % caliber)
		check(mat.shader.code.contains("bool drops"), "o %s que rola até o buraco quica no chão antes de cair" % caliber)

## Sem reserva não há recarga para terminar com a bomba: o cartucho do último tiro sai na bombada do tiro.
func _check_last_shell() -> void:
	await _take("shotgun")
	p.ammo["shotgun"] = 1
	p.reserve["shotgun"] = 0
	p._shoot()
	await _wait_pump()
	check(out.size() == 1 and out[0]["caliber"] == "12", "último tiro sem reserva: o cartucho vazio sai (%d)" % out.size())
	await _wait_pump()
	check(out.size() == 1, "e sai uma vez só (%d)" % out.size())

## Pegou munição e recarregou no meio da bombada do último tiro: continua sendo um cartucho por tiro.
func _check_reload_during_pump() -> void:
	await _take("shotgun")
	p.ammo["shotgun"] = 1
	p.reserve["shotgun"] = 0
	p._shoot()
	p.reserve["shotgun"] = 8
	p._start_reload()
	for i in 600:
		if not p.is_reloading():
			break
		await _frames(1)
	check(out.size() == 1, "um tiro, um cartucho, mesmo recarregando no meio da bombada (%d)" % out.size())

func _check_table() -> void:
	for id: String in Weapons.TABLE:
		var w: Dictionary = Weapons.TABLE[id]
		check(w.get("casing", "") == CALIBER_OF[id], "%s usa %s (%s)" % [id, CALIBER_OF[id], w.get("casing", "")])
		check(w.get("eject", Vector3.ZERO) != Vector3.ZERO and (w["eject"] as Vector3).x > 0.0, "%s tem a janela do lado direito" % id)
	for id in ["bullpup", "bullpup_big"]:
		check((Weapons.TABLE[id]["eject"] as Vector3).z > 0.05, "na %s a janela fica atrás do punho" % id)

## Os tamanhos de verdade (comprimento e diâmetro), em metros, vezes a escala escolhida.
func _check_meshes() -> void:
	var real := {"9mm": [0.019, 0.0099], "556": [0.045, 0.0096], "762": [0.039, 0.0113], "12": [0.070, 0.020]}
	for c: String in real:
		var box := ShellCasings.build_mesh(c).get_aabb()
		var s: float = ShellCasings.CASING_SCALE
		check(absf(box.size.x - real[c][0] * s) < 0.001, "%s mede %.0f mm de comprido (%.1f)" % [c, real[c][0] * 1000.0, box.size.x * 1000.0])
		check(absf(box.size.y - real[c][1] * s) < 0.0015, "%s mede %.1f mm de grosso (%.1f)" % [c, real[c][1] * 1000.0, box.size.y * 1000.0])
	var total := 0
	for c: String in ShellCasings.SLOTS:
		total += ShellCasings.SLOTS[c]
	check(total == 96, "96 vagas no total (%d)" % total)

func _check_each_weapon() -> void:
	for id: String in ["pistol", "rifle", "ak", "bullpup", "bullpup_big", "shotgun_combat"]:
		await _take(id)
		p._shoot()
		check(out.size() == 1 and out[0]["caliber"] == CALIBER_OF[id], "%s: sai um estojo %s no tiro (%s)" % [id, CALIBER_OF[id], str(out)])
		if out.size() != 1:
			continue
		var xf := p.rig.gun_pivot.global_transform
		check((out[0]["at"] as Vector3).distance_to(xf * (Weapons.TABLE[id]["eject"] as Vector3)) < 0.01, "%s: sai da janela da arma" % id)
		var v: Vector3 = out[0]["velocity"]
		check(v.dot(xf.basis.x) > 0.5 and v.y > 0.5 and v.dot(-xf.basis.z) < 0.0, "%s: vai para a direita, para cima e um pouco para trás (%s)" % [id, v])
		await _frames(30)
		check("" + CALIBER_OF[id] in casings.shown(), "%s: o desenho desse calibre aparece" % id)

func _check_pump() -> void:
	await _take("shotgun")
	p._shoot()
	check(out.is_empty(), "a escopeta de bomba não solta no tiro")
	await _wait_pump()
	check(out.size() == 1 and out[0]["caliber"] == "12", "solta um cartucho na bombada (%s)" % str(out))

## Pente vazio: o último cartucho só sai na bomba do fim da recarga.
func _check_reload_pump() -> void:
	await _take("shotgun")
	p.ammo["shotgun"] = 1
	p._shoot()
	await _frames(20)
	check(out.is_empty() and p.is_reloading(), "no último tiro nada sai ainda")
	for i in 600:
		if not p.is_reloading():
			break
		await _frames(1)
	check(out.size() == 1 and out[0]["caliber"] == "12", "o cartucho sai na bomba do fim da recarga (%s)" % str(out))
	await _take("shotgun")
	p.ammo["shotgun"] = 3
	p._start_reload()
	for i in 600:
		if not p.is_reloading():
			break
		await _frames(1)
	check(out.is_empty(), "recarga com cartucho no cano não solta nada")
	await _take("shotgun_combat")
	p.ammo["shotgun_combat"] = 1
	p._shoot()
	for i in 600:
		if not p.is_reloading():
			break
		await _frames(1)
	check(out.size() == 1, "a de combate vazia solta só o do tiro (%d)" % out.size())

func _check_pool() -> void:
	await _take("rifle")
	for i in 30:
		p._shoot()
		p.ammo["rifle"] = 30
		await _frames(1)
	var before := _count(main.fx.casings)
	var top := {}
	for i in 300:
		p._shoot()
		p.ammo["rifle"] = 30
		for c: String in ShellCasings.SLOTS:
			top[c] = maxi(top.get(c, 0), casings.active_count(c))
		await _frames(1)
	check(_count(main.fx.casings) == before, "300 tiros não criam nós (%d, antes %d)" % [_count(main.fx.casings), before])
	for c: String in ShellCasings.SLOTS:
		check(top[c] <= ShellCasings.SLOTS[c], "%s não passa de %d vagas (%d)" % [c, ShellCasings.SLOTS[c], top[c]])
	check(top["556"] == ShellCasings.SLOTS["556"], "as do 5,56 enchem e são reaproveitadas")

## O atirador do helicóptero solta 5,56 pela janela da M4 dele.
func _check_gunner() -> void:
	var heli := Helicopter.new()
	get_root().add_child(heli)
	heli.global_position = Vector3(10, 0, 10)
	var gun := DoorGunner.new()
	gun.setup(main, heli)
	await _frames(10)
	out.clear()
	var frame := gun.mount.pivot_frame()
	DoorGunner.shoot(main, gun.mount.muzzle(), null, Vector3(8, 0, 3), 20.0, "rifle", -10.0, false, frame)
	check(out.size() == 1 and out[0]["caliber"] == "556", "o atirador solta um 5,56 (%s)" % str(out))
	if out.size() == 1:
		var at: Vector3 = out[0]["at"]
		check(at.distance_to(frame * (Weapons.TABLE["rifle"]["eject"] as Vector3)) < 0.01, "da janela da M4")
		check(at.distance_to(gun.mount.muzzle()) > 0.3, "longe da boca do cano")
	heli.queue_free()
	await _frames(2)

func _check_gone() -> void:
	for i in int(ShellCasings.MAX_LIFE * 60.0) + 30:
		await _frames(1)
	check(casings.shown().is_empty(), "passado o tempo, os desenhos se escondem (%s)" % str(casings.shown()))
	for c: String in ShellCasings.SLOTS:
		check(casings.active_count(c) == 0, "%s: vagas livres" % c)
