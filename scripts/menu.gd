class_name MapMenu
extends Control
## Tela de escolha do mapa, no mesmo estilo do HUD: dois cartões, um por mapa.
## Setas ou A/D (ou 1/2, ou o mouse) para escolher; ENTER ou clique para começar.

signal chosen(id: String)

const CARD_W := 380.0
const CARD_H := 250.0
const CARD_GAP := 36.0
const CARD_TOP := 0.34 # altura dos cartões, em fração da tela
const CARD_PAD := 20.0
const TITLE_SIZE := 24.0 # diminui sozinho se o nome do mapa não couber
const THUMB := 104.0 # lado do desenho do pátio dentro do cartão
const BACK := Color(0.015, 0.018, 0.024)
const CARD_BACK := Color(0.07, 0.075, 0.085, 0.92)
const CARD_BACK_ON := Color(0.14, 0.11, 0.03, 0.95)

var _index := 0
var _t := 0.0
var _ids: Array[String] = []
var _done := false ## já confirmou: ignora o resto dos cliques e teclas
var _last_mouse := Vector2(-1, -1) ## o mouse só manda enquanto está se mexendo

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ids.assign(ArenaLayout.MAP_IDS)
	var i := _ids.find(Main.chosen_map)
	_index = maxi(0, i)

## Retângulo do cartão de cada mapa (também usado para saber onde o mouse está).
func card_rect(i: int) -> Rect2:
	var vs := get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var w := CARD_W * s
	var h := CARD_H * s
	var gap := CARD_GAP * s
	var total := w * _ids.size() + gap * (_ids.size() - 1)
	var x := (vs.x - total) * 0.5 + i * (w + gap)
	return Rect2(x, vs.y * CARD_TOP, w, h)

func _process(delta: float) -> void:
	_t += delta
	# o cartão sob o mouse só é marcado se o mouse se mexeu: parado em cima de um cartão,
	# ele não pode desfazer o que as setas e os números escolheram
	var mouse := get_viewport().get_mouse_position()
	if mouse != _last_mouse:
		_last_mouse = mouse
		for i in _ids.size():
			if card_rect(i).has_point(mouse):
				_index = i
	queue_redraw()

func _input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed("move_right"):
		_index = (_index + 1) % _ids.size()
	elif event.is_action_pressed("move_left"):
		_index = (_index - 1 + _ids.size()) % _ids.size()
	elif event.is_action_pressed("weapon_1"):
		_index = 0
	elif event.is_action_pressed("weapon_2"):
		_index = mini(1, _ids.size() - 1)
	elif event.is_action_pressed("restart") or event.is_action_pressed("slide"):
		_confirm()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			for i in _ids.size():
				if card_rect(i).has_point(mb.position):
					_index = i
					_confirm()
					return

## Manda o mapa escolhido uma vez só: o jogo monta o mundo aqui dentro e a tela
## ainda fica um quadro na árvore, então um segundo clique não pode entrar.
func _confirm() -> void:
	if _done:
		return
	_done = true
	get_viewport().set_input_as_handled()
	chosen.emit(_ids[_index])

func _draw() -> void:
	var vs := get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var st := HudStyle.stencil()
	var lb := HudStyle.label()
	draw_rect(Rect2(Vector2.ZERO, vs), BACK)

	HudStyle.text(self, st, Vector2(0, vs.y * 0.17), "TIRO ZOMBIE", roundi(58.0 * s), HudStyle.RED, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	HudStyle.text(self, lb, Vector2(0, vs.y * 0.17 + 30.0 * s), "ZONA DE QUARENTENA · ESCOLHA O MAPA", roundi(14.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.75), HORIZONTAL_ALIGNMENT_CENTER, vs.x)

	for i in _ids.size():
		_draw_card(i, s, st, lb)

	var dica := "SETAS OU MOUSE PARA ESCOLHER · ENTER PARA COMEÇAR"
	HudStyle.text(self, lb, Vector2(0, vs.y * 0.86), dica, roundi(13.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.6), HORIZONTAL_ALIGNMENT_CENTER, vs.x)

func _draw_card(i: int, s: float, st: Font, lb: Font) -> void:
	var r := card_rect(i)
	var on := i == _index
	var info := ArenaLayout.map_info(_ids[i])
	draw_rect(r, CARD_BACK_ON if on else CARD_BACK)
	var pulse := 0.75 + 0.25 * sin(_t * 4.0)
	var border := Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, pulse) if on else Color(1, 1, 1, 0.14)
	draw_rect(r, border, false, (2.5 if on else 1.0) * s)
	# faixa de quarentena no alto do cartão marcado
	if on:
		draw_rect(Rect2(r.position, Vector2(r.size.x, 5.0 * s)), HudStyle.YELLOW)

	var pad := CARD_PAD * s
	var largura := r.size.x - pad * 2.0
	var cream := HudStyle.CREAM if on else Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.7)
	HudStyle.text(self, lb, r.position + Vector2(pad, 34.0 * s), "MAPA %d" % (i + 1), roundi(11.0 * s), Color(HudStyle.CREAM.r, HudStyle.CREAM.g, HudStyle.CREAM.b, 0.55))
	var nome: String = info["nome"]
	var ts := _fit(st, nome, TITLE_SIZE * s, largura)
	HudStyle.text(self, st, r.position + Vector2(pad, 66.0 * s), nome, ts, cream)
	var rule := r.position + Vector2(pad, 76.0 * s)
	draw_line(rule, rule + Vector2(largura, 0), Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, 0.8 if on else 0.3), 1.0 * s)
	var ds := _fit(lb, info["linha"], 11.0 * s, largura)
	HudStyle.text(self, lb, r.position + Vector2(pad, 96.0 * s), info["linha"], ds, Color(HudStyle.YELLOW.r, HudStyle.YELLOW.g, HudStyle.YELLOW.b, 0.85 if on else 0.45))
	_draw_thumb(r, s, on, _ids[i])

## Maior tamanho de letra (até o pedido) em que o texto cabe na largura.
func _fit(font: Font, texto: String, pedido: float, largura: float) -> int:
	var size := roundi(pedido)
	while size > 8 and font.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > largura:
		size -= 1
	return size

## Desenho simples do pátio dentro do cartão: o quadrado do muro com as brechas vermelhas.
func _draw_thumb(r: Rect2, s: float, on: bool, id: String) -> void:
	var side := THUMB * s
	var box := Rect2(r.get_center().x - side * 0.5, r.end.y - side - 18.0 * s, side, side)
	draw_rect(box, Color(0, 0, 0, 0.5))
	draw_rect(box, Color(1, 1, 1, 0.45 if on else 0.18), false, 1.0 * s)
	var k := box.size.x / (ArenaLayout.HALF_SIZE * 2.0)
	var gates: Array = MapMercado.BRECHAS if id == "mercado" else MapBase.BRECHAS
	for g in gates:
		var onde: float = g["onde"]
		var meia: float = float(g["largura"]) * 0.5
		var p1: Vector2
		var p2: Vector2
		var half := ArenaLayout.HALF_SIZE
		match g["lado"]:
			"norte":
				p1 = Vector2(onde - meia, -half)
				p2 = Vector2(onde + meia, -half)
			"sul":
				p1 = Vector2(onde - meia, half)
				p2 = Vector2(onde + meia, half)
			"oeste":
				p1 = Vector2(-half, onde - meia)
				p2 = Vector2(-half, onde + meia)
			_:
				p1 = Vector2(half, onde - meia)
				p2 = Vector2(half, onde + meia)
		var c := box.get_center()
		draw_line(c + p1 * k, c + p2 * k, Color(1.0, 0.22, 0.16, 0.95 if on else 0.5), 2.0 * s)
