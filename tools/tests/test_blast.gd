extends "res://tools/tests/test_base.gd"
## A explosão da granada: todas numa nuvem só (uma chamada de desenho), sem criar nada a cada explosão,
## parada na pausa e com as luzes reaproveitadas. Rodar com: --fixed-fps 60

const PATH := "res://scripts/fx/blast_cloud.gd"

var main: Node
var fx: Fx
var cloud_script: GDScript
var blasts: Node3D
var cloud: MultiMeshInstance3D

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_explosao.txt" # nunca o recorde de verdade
	root.add_child(main)
	fx = main.fx
	await _frames(60) # o ensaio de abertura do jogo já terminou
	if not ResourceLoader.exists(PATH):
		check(false, "existe o " + PATH)
		finish()
		return
	cloud_script = load(PATH)
	blasts = fx.get("blasts")
	_test_one_cloud()
	_test_layers()
	_test_nothing_created_per_blast()
	_test_slots()
	_test_draw_order()
	_test_age_and_expiry()
	await _test_pause()
	_test_lights()
	_test_warm_up()
	_test_grenade_still_works()
	finish()

# ---------------- apoio ----------------

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Anda o relógio da nuvem na mão (sem esperar quadros).
func _step(seconds: float) -> void:
	blasts._process(seconds)

func _clear() -> void:
	_step(10.0)

func _count(type: String) -> int:
	return fx.find_children("*", type, true, false).size()

func _lights_on() -> Array:
	return blasts.find_children("*", "OmniLight3D", true, false).filter(func(l: OmniLight3D) -> bool: return l.visible)

# ---------------- testes ----------------

func _test_one_cloud() -> void:
	var clouds := fx.get_node("Blasts").find_children("*", "MultiMeshInstance3D", true, false)
	check(clouds.size() == 1, "uma nuvem só para todas as explosões (%d)" % clouds.size())
	cloud = clouds[0]
	var mm := cloud.multimesh
	var total: int = cloud_script.MAX_BLASTS * cloud_script.PER_BLAST
	check(mm.instance_count == total and mm.use_custom_data and not mm.use_colors and mm.mesh is QuadMesh, "%d quadrinhos com dados próprios (%d)" % [total, mm.instance_count])
	check(cloud.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra")
	var mat := cloud.material_override as ShaderMaterial
	check(mat != null, "um material de shader")
	var code := mat.shader.code
	for word in ["blend_premul_alpha", "unshaded", "fog_disabled", "depth_draw_never", "u_now"]:
		check(code.contains(word), "o shader tem %s" % word)
	check(code.contains("32.0 * (p.y + 0.14 - ground)"), "o torrão cai até o chão, mesmo quando a granada estoura no alto")
	check(not code.contains("TIME"), "o shader não usa o relógio dele (senão andaria na pausa)")

## As camadas novas: um anel de poeira por explosão, uns 12 torrões e a fumaça que fica uns 6 s.
func _test_layers() -> void:
	var counts: Array = cloud_script.COUNTS
	check(counts.size() == 6 and counts[cloud_script.RING] == 1, "um anel de poeira por explosão")
	check(counts[cloud_script.CLODS] == 12, "12 torrões de terra")
	check(cloud_script.PER_BLAST == counts.reduce(func(a: int, b: int) -> int: return a + b, 0), "PER_BLAST é a soma das camadas")
	check(cloud_script.MAX_LIFE >= 6.0 and cloud_script.MAX_LIFE <= 6.6, "vive o bastante para a fumaça de 6 s (%.1f)" % cloud_script.MAX_LIFE)

func _test_nothing_created_per_blast() -> void:
	_clear()
	var geometry := _count("GeometryInstance3D")
	var decals := _count("Decal")
	var mat := cloud.material_override
	for i in 10:
		fx.explosion(Vector3(i, 0, 0))
	check(_count("GeometryInstance3D") == geometry, "explodir não cria malha nem partícula nova (%d → %d)" % [geometry, _count("GeometryInstance3D")])
	check(_count("Decal") == decals + 10, "cada uma deixa a sua mancha no chão")
	check(cloud.material_override == mat, "o material é sempre o mesmo")

func _test_slots() -> void:
	_clear()
	blasts.set_process(false)
	for i in 6:
		fx.explosion(Vector3(i, 0, 1))
		_step(0.01)
	check(blasts.active_count() == 6, "seis ao mesmo tempo (%d)" % blasts.active_count())
	var seen := {}
	for i in 6:
		seen[blasts.slot_pos[i].x] = true
	check(seen.size() == 6, "cada uma na sua vaga")
	fx.explosion(Vector3(50, 0, 1))
	check(blasts.active_count() == 6 and blasts.slot_pos[0].x == 50.0, "a sétima toma a vaga da mais antiga")
	_step(0.01)
	fx.explosion(Vector3(60, 0, 1))
	check(blasts.slot_pos[1].x == 60.0, "a oitava toma a da segunda")
	blasts.set_process(true)

func _test_draw_order() -> void:
	var used := {}
	var last_of_layer := -1
	var total: int = cloud_script.MAX_BLASTS * cloud_script.PER_BLAST
	for layer in cloud_script.COUNTS.size():
		var first := 1000
		var last := -1
		for slot in 6:
			for i in cloud_script.COUNTS[layer]:
				var k: int = cloud_script.index(layer, slot, i)
				check_quiet(k >= 0 and k < total and not used.has(k), "índice %d repetido ou fora" % k)
				used[k] = true
				first = mini(first, k)
				last = maxi(last, k)
		check(first > last_of_layer, "a camada %d é desenhada depois da anterior" % layer)
		last_of_layer = last
	check(used.size() == total, "todos têm dono (%d de %d)" % [used.size(), total])

func check_quiet(cond: bool, msg: String) -> void:
	if not cond:
		check(false, msg)

func _test_age_and_expiry() -> void:
	_clear()
	blasts.set_process(false)
	var at := Vector3(3, 0, -2)
	fx.explosion(at)
	var box := cloud.custom_aabb
	check(cloud.visible and box.has_point(at + Vector3(6, 0, 0)) and box.has_point(at - Vector3(6, 0, 0)) and box.has_point(at + Vector3(0, 4, 0)), "a caixa de visão cobre faíscas e fumaça")
	for i in 58:
		_step(0.1)
	check(blasts.active_count() == 1 and cloud.visible, "aos 5,8 s ainda tem a fumaça que fica")
	_step(0.8)
	check(blasts.active_count() == 0 and not cloud.visible, "depois a vaga fica livre e nada é desenhado")
	blasts.set_process(true)

func _test_pause() -> void:
	_clear()
	fx.explosion(Vector3(0, 0, -5))
	await _frames(3)
	paused = true
	var clock: float = blasts.clock()
	var energy: float = _lights_on()[0].light_energy
	await _frames(10)
	check(blasts.clock() == clock and _lights_on()[0].light_energy == energy, "na pausa a explosão congela")
	paused = false
	await _frames(3)
	check(blasts.clock() > clock, "e volta a andar depois")

func _test_lights() -> void:
	_clear()
	blasts.set_process(false)
	var lights := blasts.find_children("*", "OmniLight3D", true, false)
	check(lights.size() == 3 and lights.all(func(l: OmniLight3D) -> bool: return not l.shadow_enabled), "três luzes reaproveitadas, sem sombra")
	var at := Vector3(2, 0, 2)
	fx.explosion(at)
	var on := _lights_on()
	check(on.size() == 1 and on[0].light_energy > 13.0 and on[0].light_energy <= 16.5, "um clarão forte no estouro")
	check(on[0].global_position.distance_to(at) < 2.0, "no lugar da explosão")
	var falling := true
	var before: float = on[0].light_energy
	for i in 8:
		_step(0.1)
		falling = falling and on[0].light_energy < before
		before = on[0].light_energy
	check(falling, "o clarão só apaga")
	_step(0.2)
	check(_lights_on().is_empty(), "e some antes de 1 s")
	for i in 5:
		fx.explosion(at)
	check(blasts.find_children("*", "OmniLight3D", true, false).size() == 3, "cinco explosões não criam luz nova")
	blasts.set_process(true)

func _test_warm_up() -> void:
	var decals := _count("Decal")
	var fresh: Node3D = cloud_script.new()
	main.world.add_child(fresh)
	var mesh := fresh.find_children("*", "MultiMeshInstance3D", true, false)[0] as MultiMeshInstance3D
	check(fresh.is_warming_up() and mesh.visible and fresh.slot_pos[0].y < -5.0, "ao abrir o jogo ensaia uma explosão debaixo do chão")
	for i in 7:
		fresh._process(0.1)
	check(not fresh.is_warming_up() and fresh.active_count() == 0 and not mesh.visible, "e o ensaio acaba sozinho")
	check(_count("Decal") == decals, "sem deixar mancha")
	fresh.free()

func _test_grenade_still_works() -> void:
	_clear()
	var decals := _count("Decal")
	main.explode(Vector3(12, 0, 12))
	check(_count("Decal") == decals + 1 and blasts.active_count() == 1, "a granada do jogo usa a nuvem e deixa a mancha")
