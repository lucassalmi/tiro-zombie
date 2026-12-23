extends "res://tools/tests/test_base.gd"
## A fumaça que sai do cano depois do tiro: a raiz fica na boca em todos os quadros (parado, andando, com Shift,
## girando, deslizando e recarregando, nas 7 armas), a boca solta cada vez menos, tudo some, as vagas não estouram,
## e a boca antiga para na troca de arma, na morte, na loja, na pausa e com a arma guardada.
## Rodar com: --fixed-fps 60

const GUNS := ["pistol", "rifle", "ak", "bullpup", "bullpup_big", "shotgun", "shotgun_combat"]
const MOVES := ["parado", "andando", "shift", "girando", "deslizando", "recarregando"]
const TOLERANCE := 0.03 # m entre a raiz da fumaça e a boca

var main: Node
var p: Player
var fx: Fx
var smoke: GunSmoke
var _angle := 0.0
var _turn := 0.0

## Mede depois de tudo do quadro, inclusive o que ficou para o fim dele (a fumaça e a arma do atirador).
class Probe extends Node:
	var measure := Callable()
	func _init() -> void:
		process_priority = 1000
	func _process(_delta: float) -> void:
		if measure.is_valid():
			var m := measure
			measure = Callable()
			m.call_deferred()

var probe: Probe

## Mexe um nó depois do Fx no quadro, como o resgate faz com o helicóptero.
class Mover extends Node:
	var move := Callable()
	func _init() -> void:
		process_priority = 10
	func _process(_delta: float) -> void:
		if move.is_valid():
			move.call()

func _frames(n: int) -> void:
	for i in n:
		_angle += _turn / 60.0
		main.auto_aim = p.global_position + Vector3(sin(_angle), 0.0, -cos(_angle)) * 9.0 + Vector3(0, 1.35, 0)
		p.health = p.max_health
		p.stamina = 100.0
		await process_frame

## Um quadro, medindo no fim dele.
func _measured(m: Callable) -> void:
	probe.measure = m
	await _frames(1)

func _initialize() -> void:
	await process_frame
	seed(5)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	probe = Probe.new()
	root.add_child(probe)
	p = main.player
	fx = main.fx
	smoke = fx.smoke
	main.pending = 0
	await _frames(40)
	check(not smoke.visible, "depois do ensaio, nada à vista")
	await _check_root()
	await _check_fades()
	await _check_slots()
	await _check_stops()
	await _check_two_muzzles()
	await _check_door_gunner()
	await _check_frame_rates()
	_check_night()
	main.queue_free()
	await process_frame
	finish()

func _arm(gun: String) -> void:
	p.cancel_reload()
	if gun == "pistol":
		p._switch("pistol")
	else:
		p.give_primary(gun)
	p.ammo[gun] = Weapons.TABLE[gun]["mag"]

func _burst(shots: int) -> void:
	for i in shots:
		p.ammo[p.weapon] = Weapons.TABLE[p.weapon]["mag"]
		p._shoot()
		if i < shots - 1:
			await _frames(ceili(Weapons.TABLE[p.weapon]["rate"] * 60.0))

func _release() -> void:
	for a: String in ["move_right", "move_left", "sprint", "slide"]:
		Input.action_release(a)
	_turn = 0.0

## A distância entre a raiz e a boca, quadro a quadro, nas 7 armas e em cada movimento.
func _check_root() -> void:
	var table := {}
	for gun: String in GUNS:
		for move: String in MOVES:
			_release()
			p.global_position = Vector3(-5, 0, 0)
			_angle = 0.0
			_arm(gun)
			await _frames(30)
			await _burst(1 if gun.begins_with("shotgun") else 4)
			match move:
				"andando":
					Input.action_press("move_right")
				"shift":
					Input.action_press("move_right")
					Input.action_press("sprint")
				"girando":
					_turn = 6.0
				"deslizando":
					Input.action_press("move_right")
					Input.action_press("sprint")
				"recarregando":
					p.ammo[p.weapon] = 1
					p._start_reload()
			var seen := [0.0, 0, 0] # maior distância, quadros medidos, quadros sem raiz
			for i in 50:
				if move == "deslizando" and i == 8:
					Input.action_press("slide")
				await _measured(func() -> void:
					var at := smoke.root_of(p.rig.muzzle)
					if at == Vector3.INF:
						seen[2] += 1
					else:
						seen[0] = maxf(seen[0], at.distance_to(p.rig.muzzle.global_position))
						seen[1] += 1)
			table["%s/%s" % [gun, move]] = seen[0] * 100.0
			check(seen[1] >= 40, "%s %s: o fio sai do cano por uns 0,8 s ou mais (%d quadros, %d sem)" % [gun, move, seen[1], seen[2]])
			check(seen[0] < TOLERANCE, "%s %s: a raiz fica na boca (%.1f cm)" % [gun, move, seen[0] * 100.0])
			_release()
			await _frames(150)
			check(not smoke.visible and smoke.root_of(p.rig.muzzle) == Vector3.INF, "%s %s: some" % [gun, move])
	for gun: String in GUNS:
		var line := "  raiz-boca %-15s" % gun
		for move: String in MOVES:
			line += " %s %.1f cm |" % [move, table["%s/%s" % [gun, move]]]
		print(line)

## Depois do último tiro a boca só solta menos; o fio dura de 0,8 a 1,6 s; rajada grande solta mais que um tiro, e a
## pistola menos que o fuzil, que solta menos que a escopeta. Tiro novo no meio não dá pulo.
func _check_fades() -> void:
	var peak := {}
	for case: Array in [["pistol", 1], ["rifle", 1], ["rifle", 14], ["shotgun", 1]]:
		_arm(case[0])
		await _frames(30)
		await _burst(case[1])
		var seen := [0.0, true, 0, 0.0] # pico, só cai, quadros soltando, anterior
		var falling := [false]
		for i in 130:
			await _measured(func() -> void:
				var s := smoke.strength_of(p.rig.muzzle)
				if s > seen[0]:
					seen[0] = s
				if falling[0] and s > seen[3] + 0.001:
					seen[1] = false
				if s < seen[3] - 0.001 and seen[2] > 0:
					falling[0] = true
				seen[3] = s
				if s > 0.0:
					seen[2] += 1)
		var name := "%s x%d" % case
		peak[name] = seen[0]
		check(seen[1], "%s: a densidade só cai depois do último tiro" % name)
		check(seen[2] >= 48 and seen[2] <= 100, "%s: a boca solta por 0,8 a 1,6 s (%.2f s)" % [name, seen[2] / 60.0])
		await _frames(60)
		check(not smoke.visible, "%s: e some de todo" % name)
	check(peak["pistol x1"] < peak["rifle x14"] and peak["rifle x1"] < peak["rifle x14"], "pistola e um tiro soltam menos que a rajada (%s)" % peak)
	check(peak["rifle x14"] <= peak["shotgun x1"], "a escopeta é a mais cheia (%s)" % peak)
	# tiro novo no meio: a densidade sobe aos poucos, sem pulo, e não passa do máximo
	_arm("rifle")
	await _frames(30)
	await _burst(6)
	await _frames(55)
	var seen := [smoke.strength_of(p.rig.muzzle), 0.0, 0.0] # anterior, maior salto, pico
	for i in 60:
		if i % 20 == 0:
			p._shoot()
		await _measured(func() -> void:
			var s := smoke.strength_of(p.rig.muzzle)
			seen[1] = maxf(seen[1], s - seen[0])
			seen[2] = maxf(seen[2], s)
			seen[0] = s)
	check(seen[1] < 0.15 and seen[2] <= 1.0, "tiro novo no meio não dá pulo (%.2f) nem empilha (%.2f)" % [seen[1], seen[2]])
	await _frames(180)

func _check_slots() -> void:
	_arm("bullpup_big")
	await _frames(30)
	var most := 0
	_turn = 4.0
	Input.action_press("move_right")
	for i in 40: # pausas curtas entre rajadas
		await _burst(3)
		await _frames(14)
		most = maxi(most, smoke.multimesh.visible_instance_count)
	_release()
	check(most > 0 and most <= GunSmoke.SLOTS and smoke.multimesh.instance_count == GunSmoke.SLOTS, "as vagas não estouram (%d de %d)" % [most, GunSmoke.SLOTS])
	check(smoke.get_child_count() == 0 and fx.find_children("*", "MultiMeshInstance3D", true, false).filter(func(n: Node) -> bool: return n is GunSmoke).size() == 1, "um desenho só para toda a fumaça, sem nós por tiro")
	await _frames(180)

## Troca de arma, arma guardada, loja, morte e pausa.
func _check_stops() -> void:
	p.global_position = Vector3.ZERO
	for what: String in ["troca", "guardada", "loja", "morte"]:
		_arm("rifle")
		await _frames(30)
		await _burst(5)
		await _frames(20)
		check(smoke.root_of(p.rig.muzzle) != Vector3.INF, "%s: estava soltando" % what)
		match what:
			"troca":
				p._switch("pistol")
			"guardada":
				p.rig.gun_pivot.visible = false
			"loja":
				main.open_shop()
			"morte":
				main._on_player_died()
		if what == "loja":
			await process_frame
			main.close_shop()
		await _frames(2)
		check(smoke.root_of(p.rig.muzzle) == Vector3.INF, "%s: a boca para de soltar" % what)
		await _frames(100)
		check(not smoke.visible, "%s: o que saiu termina de sumir" % what)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		p.controls_locked = false
		await _frames(10)
	_arm("rifle")
	await _frames(30)
	await _burst(5)
	await _frames(20)
	var at := smoke.root_of(p.rig.muzzle)
	var drawn := smoke.multimesh.visible_instance_count
	var strength := smoke.strength_of(p.rig.muzzle)
	paused = true
	for i in 90:
		await process_frame
	check(smoke.visible and smoke.root_of(p.rig.muzzle) == at and smoke.strength_of(p.rig.muzzle) == strength and smoke.multimesh.visible_instance_count == drawn, "na pausa congela")
	paused = false
	await _frames(180)

func _check_two_muzzles() -> void:
	var gun_a := Node3D.new()
	var gun_b := Node3D.new()
	root.add_child(gun_a)
	root.add_child(gun_b)
	gun_a.position = Vector3(2, 1.3, 2)
	gun_b.position = Vector3(-2, 2.5, 1)
	var a := Node3D.new() # a boca, presa na arma
	var b := Node3D.new()
	gun_a.add_child(a)
	gun_b.add_child(b)
	fx.muzzle_flash(Transform3D(Basis.IDENTITY, a.global_position), "rifle", a)
	fx.muzzle_flash(Transform3D(Basis.IDENTITY, b.global_position), "rifle", b)
	await _frames(20)
	var seen := [0.0, 0]
	for i in 20:
		gun_a.position.x += 0.08
		gun_b.position.z -= 0.1
		await _measured(func() -> void:
			for n: Node3D in [a, b]:
				var at := smoke.root_of(n)
				if at != Vector3.INF:
					seen[0] = maxf(seen[0], at.distance_to(n.global_position))
					seen[1] += 1)
	check(seen[1] == 40 and seen[0] < TOLERANCE, "duas bocas ao mesmo tempo (%d medidas, %.1f cm)" % [seen[1], seen[0] * 100.0])
	gun_a.free()
	gun_b.free()
	await _frames(180)

## O atirador do helicóptero: a arma é presa nas mãos depois da animação; a fumaça e o clarão vão com ela.
func _check_door_gunner() -> void:
	var heli := Helicopter.new()
	main.world.add_child(heli)
	heli.global_position = Vector3(6, 3, -4)
	var gun := DoorGunner.new()
	gun.setup(main, heli)
	gun.set_process(false)
	await _frames(30)
	var tip := gun.mount.muzzle_node()
	var to := Vector3(14, 0, -3)
	for i in 6:
		DoorGunner.shoot(main, gun.mount.muzzle(), null, to, 20.0, "cine", -30.0, false, gun.mount.pivot_frame(), tip)
		await _frames(6)
	var seen := [0.0, 0]
	for i in 45:
		heli.position += Vector3(0.05, 0.01, 0.02)
		heli.rotate_y(0.01)
		await _measured(func() -> void:
			var at := smoke.root_of(tip)
			if at != Vector3.INF:
				seen[0] = maxf(seen[0], at.distance_to(gun.mount.muzzle()))
				seen[1] += 1)
	print("  raiz-boca atirador %.1f cm" % (seen[0] * 100.0))
	check(seen[1] >= 40 and seen[0] < TOLERANCE, "atirador: a raiz fica na boca (%d quadros, %.1f cm)" % [seen[1], seen[0] * 100.0])
	await _check_flash_on_gun(heli, gun, tip, to)
	gun.queue_free()
	heli.queue_free()
	await _frames(180)

## O clarão dele fica no cano no quadro desenhado, com o helicóptero andando.
func _check_flash_on_gun(heli: Helicopter, gun: DoorGunner, tip: Node3D, to: Vector3) -> void:
	await _frames(30)
	var mover := Mover.new()
	mover.move = func() -> void:
		heli.position += Vector3(0.09, 0.02, 0.03)
		heli.rotate_y(0.01)
	root.add_child(mover)
	var seen := [0.0, 0]
	var at_draw := func() -> void:
		for k in fx.get_children():
			if k is MeshInstance3D and k.visible and k.has_meta("muzzle") and k.global_position.y > -1.0:
				seen[0] = maxf(seen[0], k.global_position.distance_to(gun.mount.muzzle()))
				seen[1] += 1
	for i in 48:
		if i % 8 == 0:
			DoorGunner.shoot(main, gun.mount.muzzle(), null, to, 20.0, "cine", -30.0, false, gun.mount.pivot_frame(), tip)
		# depois de todas as contas do fim do quadro (sem janela não há o aviso de "vou desenhar")
		await _measured(func() -> void: at_draw.call_deferred.call_deferred())
	mover.queue_free()
	print("  clarão-boca atirador %.1f cm (%d quadros)" % [seen[0] * 100.0, seen[1]])
	check(seen[1] >= 10 and seen[0] < TOLERANCE, "atirador: o clarão fica no cano (%d quadros, %.1f cm)" % [seen[1], seen[0] * 100.0])

## O jogo rodando a `fps` quadros por segundo: o tempo de cada quadro muda e a física continua em passos de 1/60 s,
## como no jogo (com --fixed-fps 60, cada quadro vale 1/60 s vezes a escala de tempo). 60 volta ao normal.
func _set_fps(fps: int) -> void:
	Engine.time_scale = 60.0 / fps
	Engine.physics_ticks_per_second = roundi(60.0 * 60.0 / fps)

## Abaixo e acima de 60 q/s: virar a mira de uma vez não solta o fio, e o fio sai do cano sempre com o mesmo embalo.
func _check_frame_rates() -> void:
	p.global_position = Vector3(-5, 0, 0)
	for gun: String in ["rifle", "ak"]:
		_set_fps(30)
		_angle = 0.0
		_arm(gun)
		await _frames(30)
		await _burst(4)
		await _frames(10)
		var before := p.rig.muzzle.global_position
		_angle += PI
		var seen := [0.0, 0, before] # maior salto da boca, quadros sem raiz, a boca no quadro anterior
		for i in 8:
			await _measured(func() -> void:
				var here := p.rig.muzzle.global_position
				seen[0] = maxf(seen[0], here.distance_to(seen[2]))
				seen[2] = here
				var at := smoke.root_of(p.rig.muzzle)
				if at == Vector3.INF or at.distance_to(here) > TOLERANCE:
					seen[1] += 1)
		check(seen[0] > 1.0 and seen[1] == 0, "%s a 30 q/s, meia volta de uma vez: o fio continua no cano (salto %.2f m, %d quadros sem raiz)" % [gun, seen[0], seen[1]])
		_set_fps(60)
		await _frames(180)
	for fps: int in [45, 60, 144]:
		_set_fps(fps)
		p.global_position = Vector3(-8, 0, 0)
		_angle = 0.0
		_arm("rifle")
		await _frames(30)
		Input.action_press("move_right")
		await _frames(fps) # já no passo de sempre
		await _burst(4)
		var speeds: Array[float] = []
		var last := [-1.0]
		for i in int(0.9 * fps):
			await _measured(func() -> void:
				for s in smoke._strands:
					if s.used and s.emitting and absf(s.born[s.head] - smoke._clock) < 0.001 and s.born[s.head] != last[0]:
						last[0] = s.born[s.head]
						speeds.append(s.vel[s.head].x)) # o soldado anda no +X: é o embalo que o pedaço leva
		_release()
		speeds = speeds.slice(3)
		var low: float = speeds.min()
		var high: float = speeds.max()
		print("  embalo do pedaço novo a %d q/s: de %.2f a %.2f m/s (%d pedaços)" % [fps, low, high, speeds.size()])
		check(speeds.size() > 15 and high - low < 0.6, "%d q/s andando: os pedaços saem com o mesmo embalo (%.2f a %.2f m/s)" % [fps, low, high])
		_set_fps(60)
		await _frames(180)

## De noite a fumaça não acende: a cor dela (sem luz própria) fica perto do cinza do chão no escuro.
func _check_night() -> void:
	var mat := smoke.material_override as ShaderMaterial
	smoke.night(true)
	var found := RegEx.create_from_string("u_color : source_color = vec3\\(([0-9.]+), ([0-9.]+), ([0-9.]+)\\)").search(GunSmoke.SHADER.code)
	var gray := Color(float(found.get_string(1)), float(found.get_string(2)), float(found.get_string(3))).srgb_to_linear()
	var lit := gray * float(mat.get_shader_parameter("u_light"))
	var seen := lit.linear_to_srgb().get_luminance() * 255.0
	check(seen > 45.0 and seen < 95.0, "de noite a fumaça não acende (cinza %.0f de 255)" % seen)
	smoke.night(p.flashlight_on)
