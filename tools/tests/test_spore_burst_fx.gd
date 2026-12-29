extends "res://tools/tests/test_base.gd"
## Efeito do estouro do estourador: vagas, pausa, nada desenhado em repouso, a nuvem some quando o dano acaba.
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"

var main: Node
var fx: SporeBurstFx

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = "user://teste_estouro_fx.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	main.pending = 0
	fx = main.fx.burst
	await process_frame
	check(fx.is_warming_up() and _drawing(), "o ensaio escondido é desenhado na abertura (o 1º estouro não engasga)")
	var shader := (fx.get_node("Cloud") as MultiMeshInstance3D).material_override as ShaderMaterial
	check(shader.shader.code.contains("fog_disabled"), "a névoa da fase não pinta os quadrados da nuvem")
	await _frames(60)
	check(not fx.is_warming_up() and fx.active_count() == 0 and not _drawing(), "em repouso, nada desenhado")
	check(SporeBurstFx.MAX_BURSTS == 6, "até 6 ao mesmo tempo")
	check(SporeBurstFx.CLOUD_LIFE == main.BURST_CLOUD_LIFE, "a nuvem vive o mesmo que o dano")
	for i in 9:
		main.spore_burst(Vector3(12.0 + i * 0.2, 0, -12))
	check(fx.active_count() == 6 and _drawing(), "seis no máximo, a mais antiga dá lugar (%d)" % fx.active_count())
	var clock := fx.clock()
	paused = true
	await _frames(30)
	check(is_equal_approx(fx.clock(), clock), "pausado, o efeito para")
	paused = false
	await _frames(int((SporeBurstFx.CLOUD_LIFE + 0.6) * 60.0))
	check(fx.active_count() == 0 and not _drawing(), "some quando o dano acaba (%d)" % fx.active_count())
	main.spore_burst(Vector3(12, 0, -12))
	main.start_phase(2)
	main.pending = 0
	check(fx.active_count() == 0 and not _drawing(), "a troca de fase apaga")
	main.queue_free()
	await process_frame
	finish()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _drawing() -> bool:
	return (fx.get_node("Cloud") as MultiMeshInstance3D).visible
