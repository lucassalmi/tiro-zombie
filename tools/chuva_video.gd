extends SceneTree
# Vídeo com o som do jogo para o dono ouvir a chuva: fase 3, a virada da 5 para a 6 e a parada da fase 7, com passos
# e alguns tiros no meio.
# Uso: godot --path . --windowed --resolution 1280x720 --write-movie <saida.avi> --fixed-fps 60 -s res://tools/chuva_video.gd
# (precisa de janela; dura uns 52 s)

const HERE := Vector3(0, 0, 6)

var main: Node
var p: Player
var label: Label
var t := 0.0 # s do trecho

func _initialize() -> void:
	seed(7)
	GraphicsSettings.capped = false
	MainMenu.done = true
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	main.best_path = "user://teste_chuva_video.txt" # nunca o recorde de verdade
	root.add_child(main)
	current_scene = main
	p = main.player
	await process_frame
	TestImmortal.set_on(p, true)
	var layer := CanvasLayer.new()
	layer.layer = 30
	root.add_child(layer)
	label = Label.new()
	label.position = Vector2(30, 660)
	label.add_theme_font_size_override("font_size", 30)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)

	_start(3)
	await _play("FASE 3 - chuva moderada", 13.0)
	_start(5)
	await _play("FASE 5 - chuva moderada", 4.0)
	main.arena.lighting.go_to_hour(6, Campaign.BREAK_TIME) # a mesma troca da contagem entre fases
	await _play("virando para a FASE 6", Campaign.BREAK_TIME)
	await _play("FASE 6 - chuva forte", 6.0)
	_start(7)
	main._rain_t = main.RAIN_HOLD_TIME - 6.0 # pula o começo da luta: faltam 6 s para começar a parar
	await _play("FASE 7 - chuva forte", 6.0)
	await _play("FASE 7 - parando", main.RAIN_FADE_TIME)
	await _play("FASE 7 - só o gotejar", RainSound.TAIL_TIME)
	await _play("FASE 7 - silêncio", 3.0)
	quit()

## A fase com poucos infectados longe (a horda não vem: o que importa é ouvir).
func _start(phase: int) -> void:
	main.start_phase(phase)
	main.pending = 0
	for z in get_nodes_in_group("zombies"):
		z.remove_from_group("zombies")
		z.queue_free()
	p.global_position = HERE

## `seconds` de jogo: anda, corre com Shift, para e dá rajadas curtas.
func _play(title: String, seconds: float) -> void:
	label.text = title
	var from := t
	while t < from + seconds:
		var k := fmod(t, 8.0) # o ciclo: ouvir parado, andar, atirar, correr
		_hold("move_left", k >= 1.5 and k < 2.8)
		_hold("move_right", (k >= 2.8 and k < 4.1) or (k >= 5.6 and k < 6.6))
		_hold("sprint", k >= 5.6 and k < 6.6)
		_hold("shoot", k >= 4.4 and k < 5.2)
		_hold("move_up", k >= 6.6 and k < 7.1)
		_hold("move_down", k >= 7.1 and k < 7.6)
		p.stamina = 100.0
		main.auto_aim = p.global_position + Vector3(0, Player.GUN_HEIGHT, -8)
		await process_frame
		t += 1.0 / 60.0

func _hold(action: String, on: bool) -> void:
	if on == Input.is_action_pressed(action):
		return
	if on:
		Input.action_press(action)
	else:
		Input.action_release(action)
