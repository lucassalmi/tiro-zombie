extends "res://tools/tests/test_base.gd"
## O HUD do resgate: o texto da fita, as letras que cabem, e a seta amarela que mostra a porta do helicóptero.
## Rodar com: --fixed-fps 60

const CAM_OFFSET := Vector3(0.0, 14.5, 8.0) # a câmera do jogo (main.CAM_OFFSET), olhando para o soldado
const SIZES: Array[Vector2] = [Vector2(1600, 900), Vector2(1280, 1024), Vector2(1024, 768)]

var cam: Camera3D

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900) # sem janela a tela é um quadradinho: o "está na tela" precisa do formato de verdade
	cam = Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	_test_tape()
	_test_long_texts()
	_test_arrow_on_screen()
	_test_arrow_door_near_top()
	_test_arrow_off_screen()
	_test_arrow_behind()
	_test_arrow_never_on_hud()
	finish()

func _aim_cam(soldier: Vector3) -> void:
	cam.global_position = soldier + CAM_OFFSET
	cam.look_at(soldier)

func _rescue_camp() -> Campaign:
	var camp := Campaign.new()
	camp.start(Phases.count())
	camp.skip_to_rescue()
	return camp

func _test_tape() -> void:
	var camp := _rescue_camp()
	check(camp.state == "rescue", "a campanha está no resgate")
	check(RescueRules.tape_text(camp) == "" and HudTape.row_numbers(camp) == [7, 250, 250], "nos 2 primeiros segundos a fita mostra 7, 250, 250 (%s)" % str(HudTape.row_numbers(camp)))
	camp.rescue_left = 57.9
	check(RescueRules.tape_text(camp) != "", "depois dos 2 s a fita muda de texto")
	camp.rescue_left = 40.0
	check(RescueRules.tape_text(camp) == "RESGATE · 0:40", "com 40 s: RESGATE · 0:40 (%s)" % RescueRules.tape_text(camp))
	camp.land()
	check(RescueRules.tape_text(camp) == "CORRA PARA O HELICÓPTERO", "pousado: CORRA PARA O HELICÓPTERO")
	camp.state = "fight"
	check(RescueRules.tape_text(camp) == "", "fora do resgate a fita é a de sempre")

func _test_long_texts() -> void:
	var st := HudStyle.stencil()
	for vs in SIZES:
		var s := HudStyle.scale_for(vs)
		var size := HudTape.rescue_size(vs, RescueRules.RUN_TEXT)
		var w := st.get_string_size(RescueRules.RUN_TEXT, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		check(w <= HudTape.tape_rect(vs).size.x * 0.9 + 0.5, "%s: CORRA PARA O HELICÓPTERO cabe na fita (%.0f de %.0f px, letra %d)" % [str(vs), w, HudTape.tape_rect(vs).size.x * 0.9, size])
		var long_text := RescueRules.death_text(0.0, true)
		var fs := HudScreens.fit_size(st, long_text, roundi(22.0 * s), vs.x * 0.92)
		var fw := st.get_string_size(long_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		check(fw <= vs.x * 0.92 + 0.5, "%s: a frase longa da morte cabe (%.0f de %.0f px, letra %d)" % [str(vs), fw, vs.x * 0.92, fs])
	var short_size := HudScreens.fit_size(st, "RESGATE · FALTAVAM 23s", 22, 1600.0 * 0.92)
	check(short_size == 22, "em 1600x900 a frase curta da morte não diminui (%d)" % short_size)
	check(HudScreens.death_subtitle_of(_landed_camp()) == RescueRules.death_text(0.0, true), "no resgate o subtítulo da morte é o do resgate")

func _landed_camp() -> Campaign:
	var camp := _rescue_camp()
	camp.rescue_left = 0.0
	camp.land()
	return camp

func _test_arrow_on_screen() -> void:
	var vs := Vector2(1600, 900)
	var s := HudStyle.scale_for(vs)
	var soldier := Vector3(0, 0, 0)
	_aim_cam(soldier)
	var base := cam.unproject_position(soldier)
	var lo := INF
	var hi := -INF
	for i in 120:
		var t := float(i) / 120.0 * TAU / HudArrow.BOB_SPEED
		var info := HudArrow.place(vs, cam, soldier, t)
		check(info["on_screen"], "o alvo no meio da tela está na tela")
		var pos: Vector2 = info["pos"]
		check(pos.y < base.y, "a seta fica acima do ponto")
		check(absf(wrapf(info["angle"] - PI * 0.5, -PI, PI)) < 0.01, "e aponta para baixo")
		lo = minf(lo, pos.y)
		hi = maxf(hi, pos.y)
	check(hi - lo > HudArrow.BOB * s and hi - lo <= 2.0 * HudArrow.BOB * s + 0.01, "o balanço vai até %.0f px para cada lado (%.1f px de variação)" % [HudArrow.BOB * s, hi - lo])

## A porta no alto da tela, sob a fita: a seta fica presa embaixo dela e tem de apontar para cima, para a porta.
func _test_arrow_door_near_top() -> void:
	var vs := Vector2(1600, 900)
	var soldier := Vector3(0, 0, 0)
	_aim_cam(soldier)
	var seen := 0
	for i in 60:
		var target := soldier + Vector3(0, 0, -4.0 - 0.1 * i)
		var info := HudArrow.place(vs, cam, target, 0.0)
		if not info["on_screen"]:
			continue
		var at := cam.unproject_position(target)
		var pos: Vector2 = info["pos"]
		if pos.y > at.y:
			seen += 1
			var dir := Vector2.from_angle(info["angle"])
			check(dir.dot((at - pos).normalized()) > 0.9, "a seta abaixo da porta (y %.0f, porta %.0f) aponta para ela (%.0f°)" % [pos.y, at.y, rad_to_deg(info["angle"])])
	check(seen > 0, "a prova pegou o caso da porta no alto da tela (%d)" % seen)

func _test_arrow_off_screen() -> void:
	var vs := Vector2(1600, 900)
	var soldier := Vector3(0, 0, 0)
	_aim_cam(soldier)
	var info := HudArrow.place(vs, cam, soldier + Vector3(60, 0, 0), 0.0)
	var pos: Vector2 = info["pos"]
	check(not info["on_screen"], "alvo à direita, fora da tela")
	check(pos.x > vs.x * 0.85 and absf(rad_to_deg(wrapf(info["angle"], -PI, PI))) < 10.0, "a seta na beira direita, apontando para a direita (%s, %.0f°)" % [str(pos), rad_to_deg(info["angle"])])
	var left := HudArrow.place(vs, cam, soldier + Vector3(-60, 0, 0), 0.0)
	check(left["pos"].x < vs.x * 0.15 and absf(absf(rad_to_deg(left["angle"])) - 180.0) < 10.0, "e à esquerda para a esquerda")

func _test_arrow_behind() -> void:
	var vs := Vector2(1600, 900)
	var soldier := Vector3(0, 0, -20)
	_aim_cam(soldier)
	for z in [24.0, 10.0]:
		var info := HudArrow.place(vs, cam, Vector3(0, 0, z), 0.0)
		var pos: Vector2 = info["pos"]
		var deg := rad_to_deg(wrapf(info["angle"], -PI, PI))
		check(not info["on_screen"], "alvo atrás da câmera (z = %.0f): fora da tela" % z)
		check(pos.y > vs.y * 0.5 and absf(deg - 90.0) < 15.0, "a seta na beira de baixo, apontando para baixo (z = %.0f: %s, %.0f°)" % [z, str(pos), deg])

func _test_arrow_never_on_hud() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for vs in SIZES:
		_aim_cam(Vector3(3, 0, -4))
		var rect := HudArrow.safe_rect(vs)
		var tape := HudTape.tape_rect(vs)
		var bad := 0
		for i in 200:
			var a := rng.randf() * TAU
			var r := rng.randf_range(2.0, 70.0)
			var info := HudArrow.place(vs, cam, Vector3(3, 0, -4) + Vector3(cos(a), 0, sin(a)) * r, rng.randf() * 10.0)
			var pos: Vector2 = info["pos"]
			if not rect.grow(0.5).has_point(pos) or tape.has_point(pos):
				bad += 1
		check(bad == 0, "%s: em 200 alvos a seta nunca cai fora do retângulo seguro nem na fita (%d ruins)" % [str(vs), bad])
		check(rect.size.x > 0.0 and rect.size.y > 0.0, "%s: o retângulo seguro existe (%s)" % [str(vs), str(rect)])
