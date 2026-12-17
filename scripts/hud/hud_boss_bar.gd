class_name HudBossBar
extends RefCounted
## A barra de vida do boss, embaixo da fita e da faixa de mensagens.

const WIDTH := 0.6 # da largura da fita
const HEIGHT := 9.0
const TOP := 84.0 # abaixo do fim da fita (a faixa de mensagens fica em +62)

static func bar_rect(vs: Vector2) -> Rect2:
	var s := HudStyle.scale_for(vs)
	var tape := HudTape.tape_rect(vs)
	var w := tape.size.x * WIDTH
	return Rect2((vs.x - w) * 0.5, tape.end.y + TOP * s, w, HEIGHT * s)

static func fill(hp: float, max_hp: float) -> float:
	return clampf(hp / max_hp, 0.0, 1.0)

static func draw(hud: Hud) -> void:
	var fight: BossFight = hud.main.boss_fight
	if fight == null or not is_instance_valid(fight):
		return
	var alpha := fight.bar_alpha()
	if alpha <= 0.0:
		return
	var vs := hud.get_viewport_rect().size
	var s := HudStyle.scale_for(vs)
	var r := bar_rect(vs)
	var now := r.size.x * fight.health_ratio()
	var before := r.size.x * fight.lag_ratio
	hud.draw_rect(r.grow(2.0 * s), Color(HudStyle.INK, 0.6 * alpha))
	hud.draw_rect(Rect2(r.position, Vector2(now, r.size.y)), Color(HudStyle.RED, alpha))
	if before > now: # o pedaço que acabou de perder
		hud.draw_rect(Rect2(r.position + Vector2(now, 0), Vector2(before - now, r.size.y)), Color(HudStyle.CREAM, alpha))
	HudStyle.text(hud, HudStyle.label(), r.position + Vector2(0, -5.0 * s), fight.bar_name(), roundi(12.0 * s), Color(HudStyle.CREAM, alpha))
