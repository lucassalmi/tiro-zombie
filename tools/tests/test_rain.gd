extends "res://tools/tests/test_base.gd"
## A chuva (gotas e respingos): força por fase, mistura entre fases, nada no resgate e na cena final, para na pausa e na
## loja, volta certa depois de morrer, uma chamada de desenho por parte.
## Rodar com: --fixed-fps 60

const FORCE: Array[float] = [0.0, 0.0, 0.5, 0.5, 0.5, 0.8, 1.0]

var main: Node
var p: Player
var light: ArenaLighting
var rain: Node3D

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame

func _new_main() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_chuva.txt" # nunca o recorde de verdade
	root.add_child(main)
	p = main.player
	light = main.arena.lighting
	rain = light.get_node_or_null("Rain")
	await _frames(5)

func _clear() -> void:
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()

func _part(n: String) -> MultiMeshInstance3D:
	return rain.get_node(n) as MultiMeshInstance3D

func _shown(n: String) -> int:
	var m := _part(n)
	return m.multimesh.visible_instance_count if m.is_visible_in_tree() else 0

## Força e desenho batem: com 0, nada na tela.
func _check_force(v: float, when: String) -> void:
	check(absf(rain.strength - v) < 0.001, "%s: força %.2f (esperava %.2f)" % [when, rain.strength, v])
	if v == 0.0:
		check(not rain.visible and _shown("Drops") == 0 and _shown("Splashes") == 0, "%s: nada desenhado" % when)
	else:
		check(rain.visible and _shown("Drops") > 0 and _shown("Splashes") > 0, "%s: gotas e respingos na tela" % when)

func _initialize() -> void:
	await process_frame
	for i in DayCycle.HOURS.size():
		check(DayCycle.HOURS[i].get("rain", -1.0) == FORCE[i], "tabela, fase %d: chuva %s" % [i + 1, str(DayCycle.HOURS[i].get("rain"))])
	await _new_main()
	check(rain != null, "a arena cria a chuva")
	if rain == null:
		finish()
		return
	_test_parts()
	_test_phases()
	_test_amounts()
	await _test_blend()
	await _test_pause_and_shop()
	await _test_bosses()
	await _test_rescue()
	await _test_death()
	finish()

func _test_parts() -> void:
	var parts := rain.find_children("*", "GeometryInstance3D", true, false)
	check(parts.size() == 2, "duas partes desenhadas (%d)" % parts.size())
	for n in ["Drops", "Splashes"]:
		var m := _part(n)
		check(m.multimesh.mesh.get_surface_count() == 1, "%s: uma chamada de desenho" % n)
		check(m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: sem sombra" % n)

func _test_phases() -> void:
	for n in range(1, 8):
		main.start_phase(n)
		_check_force(FORCE[n - 1], "fase %d" % n)

func _test_amounts() -> void:
	main.start_phase(3)
	var moderate := _shown("Drops")
	main.start_phase(6)
	var strong := _shown("Drops")
	main.start_phase(7)
	var top := _shown("Drops")
	check(moderate < strong and strong < top, "mais gotas quanto mais forte (%d, %d, %d)" % [moderate, strong, top])
	GraphicsSettings.apply(GraphicsSettings.Quality.BAIXA, root, light, p.flashlight)
	check(_shown("Drops") < top and _shown("Drops") > 0, "o DESEMPENHO usa menos gotas (%d de %d)" % [_shown("Drops"), top])
	GraphicsSettings.apply(GraphicsSettings.Quality.ALTA, root, light, p.flashlight)
	check(_shown("Drops") == top, "de volta à ALTA, todas")

## Na contagem entre fases a chuva entra aos poucos, sem salto.
func _test_blend() -> void:
	main.start_at_shop(3)
	_check_force(0.0, "loja antes da fase 3")
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	await _frames(180)
	check(rain.strength > 0.05 and rain.strength < 0.45, "no meio da contagem, chuva entrando (%.2f)" % rain.strength)
	var before: float = rain.strength
	var jump := 0.0
	for i in 200:
		await _frames(1)
		jump = maxf(jump, absf(rain.strength - before))
		before = rain.strength
	check(jump < 0.01, "sem salto (%.4f por quadro)" % jump)
	_check_force(0.5, "fim da contagem")
	_clear()

func _test_pause_and_shop() -> void:
	main.start_phase(3)
	await _frames(10)
	var t: float = rain.clock
	await _frames(10)
	check(rain.clock > t, "o relógio das gotas anda")
	paused = true
	t = rain.clock
	await _frames(30)
	check(rain.clock == t, "o Esc para as gotas")
	paused = false
	_clear()
	main.open_shop()
	t = rain.clock
	await _frames(30)
	check(rain.clock == t, "a loja para as gotas")
	main.close_shop()
	await _frames(5)
	_clear()

func _test_bosses() -> void:
	for n in [3, 6]:
		main.start_boss_test(n)
		await _frames(30)
		_check_force(FORCE[n - 1], "chefe da fase %d" % n)
		_clear()

func _test_rescue() -> void:
	main.start_phase(7)
	_check_force(1.0, "fase 7")
	main.start_rescue_test(0)
	_clear()
	await _frames(200)
	_check_force(0.0, "resgate")
	check(DayCycle.hour(7)["rain"] == 1.0, "a tabela do DayCycle não foi mexida")
	main.start_ending()
	await _frames(120)
	_check_force(0.0, "cena final")
	main.start_phase(6)
	_check_force(0.8, "recomeçar depois do resgate")

## Morrer e apertar Enter: a cena nova está na loja com a hora da fase anterior; ao fechar, a chuva da fase certa.
func _test_death() -> void:
	main.start_phase(6)
	Checkpoint.save(6, main)
	current_scene = main
	var old := main
	var redirect := func(n: Node) -> void:
		if n.scene_file_path == "res://scenes/main.tscn":
			n.best_path = "user://teste_chuva.txt"
	node_added.connect(redirect)
	p.take_damage(1.0e9)
	for i in 3:
		await process_frame
	Input.action_press("restart")
	await process_frame
	await process_frame
	Input.action_release("restart")
	for i in 20:
		await process_frame
	node_added.disconnect(redirect)
	check(not is_instance_valid(old) and current_scene != null, "Enter recomeça")
	if current_scene == null:
		return
	main = current_scene
	p = main.player
	light = main.arena.lighting
	rain = light.get_node("Rain")
	var phase: int = main.campaign.phase
	_check_force(FORCE[phase - 2], "depois de morrer, na loja antes da fase %d" % phase)
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	await _frames(372)
	_check_force(FORCE[phase - 1], "e na fase %d" % phase)
	main.queue_free()
	await process_frame
