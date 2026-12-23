class_name Shop
extends RefCounted
## Regras da loja entre as fases: dinheiro, o que está à venda, comprar, equipar e melhorar.
## Só lógica: não toca som, não mexe em nó e não lê tecla. Os preços ficam na Weapons.TABLE.

const MIN_WAIT := 3.5 # depois do último infectado, antes de abrir (pedido do Lucas: dar tempo de ver o fim)
const WAIT_MARGIN := 0.5
const MAX_WAIT := Zombie.CRAWL_TIME + Zombie.CRAWL_SINK_TIME + WAIT_MARGIN # a metade rastejando some antes disso
const START_OWNED: Array[String] = ["rifle"]
const ICON_DIR := "res://assets/ui/guns/" # fotos feitas pelo tools/shop_icons.gd

const TITLE := "ARSENAL DO POSTO"
const MONEY_LABEL := "DINHEIRO"
const POWER_LABEL := "FORÇA"
const MAG_LABEL := "PENTE"
const NEW_TAG := "NOVO"
const NEXT_BUTTON := "PRÓXIMA FASE"
const MAX_LEVEL_TEXT := "NÍVEL MÁXIMO"
const NO_MONEY_TEXT := "SEM $ SUFICIENTES"
const SLOT_PRICE := 1000 # o segundo espaço de arma principal
const SLOT_PHASE := 3
const SLOT_OFFER := "LEVE MAIS UMA"
const SLOT_OFFER_LINE := "2 principais + a pistola"
const SLOT_EMPTY := "ESCOLHA UMA ARMA"
const SLOT_REPLACE := "TROCAR ESTA" # os dois cheios: é a do quadro escolhido que sai

var money := 0
var owned: Array[String] = START_OWNED.duplicate()
var extra_slot := false # comprou o segundo espaço
var slot := 0 # o espaço que as compras trocam

## Paga a fase vencida e diz quanto entrou.
func earn(finished_phase: int) -> int:
	var reward: int = Phases.get_phase(finished_phase)["reward"]
	money += reward
	return reward

## O dinheiro de quem chegou até a fase `phase` (teste pelo Jogar fase.bat).
static func dev_money(phase: int) -> int:
	var total := 0
	for n in range(1, phase):
		total += int(Phases.get_phase(n)["reward"])
	return total

static func for_sale(shop_phase: int) -> Array[String]:
	var out: Array[String] = []
	for id in Weapons.PRIMARIES:
		if int(Weapons.TABLE[id]["shop_phase"]) <= shop_phase:
			out.append(id)
	return out

static func is_new(id: String, shop_phase: int) -> bool:
	return Weapons.is_primary(id) and int(Weapons.TABLE[id]["shop_phase"]) == shop_phase

## "" (não está à venda), "equipped", "equip", "buy" ou "poor".
func card_state(id: String, shop_phase: int, equipped: String) -> String:
	if not for_sale(shop_phase).has(id):
		return ""
	if id == equipped:
		return "equipped"
	if owned.has(id):
		return "equip"
	return "buy" if money >= int(Weapons.TABLE[id]["price"]) else "poor"

func buy(id: String, shop_phase: int) -> bool:
	if card_state(id, shop_phase, "") != "buy":
		return false
	money -= int(Weapons.TABLE[id]["price"])
	owned.append(id)
	return true

## "" (antes da fase dele), "owned", "buy" ou "poor".
func slot_state(shop_phase: int) -> String:
	if shop_phase < SLOT_PHASE:
		return ""
	if extra_slot:
		return "owned"
	return "buy" if money >= SLOT_PRICE else "poor"

## Cobra o segundo espaço e já o escolhe.
func buy_slot(shop_phase: int) -> bool:
	if slot_state(shop_phase) != "buy":
		return false
	money -= SLOT_PRICE
	extra_slot = true
	slot = 1
	return true

## A melhoria depois do nível `level`; vazio no nível máximo.
static func _next_upgrade(level: int) -> Dictionary:
	if level >= Weapons.pistol_max_level():
		return {}
	return Weapons.TABLE["pistol"]["upgrades"][level]

## "max", "later" (ainda não chegou), "upgrade" ou "poor".
func pistol_state(level: int, shop_phase: int) -> String:
	var up := _next_upgrade(level)
	if up.is_empty():
		return "max"
	if int(up["shop_phase"]) > shop_phase:
		return "later"
	return "upgrade" if money >= int(up["price"]) else "poor"

## Cobra a próxima melhoria. Quem sobe o nível é o main, no Player.
func pay_pistol_upgrade(level: int, shop_phase: int) -> bool:
	if pistol_state(level, shop_phase) != "upgrade":
		return false
	money -= int(_next_upgrade(level)["price"])
	return true

static func ready_to_open(waited: float, crawlers: int) -> bool:
	return waited >= MIN_WAIT and (crawlers == 0 or waited >= MAX_WAIT)

static func icon_path(id: String) -> String:
	return ICON_DIR + id + ".png"

## "$14.500": ponto nos milhares.
static func money_text(v: int) -> String:
	var digits := str(v)
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return "$" + digits + out

static func phase_done_text(finished: int, reward: int) -> String:
	return "FASE %d CONCLUÍDA  +%s" % [finished, money_text(reward)]

## Sem dinheiro novo (loja aberta pelo Jogar fase.bat) mostra só a fase que vem.
static func subtitle(next_phase: int, reward: int) -> String:
	if reward == 0:
		return "PRÓXIMA: FASE %d" % next_phase
	return "FASE %d CONCLUÍDA · +%s · PRÓXIMA: FASE %d" % [next_phase - 1, money_text(reward), next_phase]

## `number` é o espaço (1 ou 2) da arma levada, depois de comprado o segundo; 0 = só há um.
static func card_button_text(state: String, id: String, number := 0) -> String:
	match state:
		"equipped":
			return slot_title(number - 1) if number > 0 else "EQUIPADA"
		"equip":
			return "EQUIPAR"
		"buy":
			return "COMPRAR " + money_text(Weapons.TABLE[id]["price"])
	return NO_MONEY_TEXT

static func slot_title(i: int) -> String:
	return "ARMA %d" % (i + 1)

## A tecla que escolhe a arma daquele espaço no jogo (a 1 é a pistola).
static func slot_key(i: int) -> String:
	return "TECLA %d" % (i + 2)

static func slot_button_text(state: String) -> String:
	return "COMPRAR " + money_text(SLOT_PRICE) if state == "buy" else NO_MONEY_TEXT

static func pistol_line(level: int) -> String:
	var dmg := roundi(Weapons.damage("pistol", level))
	if level <= 0:
		return "sempre com você · dano %d" % dmg
	return "sempre com você · nível %d · dano %d" % [level, dmg]

static func pistol_action_text(state: String, level: int) -> String:
	match state:
		"upgrade":
			return "MELHORAR " + money_text(_next_upgrade(level)["price"])
		"later":
			return "nível %d chega na loja da fase %d" % [level + 1, _next_upgrade(level)["shop_phase"]]
		"max":
			return MAX_LEVEL_TEXT
	return NO_MONEY_TEXT
