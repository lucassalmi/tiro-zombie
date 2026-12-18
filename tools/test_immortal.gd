class_name TestImmortal
extends RefCounted
## SÓ PARA TESTES E FOTOS (não faz parte do jogo): deixa o soldado sem morrer dando a ele uma vida enorme, e devolve
## a vida de antes quando desliga. O modo imortal da tecla I foi tirado do jogo em 18/12 (pedido do Lucas).

const HUGE := 1.0e9
const SAVED := "test_immortal_saved"

static func set_on(p: Player, on: bool) -> void:
	var is_on := p.has_meta(SAVED)
	if on and not is_on:
		p.set_meta(SAVED, Vector2(p.health, p.max_health))
		p.max_health = HUGE
		p.health = HUGE
	elif not on and is_on:
		var before: Vector2 = p.get_meta(SAVED)
		p.remove_meta(SAVED)
		p.max_health = before.y
		p.health = before.x
