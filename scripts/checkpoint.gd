class_name Checkpoint
extends RefCounted
## Morreu na fase N: volta à loja antes da fase N-1, com o que se tinha ao chegar lá, e joga a N-1 inteira
## (na fase 1, recomeça do zero). Sobrevive ao reload_current_scene.

static var pending := 0 # fase para a qual voltar depois do reload (0 = partida nova)
static var _saved := {} # fase -> o que se tinha ao chegar à loja antes dela

static func retry_phase(died_in: int) -> int:
	return maxi(1, died_in - 1)

static func save(phase: int, main: Node) -> void:
	_saved[phase] = {
		"money": main.shop.money, "owned": main.shop.owned.duplicate(),
		"primaries": main.player.primaries.duplicate(), "primary": main.player.primary,
		"extra_slot": main.shop.extra_slot, "pistol_level": main.player.pistol_level,
		"grenades": main.player.grenades, "kills": main.kills, "time": main.campaign.time,
		"stock": main.shop.stock.duplicate(), "carried": main.shop.carried, "armor": main.player.armor,
	}

## Devolve o que se tinha na loja antes da fase; sem nada guardado (teste pelo Jogar fase.bat), não mexe.
static func restore(phase: int, main: Node) -> void:
	if not _saved.has(phase):
		return
	var had: Dictionary = _saved[phase]
	main.shop.money = had["money"]
	main.shop.owned.assign(had["owned"])
	main.player.pistol_level = had["pistol_level"]
	main.shop.extra_slot = had["extra_slot"]
	main.player.set_primaries(had["primaries"], had["primary"])
	main.player.grenades = had["grenades"]
	main.shop.stock = had["stock"].duplicate()
	main.shop.carried = had["carried"]
	main.player.armor = had["armor"]
	main.kills = had["kills"]
	main.campaign.time = had["time"]

static func forget() -> void:
	_saved.clear()
	pending = 0
