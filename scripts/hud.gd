class_name Hud
extends Control
## HUD desenhado por código: placar, vida, stamina, arma/munição, mira.

var main: Node
var player: Player
var font: Font

var _hit_t := 0.0
var _hurt_t := 0.0
var logic := HudLogic.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	logic.start_match()

func flash_hit() -> void:
	_hit_t = 0.12

func flash_hurt() -> void:
	_hurt_t = 0.45

## Mostra de novo a lista de controles (usado quando a abertura termina).
func show_controls() -> void:
	logic.show_controls()

## O jogo avisa a cada zumbi morto (pulo do número, +N e esporos).
func on_kill() -> void:
	logic.on_kill()

func notify(t: String) -> void:
	logic.show_message(t)

func _process(delta: float) -> void:
	_hit_t = max(0.0, _hit_t - delta)
	_hurt_t = max(0.0, _hurt_t - delta)
	if get_tree().paused:
		queue_redraw()
		return
	logic.tick(delta)
	logic.update_weapon(player.weapon)
	logic.update_record(main.kills, main.best)
	logic.update_stamina(player.stamina, delta)
	queue_redraw()

func _text(pos: Vector2, t: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw_string(font, pos + Vector2(2, 2), t, align, width, size, Color(0, 0, 0, col.a * 0.6))
	draw_string(font, pos, t, align, width, size, col)

func _draw() -> void:
	if player == null:
		return
	var vs := get_viewport_rect().size
	var white := Color(0.92, 0.94, 0.96)
	var dim := Color(0.7, 0.75, 0.8, 0.8)

	# dano: vinheta vermelha
	var low: float = clamp(1.0 - player.health / 40.0, 0.0, 1.0) * 0.25
	var hurt_a: float = max(_hurt_t / 0.45 * 0.35, low)
	if hurt_a > 0.0:
		# vinheta suave: faixas finas com transparência caindo para o centro
		var steps := 14
		var th := 9.0
		for i in steps:
			var k := 1.0 - float(i) / steps
			var c := Color(0.7, 0.0, 0.0, hurt_a * k * k * 0.55)
			var o := i * th
			draw_rect(Rect2(o, o, vs.x - 2 * o, th), c)
			draw_rect(Rect2(o, vs.y - o - th, vs.x - 2 * o, th), c)
			draw_rect(Rect2(o, o + th, th, vs.y - 2 * o - 2 * th), c)
			draw_rect(Rect2(vs.x - o - th, o + th, th, vs.y - 2 * o - 2 * th), c)

	# topo: fita de quarentena, +N e faixa de mensagens
	HudTape.draw(self)

	# controles
	if logic.controls_t > 0.0:
		var a: float = clamp(logic.controls_t, 0.0, 1.0)
		var lines := ["WASD  mover", "MOUSE  mirar", "BOTÃO ESQ  atirar", "SHIFT  correr (arma pra cima, não atira)", "C / CTRL / ESPAÇO  deslizar (correndo)", "R  recarregar     1 / 2  pistola / M4", "G ou BOTÃO DIR  granada     ESC  pausa"]
		for i in lines.size():
			_text(Vector2(24, 110 + i * 22), lines[i], 16, Color(white.r, white.g, white.b, a * 0.9))

	# mira com anel de munição e arco de fôlego; vida e arma nos cantos
	HudAim.draw(self)
	HudCorners.draw(self)

	# telas
	if player.dead:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.55))
		_text(Vector2(0, vs.y * 0.5 - 40), "VOCÊ MORREU", 54, Color(0.9, 0.2, 0.2), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 10), "Zumbis mortos: %d     Recorde: %d" % [main.kills, main.best], 22, white, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 50), "ENTER para recomeçar", 18, dim, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	elif get_tree().paused:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, 0.5))
		_text(Vector2(0, vs.y * 0.5), "PAUSADO", 44, white, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, vs.y * 0.5 + 40), "ESC para voltar", 18, dim, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
