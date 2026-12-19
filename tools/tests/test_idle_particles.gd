extends "res://tools/tests/test_base.gd"
## Regra do Vulkan (Godot 4.7): CPUParticles3D parada desenha a memória velha da placa. Toda partícula que nasce parada
## fica escondida até soltar pela primeira vez.
## Rodar com: --fixed-fps 60

var main: Node

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _particles_of(node: Node) -> Array[CPUParticles3D]:
	var out: Array[CPUParticles3D] = []
	for c in node.find_children("*", "CPUParticles3D", true, false):
		out.append(c)
	return out

## Cada uma: ou está soltando ou está escondida.
func _check_rule(node: Node, when: String) -> void:
	for p in _particles_of(node):
		check(p.emitting or not p.visible, "%s: a partícula %s parada está escondida" % [when, p.name])

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(3)
	_test_jets()
	await _test_spit()
	await _test_ground_break()
	main.queue_free()
	await process_frame
	finish()

func _test_jets() -> void:
	var model := Node3D.new()
	var holder := BoneAttachment3D.new()
	holder.name = SporeJets.NODE_NAME + "_0"
	var jet := SporeJets._emitter()
	holder.add_child(jet)
	model.add_child(holder)
	main.world.add_child(model)
	_check_rule(model, "jatos apagados")
	SporeJets.set_on(model, true)
	check(jet.visible and jet.emitting, "jatos ligados aparecem")
	SporeJets.set_on(model, false)
	check(jet.visible, "desligados de novo, a fumaça que já saiu continua na tela até sumir")
	model.queue_free()

func _test_spit() -> void:
	var spit := SporeSpit.new()
	spit.launch(main, Vector3(0, 2, 0), Vector3(8, 0, 8))
	_check_rule(spit, "cuspe no ar")
	await _frames(int(SporeSpit.FLIGHT_TIME * 60.0) + 3)
	check(spit.splash.visible, "o respingo aparece quando a bola cai")
	spit.queue_free()

func _test_ground_break() -> void:
	var gb := GroundBreak.new()
	main.world.add_child(gb)
	var idle := gb._particles(4, 1.0, 1.0)
	check(not idle.visible and not idle.emitting, "a partícula da terra nasce escondida")
	idle.free()
	gb.start(main, Vector3(5, 0, 5), 2.7, 1)
	_check_rule(gb, "rachando")
	check(_particles_of(gb).size() == 1 and _particles_of(gb)[0].visible, "a poeira das rachaduras aparece")
	await _frames(int(GroundBreak.CRACK_TIME * 60.0) + 5)
	var thrown := _particles_of(gb).filter(func(p: CPUParticles3D) -> bool: return p.visible)
	check(thrown.size() == 3, "no estouro aparecem as pedras e a nuvem, e a poeira de antes termina (%d)" % thrown.size())
	gb.queue_free()
