extends "res://tools/tests/test_base.gd"
## O mato pega fogo no molotov: queima no círculo, fica queimado, não muda as chamadas de desenho.
## Rodar com: --fixed-fps 60

const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_mato_fogo.txt" # nunca o recorde de verdade

var main: Node
var veg: ArenaVegetation

func _initialize() -> void:
	await process_frame
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	main.best_path = TMP
	root.add_child(main)
	current_scene = main
	await _frames(20)
	veg = main.arena.vegetation
	if not veg.has_method("burn_circle"):
		check(false, "o mato sabe queimar (burn_circle)")
		finish()
		return
	main.start_phase(1)
	main.pending = 0
	var drawn := _plants()
	var spot: Vector3 = Vector3.ZERO # o ponto aberto com mais mato
	var most := 0
	for t in veg._tufts:
		var at: Vector3 = t["at"]
		var n := _near(at, Molotov.FIRE_RADIUS)
		if n > most and not ArenaLayout.is_blocked(at, Molotov.FIRE_RADIUS):
			most = n
			spot = at
	check(veg.burnt_grass() == 0, "começa tudo verde")
	main.break_molotov(spot)
	check(veg.burnt_grass() == most and most > 0, "pegam só as plantas do círculo (%d de %d)" % [veg.burnt_grass(), most])
	check(veg.burn_circle(spot, Molotov.FIRE_RADIUS) == 0, "o que já queimou não pega de novo")
	check(_plants().size() == drawn.size(), "mesmas chamadas de desenho (%d)" % drawn.size())
	var shared := true
	for node: MultiMeshInstance3D in _plants():
		shared = shared and node.material_override == drawn[0].material_override and node.material_override != null
	check(shared, "todo o mato usa o mesmo material")
	var shader: Shader = (drawn[0].material_override as ShaderMaterial).shader
	check(RenderingServer.get_shader_parameter_list(shader.get_rid()).size() > 0, "o shader do mato compila")
	var before: float = veg.fire_clock()
	paused = true
	await _frames(20)
	check(is_equal_approx(veg.fire_clock(), before), "na pausa o mato não queima")
	paused = false
	await _frames(20)
	check(veg.fire_clock() > before, "solto, o relógio do mato anda")
	main.open_shop()
	check(veg.burnt_grass() == most and veg.fire_clock() > before + 4.0, "na loja continua queimado e a brasa termina")
	main.close_shop()
	veg.hide_grass_near(spot, Molotov.FIRE_RADIUS)
	veg.restore_grass()
	check(veg.burnt_grass() == most, "a terra se abrindo e fechando não devolve o verde")
	main.start_phase(2)
	check(veg.burnt_grass() == 0, "trocar de fase pelos testes devolve o mato verde")
	DirAccess.remove_absolute(TMP)
	finish()

func _near(at: Vector3, radius: float) -> int:
	var n := 0
	for t in veg._tufts:
		var o: Vector3 = t["at"]
		n += int(Vector2(o.x - at.x, o.z - at.z).length() < radius)
	return n

func _plants() -> Array:
	return veg.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)

func _frames(n: int) -> void:
	for i in n:
		await process_frame
