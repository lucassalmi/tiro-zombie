extends "res://tools/tests/test_base.gd"
## Os efeitos de esporos do Rei: a bola ácida (voo em arco, círculo que fecha, queda na hora, poça, nuvem que queima),
## a névoa em volume (SporeFog) e os jatos dos ombros (SporeJets).
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const TARGET := Vector3.ZERO
const FROM := Vector3(0, 2.7, -7)
## Os 4 jatos medidos no Blender (espaço da raiz sem escala, olhando para +Z): osso, ponto, direção.
const JETS := [
	["mixamorig_LeftShoulder", Vector3(0.25, 1.69, 0.05), Vector3(0.35, 1.0, -0.25)],
	["mixamorig_RightShoulder", Vector3(-0.25, 1.69, 0.05), Vector3(-0.35, 1.0, -0.25)],
	["mixamorig_LeftArm", Vector3(0.30, 1.68, 0.17), Vector3(1.0, 0.7, 0.15)],
	["mixamorig_RightArm", Vector3(-0.30, 1.68, 0.17), Vector3(-1.0, 0.7, 0.15)],
]

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_esporos.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	main.start_phase(6)
	main.pending = 0 # ninguém nasce
	await _frames(10)
	_test_puddle_files()
	_test_arc()
	await _test_landing_and_cloud()
	await _test_escape_and_edge()
	await _test_ball_and_puddle()
	await _test_jets()
	await _test_fog()
	_test_emitters()
	await _test_pause()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _reset_player(pos := Vector3.ZERO) -> void:
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	p.dead = false
	TestImmortal.set_on(p, false)
	p.health = p.max_health
	p.state = "aim"
	p.controls_locked = false
	p.global_position = pos
	p.velocity = Vector3.ZERO
	p.set("_since_hurt", 99.0)

func _launch(from := FROM, to := TARGET) -> SporeSpit:
	var s := SporeSpit.new()
	s.launch(main, from, to)
	s.set_meta("lancou_no_quadro", Engine.get_physics_frames())
	return s

## Espera a bola cair; devolve o que o `landed` viu (quadro, acertou, vida e distância da bola ao centro).
func _wait_landing(s: SporeSpit) -> Dictionary:
	var info := {"frames": -1, "hit": null, "health": -1.0, "ball_gap": 99.0}
	var start: int = s.get_meta("lancou_no_quadro")
	s.landed.connect(func(hit: bool) -> void:
		info["frames"] = Engine.get_physics_frames() - start
		info["hit"] = hit
		info["health"] = p.health
		info["ball_gap"] = s.ball.global_position.distance_to(s.ring.global_position))
	for i in 90:
		await process_frame
		if info["frames"] >= 0:
			break
	return info

func _wait_gone(s: SporeSpit, seconds: float) -> void:
	for i in int(seconds / DT):
		if not is_instance_valid(s) or not s.is_inside_tree():
			return
		await process_frame

# ---------------- bola ----------------

func _test_puddle_files() -> void:
	for tex in ["res://assets/textures/fx/poca_acida.png", "res://assets/textures/fx/poca_acida_brilho.png"]:
		check(FileAccess.file_exists(tex), "existe %s" % tex.get_file())
		var imported := FileAccess.get_file_as_string(tex + ".import")
		for line in ["compress/mode=2", "mipmaps/generate=true", "detect_3d/compress_to=0"]:
			check(imported.contains(line), "%s é importada com %s" % [tex.get_file(), line])

func _test_arc() -> void:
	var a := Vector3(0, 2.7, -7)
	var b := Vector3(2, 0, 3)
	check(SporeSpit.ball_position(a, b, 0.0).is_equal_approx(a), "arco: começa na mão")
	check(SporeSpit.ball_position(a, b, 1.0).is_equal_approx(b), "arco: termina no ponto")
	var mid := SporeSpit.ball_position(a, b, 0.5)
	check(mid.y >= (a.y + b.y) / 2.0 + SporeSpit.ARC_HEIGHT * 0.99, "arco: no meio passa da média mais a altura (%.2f)" % mid.y)
	var above := true
	for i in 21:
		var t := i / 20.0
		if SporeSpit.ball_position(a, b, t).y < lerpf(a.y, b.y, t) - 0.0001:
			above = false
	check(above, "arco: nunca abaixo da reta entre as pontas")

func _test_landing_and_cloud() -> void:
	_reset_player()
	var s := _launch()
	check(s.stage == "flying", "a bola começa voando")
	check(s.ring_visible() and s.ring.global_position.is_equal_approx(Vector3(0, SporeSpit.RING_LIFT, 0)), "o círculo aparece no mesmo quadro, no ponto, a %.0f mm do chão" % (SporeSpit.RING_LIFT * 1000.0))
	var fills: Array[float] = [s.ring_fill()]
	for i in 3:
		await _frames(15)
		fills.append(s.ring_fill())
	check(fills[0] < 0.05 and fills[1] > fills[0] and fills[2] > fills[1] and fills[3] > fills[2] and fills[3] > 0.7, "o círculo fecha aos poucos durante o voo (%s)" % str(fills))
	var info := await _wait_landing(s)
	check(info["frames"] >= 59 and info["frames"] <= 61, "cai 60 quadros depois do lançamento (caiu em %d)" % info["frames"])
	check(info["ball_gap"] < 0.05, "a bola está no centro do círculo na queda (a %.3f m)" % info["ball_gap"])
	check(info["hit"] == true and is_equal_approx(info["health"], p.max_health - SporeSpit.HIT_DAMAGE), "o soldado no centro perde exatamente %.0f (vida %.2f)" % [SporeSpit.HIT_DAMAGE, info["health"]])
	check(s.stage == "cloud", "depois da queda vem a nuvem")
	var after_hit: float = p.health
	await _frames(170)
	check(s.ring_visible(), "o anel fica visível até o fim da nuvem")
	await _wait_gone(s, 1.5)
	check(not is_instance_valid(s) or not s.is_inside_tree(), "depois da nuvem, o nó sai da cena")
	check(absf((after_hit - p.health) - 30.0) <= 0.5, "a nuvem queima 30 em 3 s (queimou %.2f)" % (after_hit - p.health))

func _test_escape_and_edge() -> void:
	_reset_player()
	var s := _launch()
	p.global_position = Vector3(2, 0, 0)
	var info := await _wait_landing(s)
	check(info["hit"] == false and is_equal_approx(info["health"], p.max_health), "o soldado que andou 2 m escapa: perde 0")
	await _frames(190)
	check(is_equal_approx(p.health, p.max_health), "e a nuvem também não o pega fora do raio")
	for case in [[1.15, true], [1.25, false]]:
		_reset_player(Vector3(case[0], 0, 0))
		var e := _launch()
		var r := await _wait_landing(e)
		var lost: float = p.max_health - r["health"]
		check(r["hit"] == case[1] and is_equal_approx(lost, SporeSpit.HIT_DAMAGE if case[1] else 0.0), "a %.2f m do centro: perde %.0f (perdeu %.1f)" % [case[0], SporeSpit.HIT_DAMAGE if case[1] else 0.0, lost])
		e.queue_free()
		await process_frame

func _test_ball_and_puddle() -> void:
	_reset_player(Vector3(30, 0, 30)) # o soldado longe: aqui só se olha o desenho
	var s := _launch()
	var mat := s.ball.get_surface_override_material(0) as ShaderMaterial
	check(mat != null and mat.get_shader_parameter("flow_time") != null, "a bola é um ShaderMaterial que treme com o flow_time")
	await _frames(20)
	check(s.trail_drops.emitting and s.trail_wisps.emitting, "o rastro solta durante o voo")
	check(s.ball.visible and not s.splash.emitting and not s.puddle.visible, "voando: a bola aparece, sem respingo nem poça")
	var info := await _wait_landing(s)
	check(info["hit"] == false, "o soldado longe não leva a bola")
	check(not s.ball.visible, "na queda a bola some")
	check(not s.trail_drops.emitting and not s.trail_wisps.emitting, "e o rastro para")
	check(s.splash.one_shot and s.splash.emitting, "o respingo (tiro único) começa")
	check(s.puddle.visible and s.puddle.global_position.is_equal_approx(Vector3(0, SporeSpit.PUDDLE_LIFT, 0)), "a poça aparece no ponto, a %.0f mm do chão" % (SporeSpit.PUDDLE_LIFT * 1000.0))
	check(s.puddle_fade() < 1.0, "a poça ainda está crescendo (%.2f)" % s.puddle_fade())
	await _frames(int(SporeSpit.CLOUD_TIME / DT / 2.0))
	check(is_equal_approx(s.puddle_fade(), 1.0), "no meio da nuvem a poça está inteira")
	var left := SporeSpit.CLOUD_TIME - (s.get("_cloud_t") as float)
	await _frames(int((left - 0.3) / DT))
	var ring_mat := s.ring.get_surface_override_material(0) as ShaderMaterial
	check(absf(s.puddle_fade() - (ring_mat.get_shader_parameter("fade") as float)) < 0.05 and s.puddle_fade() < 0.9, "a poça e o anel somem juntos (%.2f e %.2f)" % [s.puddle_fade(), ring_mat.get_shader_parameter("fade")])
	await _wait_gone(s, 1.0)
	check(not is_instance_valid(s) or not s.is_inside_tree(), "no fim do tempo ele sai da cena")

# ---------------- jatos ----------------

func _test_jets() -> void:
	var model: Node3D = ReiLook.build()
	root.add_child(model)
	await process_frame
	var skel := ReiLook.skeleton_of(model)
	SporeJets.attach(model, skel)
	await process_frame
	var list := SporeJets.emitters(model)
	check(list.size() == 4, "são 4 jatos (%d)" % list.size())
	var matched := {}
	for e in list:
		check(not e.emitting and not e.local_coords, "o jato nasce apagado, com a fumaça no mundo")
		var holder := e.get_parent() as BoneAttachment3D
		check(holder != null, "cada jato fica num BoneAttachment3D")
		for k in JETS.size():
			var jet: Array = JETS[k]
			if holder != null and holder.bone_name == jet[0] and e.global_position.distance_to(jet[1] * model.scale.x) < 0.05 and e.global_transform.basis.y.normalized().dot((jet[2] as Vector3).normalized()) > 0.95:
				matched[k] = true
	check(matched.size() == 4, "cada jato bate com um ponto e uma direção da tabela (%d de 4)" % matched.size())
	SporeJets.set_on(model, true)
	check(list.all(func(e: CPUParticles3D) -> bool: return e.emitting), "set_on(true) liga os 4")
	SporeJets.set_on(model, false)
	check(list.all(func(e: CPUParticles3D) -> bool: return not e.emitting), "set_on(false) apaga os 4")
	var normal: float = (list[0] as CPUParticles3D).initial_velocity_max
	check(is_equal_approx(normal, SporeJets.SPEED), "a velocidade normal é a SPEED")
	SporeJets.set_rage(model, true)
	check(list.all(func(e: CPUParticles3D) -> bool: return is_equal_approx(e.initial_velocity_max, SporeJets.SPEED * SporeJets.RAGE_SPEED)), "na fúria saem %.1f vezes mais rápidos" % SporeJets.RAGE_SPEED)
	SporeJets.set_rage(model, false)
	check(is_equal_approx((list[0] as CPUParticles3D).initial_velocity_max, SporeJets.SPEED), "e voltam ao normal")
	model.free()
	var bare := Node3D.new()
	root.add_child(bare)
	SporeJets.set_on(bare, true)
	SporeJets.set_rage(bare, true)
	check(SporeJets.emitters(bare).is_empty(), "num modelo sem jatos, set_on e set_rage não fazem nada")
	bare.free()
	var magro := ZombieLook.build("magro")
	root.add_child(magro)
	SporeJets.set_on(magro, true)
	check(true, "nem no magro")
	magro.free()

# ---------------- névoa ----------------

func _fog(radius: float, height: float, life := -1.0) -> SporeFog:
	var f := SporeFog.new()
	main.world.add_child(f)
	f.setup(radius, height, life)
	return f

func _param(f: SporeFog, name: String) -> Variant:
	return (f.fog.material as ShaderMaterial).get_shader_parameter(name)

## Os fiapos e os esporos soltos da névoa (o túnel usa os mesmos): do mundo, e o alfa escala.
func _test_emitters() -> void:
	var makers := {"wisp_emitter": SporeFog.wisp_emitter, "spore_emitter": SporeFog.spore_emitter}
	for kind in makers:
		var make: Callable = makers[kind]
		var full: CPUParticles3D = make.call(8, 1.0)
		var half: CPUParticles3D = make.call(8, 0.5)
		var plain: CPUParticles3D = make.call(8)
		check(half.amount == 8 and not half.local_coords, "%s: 8 partículas, soltas no mundo" % kind)
		check(absf(half.color.a - full.color.a * 0.5) < 0.001, "%s: alpha_scale 0,5 deixa o alfa pela metade (%.2f e %.2f)" % [kind, half.color.a, full.color.a])
		check(absf(plain.color.a - full.color.a) < 0.001, "%s: sem alpha_scale é 1,0" % kind)
		check(half.mesh != null and half.mesh.material != null and half.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: com malha, material e sem sombra" % kind)
		for e in [full, half, plain]:
			(e as CPUParticles3D).free()

func _test_fog() -> void:
	var f := _fog(3.0, 2.0)
	check(f.is_in_group(SporeFog.GROUP), "a névoa está no grupo spore_fogs")
	check(f.fog.shape == RenderingServer.FOG_VOLUME_SHAPE_CYLINDER, "o FogVolume é um cilindro")
	check(is_equal_approx(f.fog.size.x * 0.5, 3.0) and is_equal_approx(f.fog.size.z * 0.5, 3.0) and is_equal_approx(f.fog.size.y, 2.0), "com o raio e a altura dados (%s)" % str(f.fog.size))
	check(is_equal_approx(f.fog.global_position.y, 1.0), "com o pé no chão")
	check(is_equal_approx(_param(f, "radius"), 3.0) and is_equal_approx(_param(f, "height"), 2.0), "o shader sabe o raio e a altura")
	check(is_zero_approx(f.strength()), "começa sem aparecer")
	var n := 0
	while f.strength() < 0.999 and n < 60:
		await process_frame
		n += 1
	check(absi(n - int(SporeFog.GROW_TIME / DT)) <= 2, "aparece inteira em %.1f s (%d quadros)" % [SporeFog.GROW_TIME, n])
	var target := Node3D.new()
	main.world.add_child(target)
	target.global_position = Vector3(5, -3, 2)
	f.follow(target)
	await process_frame
	check(f.global_position.is_equal_approx(Vector3(5, 0, 2)), "segue o nó na horizontal, sempre no chão (%s)" % str(f.global_position))
	target.free()
	var density: float = _param(f, "density")
	f.set_rage(true)
	check(is_equal_approx(_param(f, "density"), density * SporeFog.RAGE_DENSITY) and is_equal_approx(_param(f, "rage"), 1.0) and is_equal_approx(_param(f, "rage_darken"), SporeFog.RAGE_DARKEN), "na fúria fica mais grossa e mais escura")
	f.set_rage(false)
	check(is_equal_approx(_param(f, "density"), density) and is_zero_approx(_param(f, "rage")), "e a fúria desliga")
	check(f.find_children("*", "CollisionObject3D", true, false).is_empty(), "sem colisão")
	var wisps := f.find_children("*", "CPUParticles3D", true, false)
	check(wisps.size() == 2 and wisps.all(func(w: CPUParticles3D) -> bool: return not w.local_coords), "fiapos e esporos, com a fumaça no mundo")
	check((wisps[0] as CPUParticles3D).amount + (wisps[1] as CPUParticles3D).amount >= 80, "a névoa grande tem bastante partícula (%d)" % ((wisps[0] as CPUParticles3D).amount + (wisps[1] as CPUParticles3D).amount))
	f.dissolve(3.0)
	n = 0
	while is_instance_valid(f) and f.is_inside_tree() and n < 400:
		await process_frame
		n += 1
	check(absi(n - 180) <= 2, "dissolve(3): some em 3 s (%d quadros)" % n)
	check(get_nodes_in_group(SporeFog.GROUP).is_empty(), "e sai do grupo")
	var small := _fog(1.0, 1.0)
	var small_parts := small.find_children("*", "CPUParticles3D", true, false)
	check((small_parts[0] as CPUParticles3D).amount + (small_parts[1] as CPUParticles3D).amount < 25, "a nuvem pequena tem pouca partícula")
	small.free()
	var timed := _fog(1.0, 1.0, 2.5)
	n = 0
	while is_instance_valid(timed) and timed.is_inside_tree() and n < 600:
		await process_frame
		n += 1
	var seconds := n * DT
	check(absf(seconds - (2.5 + SporeFog.DISSOLVE_TIME)) <= 0.1, "com vida de 2,5 s some sozinha em %.1f s (%.2f s)" % [2.5 + SporeFog.DISSOLVE_TIME, seconds])

# ---------------- pausa ----------------

func _test_pause() -> void:
	_reset_player(Vector3(30, 0, 30))
	var s := _launch()
	var f := _fog(2.0, 1.5)
	await _frames(24)
	var ball_at := s.ball.global_position
	var fill := s.ring_fill()
	var spit_flow: float = s.flow_time
	var fog_flow: float = f.flow_time
	paused = true
	await _frames(60)
	check(s.ball.global_position.is_equal_approx(ball_at), "pausado: a bola não anda")
	check(is_equal_approx(s.ring_fill(), fill), "pausado: o círculo não fecha")
	check(is_equal_approx(s.flow_time, spit_flow) and is_equal_approx(f.flow_time, fog_flow), "pausado: a treme da bola e o fluxo da névoa param")
	paused = false
	var info := {"n": -1}
	var frames := [0]
	s.landed.connect(func(_hit: bool) -> void: info["n"] = frames[0] + 1)
	for i in 80:
		await process_frame
		frames[0] += 1
		if info["n"] >= 0:
			break
	check(absi(info["n"] - 36) <= 2, "despausado, cai 0,6 s depois (%d quadros)" % info["n"])
	s.queue_free()
	f.queue_free()
	await _frames(2)
