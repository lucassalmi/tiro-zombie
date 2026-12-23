extends "res://tools/tests/test_base.gd"
## A chuva (gotas e respingos): força por fase, mistura entre fases, nada no resgate e na cena final, para na pausa e na
## loja, volta certa depois de morrer, uma chamada de desenho por parte, área do tamanho da tela em volta do soldado,
## fim aos 20+10 s da fase 7 e sem MSAA na RX 400/500.
## Rodar com: --fixed-fps 60

const FORCE: Array[float] = [0.0, 0.0, 0.5, 0.5, 0.5, 0.8, 1.0]

var main: Node
var p: Player
var light: ArenaLighting
var rain: Node3D
var _msaa_seen := false # o MSAA ligou com a placa que não pode

func _frames(n: int) -> void:
	for i in n:
		p.health = p.max_health
		await process_frame
		if GraphicsSettings.msaa_broken and root.msaa_3d != Viewport.MSAA_DISABLED:
			_msaa_seen = true

func _seconds(s: float) -> void:
	await _frames(roundi(s * 60.0))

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
	_check_ground(when)

## O chão molha e seca junto com a força.
func _check_ground(when: String) -> void:
	var wet = main.arena.ground.material.get_shader_parameter("wet")
	var want := ArenaGround.wetness(rain.strength)
	check(wet != null and absf(float(wet) - want) < 0.001, "%s: chão com %s de molhado (esperava %.2f)" % [when, str(wet), want])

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
	_test_wet()
	_test_phases()
	_test_amounts()
	await _test_blend()
	await _test_pause_and_shop()
	await _test_bosses()
	await _test_rescue()
	await _test_area()
	await _test_dawn()
	await _test_rx580()
	await _test_death()
	finish()

func _test_parts() -> void:
	var parts := rain.find_children("*", "GeometryInstance3D", true, false)
	check(parts.size() == 2, "duas partes desenhadas (%d)" % parts.size())
	for n in ["Drops", "Splashes"]:
		var m := _part(n)
		check(m.multimesh.mesh.get_surface_count() == 1, "%s: uma chamada de desenho" % n)
		check(m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "%s: sem sombra" % n)

## Seco sem chuva, molhado já na chuva moderada, sempre mais quanto mais forte; sem reflexo de tela.
func _test_wet() -> void:
	check(ArenaGround.wetness(0.0) == 0.0 and is_equal_approx(ArenaGround.wetness(1.0), 1.0), "seco com 0, encharcado com 1")
	check(ArenaGround.wetness(0.5) > 0.5, "na chuva moderada o chão já está molhado (%.2f)" % ArenaGround.wetness(0.5))
	var last := 0.0
	for i in range(1, 11):
		var w := ArenaGround.wetness(i / 10.0)
		check(w > last, "mais força, mais molhado (%.1f)" % (i / 10.0))
		last = w
	var code: String = main.arena.ground.material.shader.code
	for bad in ["SCREEN_TEXTURE", "DEPTH_TEXTURE", "hint_screen", "hint_depth"]:
		check(not code.contains(bad), "o chão não usa %s" % bad)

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
	_check_force(0.0, "atalho direto no resgate")
	_clear()
	await _frames(200)
	_check_force(0.0, "resgate")
	check(DayCycle.hour(7)["rain"] == 1.0, "a tabela do DayCycle não foi mexida")
	main.start_ending()
	await _frames(120)
	_check_force(0.0, "cena final")
	main.start_phase(6)
	_check_force(0.8, "recomeçar depois do resgate")

## O chão que a tela mostra (os quatro cantos levados até o chão).
func _seen_ground() -> Rect2:
	var cam: Camera3D = main.cam
	var size := Vector2(root.size)
	var area := Rect2()
	var first := true
	for c in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var o := cam.project_ray_origin(c)
		var d := cam.project_ray_normal(c)
		var g := o - d * (o.y / d.y)
		var at := Vector2(g.x, g.z)
		area = Rect2(at, Vector2.ZERO) if first else area.expand(at)
		first = false
	return area

func _rain_area() -> Rect2:
	var mat := (_part("Drops").multimesh.mesh as PrimitiveMesh).material as ShaderMaterial
	var center: Vector2 = mat.get_shader_parameter("center")
	var box: Vector3 = mat.get_shader_parameter("box")
	return Rect2(center - Vector2(box.x, box.z) / 2.0, Vector2(box.x, box.z))

## Só há chuva no pedaço que a câmera mostra, com folga pequena, andando com o soldado.
func _check_area(when: String) -> void:
	var seen := _seen_ground()
	var area := _rain_area()
	check(area.encloses(seen.grow(0.5)), "%s: a chuva cobre a tela com folga (tela %s, chuva %s)" % [when, seen, area])
	check(area.size.x <= seen.size.x + 4.0 and area.size.y <= seen.size.y + 4.0,
			"%s: a folga é pequena (tela %s, chuva %s)" % [when, seen.size, area.size])

func _test_area() -> void:
	var before := root.size
	root.size = Vector2i(1600, 900)
	main.start_phase(7)
	_clear()
	check(_part("Drops").multimesh.instance_count <= 2000, "limite de gotas (%d)" % _part("Drops").multimesh.instance_count)
	check(_part("Splashes").multimesh.instance_count <= 800, "limite de respingos (%d)" % _part("Splashes").multimesh.instance_count)
	p.global_position = Vector3(0, 0, 6)
	await _seconds(2.0)
	_check_area("parado")
	var at := _rain_area().get_center()
	p.global_position = Vector3(-18, 0, -12)
	await _frames(3) # a câmera ainda está a caminho
	_check_area("a câmera correndo atrás")
	await _seconds(2.0)
	_check_area("em outro canto")
	var moved := _rain_area().get_center() - at
	check(moved.distance_to(Vector2(-18, -18)) < 2.0, "a chuva acompanha o soldado (andou %s)" % moved)
	p.global_position = Vector3(26, 0, 26)
	await _seconds(2.0)
	_check_area("no canto da arena")
	root.size = Vector2i(2100, 900) # tela mais larga que 16:9
	await _seconds(1.0)
	_check_area("tela larga")
	root.size = before
	p.global_position = Vector3(0, 0, 6)

## Fase 7: forte por 20 s de luta, some em mais 10 s.
func _test_dawn() -> void:
	main.start_at_shop(7)
	for i in 600:
		if main.shop_open:
			break
		await _frames(1)
	main.close_shop()
	_clear()
	await _seconds(Campaign.BREAK_TIME + 19.0) # a contagem não entra nos 20 s
	_check_force(1.0, "fase 7, 19 s de luta")
	await _seconds(6.0)
	check(rain.strength > 0.1 and rain.strength < 0.9, "aos 25 s, enfraquecendo (%.2f)" % rain.strength)
	await _seconds(5.5)
	_check_force(0.0, "aos 30 s")
	await _seconds(8.0)
	_check_force(0.0, "o resto da fase 7")
	main.start_rescue_test(0)
	_clear()
	await _seconds(3.0)
	_check_force(0.0, "resgate depois de parar")
	main.start_ending()
	await _seconds(2.0)
	_check_force(0.0, "cena final depois de parar")
	# a pausa não conta
	main.start_phase(7)
	_clear()
	await _seconds(10.0)
	paused = true
	await _seconds(25.0)
	paused = false
	await _seconds(9.0)
	_check_force(1.0, "19 s de jogo, com 25 s de pausa no meio")
	await _seconds(12.0)
	_check_force(0.0, "31 s de jogo")
	# recomeçar a fase conta de novo, mesmo no meio do sumiço
	main.start_phase(7)
	_clear()
	await _seconds(25.0)
	main.start_phase(7)
	_clear()
	_check_force(1.0, "fase 7 de novo")
	await _seconds(19.0)
	_check_force(1.0, "e conta os 20 s outra vez")
	await _seconds(6.0)
	main.start_phase(6)
	_clear()
	await _seconds(12.0)
	_check_force(0.8, "trocar de fase no meio do sumiço")
	# morto, a conta para
	main.start_phase(7)
	_clear()
	await _seconds(10.0)
	p.dead = true
	await _seconds(25.0)
	_check_force(1.0, "morto, a conta para")
	p.dead = false

## RX 400/500: com chuva, nunca MSAA.
func _test_rx580() -> void:
	GraphicsSettings.msaa_broken = true
	for q in [GraphicsSettings.Quality.ALTA, GraphicsSettings.Quality.BAIXA]:
		GraphicsSettings.apply(q, root, light, p.flashlight)
		for n in range(3, 8):
			main.start_phase(n)
			_clear()
			await _frames(5)
		main.start_at_shop(6)
		for i in 600:
			if main.shop_open:
				break
			await _frames(1)
		main.close_shop()
		_clear()
		await _seconds(Campaign.BREAK_TIME + 1.0)
		main.start_phase(7)
		_clear()
		await _seconds(31.0)
		paused = true
		await _frames(10)
		paused = false
		main.start_phase(5)
		_clear()
		p.dead = true
		await _frames(30)
		p.dead = false
		check(not _msaa_seen and root.msaa_3d == Viewport.MSAA_DISABLED, "RX 580, qualidade %d: MSAA nunca ligou" % q)
	GraphicsSettings.msaa_broken = false
	GraphicsSettings.apply(GraphicsSettings.Quality.ALTA, root, light, p.flashlight)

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
