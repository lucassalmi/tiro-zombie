extends "res://tools/tests/test_base.gd"
## Testa os vaga-lumes: pequenos insetos que voam em volta das luzes do meio, acendendo e apagando.
## Rodar com: --fixed-fps 60
## (Sem janela o MultiMesh não guarda posições: o teste lê o que o script mostra, em "shown".)

var main: Node

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	await process_frame
	var light: ArenaLighting = main.arena.lighting
	light.set_hour(4)
	var f: Fireflies = light.fireflies
	var total := ArenaLayout.CENTER_LIGHTS.size() * Fireflies.PER_LIGHT
	check(f != null and f.multimesh.instance_count == total, "%d insetos em volta das luzes do meio" % total)
	check(f.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "sem sombra")
	check(f.find_children("*", "CollisionObject3D", true, false).is_empty(), "sem colisão")

	_check_flight(f, total)
	_check_blink(f, total)
	await _check_on_screen(light, f)

	main.queue_free()
	await process_frame
	finish()

## Ficam perto da luz deles, na altura das pessoas, e não voam em linha reta.
func _check_flight(f: Fireflies, total: int) -> void:
	var away := 0
	var out_of_height := 0
	var straight := 0
	for i in total:
		var c: Vector3 = ArenaLayout.CENTER_LIGHTS[i / Fireflies.PER_LIGHT]
		for k in 600: # um minuto, de 0,1 em 0,1 s
			var p := f.position_at(i, k * 0.1)
			if absf(p.x - c.x) > 6.0 or absf(p.z - c.z) > 6.0:
				away += 1
			if p.y < 0.3 or p.y > 2.8:
				out_of_height += 1
		var path := 0.0
		for k in 80:
			path += f.position_at(i, (k + 1) * 0.1).distance_to(f.position_at(i, k * 0.1))
		if f.position_at(i, 8.0).distance_to(f.position_at(i, 0.0)) > path * 0.8:
			straight += 1
	check(away == 0, "ficam a até 6 m da luz deles (%d fora)" % away)
	check(out_of_height == 0, "voam entre 0,3 e 2,8 m de altura (%d fora)" % out_of_height)
	check(straight <= total / 8, "voo com voltas, não em linha reta (%d retos)" % straight)

## A barriga acende e apaga, cada um no seu tempo.
func _check_blink(f: Fireflies, total: int) -> void:
	var blinking := 0
	for i in total:
		var lo := 1.0
		var hi := 0.0
		for k in 100:
			var g := f.glow_at(i, k * 0.1)
			lo = minf(lo, g)
			hi = maxf(hi, g)
		if lo < 0.3 and hi > 0.8:
			blinking += 1
	check(blinking == total, "todos acendem e apagam (%d de %d)" % [blinking, total])
	var together := range(total).map(func(i: int) -> float: return f.glow_at(i, 1.0))
	check(together.max() - together.min() > 0.5, "não piscam todos juntos")

## No jogo: andam de noite, param com o Esc e somem de dia.
func _check_on_screen(light: ArenaLighting, f: Fireflies) -> void:
	await process_frame
	var before := f.shown.duplicate()
	await _frames(60)
	var still_count := 0
	for i in before.size():
		if f.shown[i].distance_to(before[i]) < 0.02:
			still_count += 1
	check(f.visible and still_count <= 1, "de noite estão na tela e voando (%d parados)" % still_count)

	paused = true
	var frozen := f.shown.duplicate()
	await _frames(30)
	check(f.shown == frozen, "Esc congela os insetos")
	paused = false

	light.set_hour(1)
	var hidden := f.shown.duplicate()
	await _frames(30)
	check(not f.visible and f.shown == hidden, "de dia somem (e não gastam conta)")
