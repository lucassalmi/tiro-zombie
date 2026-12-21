class_name Hud
extends Control
## HUD "quarentena", desenhado por código. Este arquivo guarda só o estado e a ordem do desenho;
## cada pedaço da tela fica em scripts/hud/ (fita, mira, cantos, telas) e a lógica em hud_logic.gd.

var main: Node
var player: Player

var _hit_t := 0.0
var _hurt_t := 0.0
var logic := HudLogic.new()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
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

func notify(t: String, col: Color = HudStyle.YELLOW, duration: float = HudLogic.MESSAGE_TIME) -> void:
	logic.show_message(t, col, duration)

## O jogo avisa quando uma onda começa (aviso grande no meio da tela).
func on_wave_start(nome: String, n: int) -> void:
	logic.on_wave_start(nome, n)

## O jogo avisa quando a onda acabou.
func on_wave_cleared(n: int) -> void:
	logic.on_wave_cleared(n)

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

func _draw() -> void:
	if player == null:
		return
	var vs := get_viewport_rect().size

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

	# mira com anel de munição e arco de fôlego; vida e arma nos cantos
	HudAim.draw(self)
	HudCorners.draw(self)

	if player.shoulder:
		HighwayRadar.draw(self)
	else:
		HudMinimap.draw(self)

	# telas: lista de teclas, pausa e morte
	HudScreens.draw(self)
