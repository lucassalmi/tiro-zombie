extends SceneTree
## Base dos testes automáticos (rodam sem janela).
## Uso: godot --headless --path . -s res://tools/tests/<teste>.gd
## Código de saída 0 = passou, 1 = alguma verificação falhou.

var _failures: Array[String] = []
var _checks := 0

## Os testes rodam o mais rápido que der (a trava de 60 do jogo é testada à parte).
func _init() -> void:
	GraphicsSettings.capped = false
	MainMenu.done = true # os testes começam direto no jogo (o menu tem o teste dele)

func check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		printerr("FALHOU: " + msg)

## A cor média de uma imagem (um ponto a cada 4).
func mean_color(img: Image) -> Color:
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in range(0, img.get_height(), 4):
		for x in range(0, img.get_width(), 4):
			sum += img.get_pixel(x, y)
			n += 1
	return sum / float(n)

func finish() -> void:
	if _failures.is_empty():
		print("OK: %d verificações" % _checks)
		quit(0)
	else:
		print("FALHAS: %d de %d verificações" % [_failures.size(), _checks])
		quit(1)
