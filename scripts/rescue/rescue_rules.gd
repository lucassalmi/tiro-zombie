class_name RescueRules
extends RefCounted
## Os números e os textos do resgate (a corrida até o helicóptero depois dos 250 da fase 7). Sem cena.
## Só esta tabela guarda o tempo, a horda, a corrida, o vento e a chegada à porta.

const TIME := 60.0 # segundos até o helicóptero pousar
const TAPE_HOLD := 2.0 # a fita fica 250/250 por esse tempo
const START_CALL := 12 # infectados chamados no começo (como o começo da fase 7)
const PER_KILL := 2 # cada morte chama mais tantos
const TOTAL := 450 # no máximo tantos chamados no resgate todo (Lucas, 17/12)
const SPRINT := 6.0 # a corrida no resgate (m/s)
const MIN_GRENADES := 3

const START_MESSAGE := "RESGATE EM 60s"
const START_MESSAGE_TIME := 3.0
const RUN_TEXT := "CORRA PARA O HELICÓPTERO"
const LIGHTS_OFF_TIME := 2.0 # os postes apagam aos poucos

## Sorteia um canto de ArenaLayout.HELI_CORNERS entre os 3 que não são o mais perto do soldado.
static func pick_corner(rng: RandomNumberGenerator, soldier: Vector3) -> int:
	var nearest := 0
	var best := INF
	for i in ArenaLayout.HELI_CORNERS.size():
		var d := _flat_distance(ArenaLayout.HELI_CORNERS[i]["mast"], soldier)
		if d < best:
			best = d
			nearest = i
	var options: Array[int] = []
	for i in ArenaLayout.HELI_CORNERS.size():
		if i != nearest:
			options.append(i)
	return options[rng.randi_range(0, options.size() - 1)]

static func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## O texto da fita no resgate; "" quando a fita mostra a linha de sempre (250/250 nos 2 primeiros segundos, ou fora do resgate).
static func tape_text(camp: Campaign) -> String:
	if camp.state != "rescue":
		return ""
	if camp.landed:
		return RUN_TEXT
	if camp.rescue_left > TIME - TAPE_HOLD:
		return ""
	return "RESGATE · " + HudScreens.time_text(ceilf(camp.rescue_left))

## A frase da tela de morte no resgate.
static func death_text(left: float, landed: bool) -> String:
	if landed or left <= 0.0:
		return "RESGATE · NÃO CONSEGUIU CHEGAR ATÉ O HELICÓPTERO"
	var s := int(ceilf(left))
	if s == 1:
		return "RESGATE · FALTAVA 1s"
	return "RESGATE · FALTAVAM %ds" % s
