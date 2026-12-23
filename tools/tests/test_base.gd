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

## Camuflado de selva (cores da foto do Lucas): verde-oliva na frente, marrom apagado, areia e quase preto, sem
## azul nem laranja. Conta só os pontos com cor: metal cinza e fundo da textura ficam de fora.
func check_jungle_camo(texture: Texture2D, label: String) -> void:
	check(texture != null, label + ": tem textura")
	if texture == null:
		return
	var img := texture.get_image()
	if img.is_compressed():
		img.decompress()
	var lums: Array = []
	var sum := Color(0, 0, 0, 0)
	var n := {"oliva": 0, "marrom": 0, "areia": 0, "preto": 0, "azul": 0, "laranja": 0}
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			var mx := maxf(c.r, maxf(c.g, c.b))
			var sat := (mx - minf(c.r, minf(c.g, c.b))) / maxf(mx, 0.001)
			if c.a < 0.5 or sat < 0.12:
				continue
			var l := c.get_luminance()
			lums.append(l)
			sum += c
			n["oliva"] += int(c.g > c.r * 1.05 and c.g > c.b * 1.2)
			n["marrom"] += int(c.r > c.g * 1.08)
			n["areia"] += int(l > 0.36)
			n["preto"] += int(l < 0.13)
			n["azul"] += int(c.b > c.r * 1.15 and c.b > c.g * 1.1 and sat > 0.25)
			n["laranja"] += int(c.r > 0.35 and c.r > c.g * 1.35 and c.g > c.b * 1.15)
	check(lums.size() > 1000, "%s: tem tinta com cor (%d pontos)" % [label, lums.size()])
	if lums.is_empty():
		return
	var total := float(lums.size())
	var mean := sum / total
	lums.sort()
	var spread: float = lums[int(total * 0.9)] - lums[int(total * 0.1)]
	check(mean.g > mean.r and mean.g > mean.b, "%s: o verde domina (média %.2f %.2f %.2f)" % [label, mean.r, mean.g, mean.b])
	for tone in [["oliva", 0.25], ["marrom", 0.06], ["areia", 0.02], ["preto", 0.04]]:
		check(n[tone[0]] / total >= tone[1], "%s: tem o tom %s (%.1f%%)" % [label, tone[0], 100.0 * n[tone[0]] / total])
	check(spread >= 0.08 and spread <= 0.45, "%s: as manchas aparecem sem exagero (diferença %.2f)" % [label, spread])
	check(n["azul"] / total < 0.005, "%s: nada azul (%.2f%%)" % [label, 100.0 * n["azul"] / total])
	check(n["laranja"] / total < 0.01, "%s: nada laranja (%.2f%%)" % [label, 100.0 * n["laranja"] / total])

## O material de nome dado num modelo já instanciado (null se não houver).
func material_named(model: Node, wanted: String) -> BaseMaterial3D:
	for node in model.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(s)
			if mat != null and mat.resource_name == wanted:
				return mat as BaseMaterial3D
	return null

func finish() -> void:
	if _failures.is_empty():
		print("OK: %d verificações" % _checks)
		quit(0)
	else:
		print("FALHAS: %d de %d verificações" % [_failures.size(), _checks])
		quit(1)
