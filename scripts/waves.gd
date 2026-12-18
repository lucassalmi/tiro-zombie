class_name Waves
extends RefCounted
## Ondas ("orlas") de infectados. Cada onda tem uma lista fixa de inimigos que nascem aos poucos;
## a onda só acaba quando todos nasceram E morreram. Entre uma onda e outra há uma pausa curta.
##
## A ordem pedida: 1) magrinhos, 2) muito cachorro, 3) um monstro grande, 4) os dois monstros grandes.
## Depois disso a lista continua e, no fim, volta para a onda ROUND_LOOP_FROM com mais inimigos.

enum State { PREPARING, SPAWNING, CLEARING, FINISHED }

## Pausa entre ondas, em segundos.
const BREAK_TIME := 7.0
## Pausa antes da primeira onda (dá tempo de ler o aviso).
const FIRST_BREAK_TIME := 4.0
## A partir da onda LOOP_FROM a lista se repete, com mais bicho a cada volta.
const LOOP_FROM := 5
## Quanto a quantidade cresce a cada volta completa da lista.
const LOOP_GROWTH := 0.35
## Teto de inimigos vivos ao mesmo tempo (o resto espera a vez de nascer).
const MAX_ALIVE := 34

## Uma linha por onda. "grupos" = [tipo, quantidade]; "intervalo" = segundos entre nascimentos;
## "dica" = frase que aparece no começo da onda (vazio = sem frase).
const ROUNDS: Array[Dictionary] = [
	{
		"nome": "OS MAGROS", "intervalo": 1.15, "dica": "ELES VÊM PELAS BRECHAS DO MURO",
		"grupos": [[Zombie.Kind.ZOMBIEGIRL, 7], [Zombie.Kind.ROMERO, 5]],
	},
	{
		"nome": "A MATILHA", "intervalo": 0.75, "dica": "AGACHE (CTRL) PARA ACERTAR OS CACHORROS",
		"grupos": [[Zombie.Kind.DOG, 14]],
	},
	{
		"nome": "O GRANDÃO", "intervalo": 1.0, "dica": "UM GRANDE NO MEIO DA HORDA",
		"grupos": [[Zombie.Kind.PARASITE, 1], [Zombie.Kind.ZOMBIEGIRL, 8], [Zombie.Kind.ROMERO, 6]],
	},
	{
		"nome": "OS DOIS GRANDES", "intervalo": 0.9, "dica": "OS DOIS TIPOS GRANDES DE UMA VEZ",
		"grupos": [[Zombie.Kind.PARASITE, 1], [Zombie.Kind.PUMPKINHULK, 1], [Zombie.Kind.ROMERO, 10]],
	},
	{
		"nome": "A HORDA", "intervalo": 0.6, "dica": "",
		"grupos": [[Zombie.Kind.ZOMBIEGIRL, 12], [Zombie.Kind.ROMERO, 12], [Zombie.Kind.DOG, 6]],
	},
	{
		"nome": "MATILHA E GRANDÃO", "intervalo": 0.6, "dica": "",
		"grupos": [[Zombie.Kind.DOG, 16], [Zombie.Kind.PUMPKINHULK, 1], [Zombie.Kind.ROMERO, 6]],
	},
	{
		"nome": "O CERCO", "intervalo": 0.5, "dica": "",
		"grupos": [[Zombie.Kind.PARASITE, 2], [Zombie.Kind.PUMPKINHULK, 2], [Zombie.Kind.ZOMBIEGIRL, 10], [Zombie.Kind.DOG, 8]],
	},
	{
		"nome": "QUARENTENA ROMPIDA", "intervalo": 0.45, "dica": "",
		"grupos": [[Zombie.Kind.ROMERO, 16], [Zombie.Kind.ZOMBIEGIRL, 16], [Zombie.Kind.DOG, 10], [Zombie.Kind.PUMPKINHULK, 2], [Zombie.Kind.PARASITE, 2]],
	},
]

var number := 0 ## número da onda que está rolando (1 = primeira); 0 = ainda não começou
var state: State = State.PREPARING
var break_left := FIRST_BREAK_TIME
var spawn_left := 0.0
var queue: Array[Zombie.Kind] = [] ## quem ainda falta nascer nesta onda
var total := 0 ## quantos inimigos esta onda tem no total
var killed := 0 ## quantos já morreram nesta onda

## Índice na lista ROUNDS e quantas voltas completas já deram.
static func round_index(n: int) -> int:
	if n <= ROUNDS.size():
		return n - 1
	var extra := n - ROUNDS.size() - 1
	var span := ROUNDS.size() - (LOOP_FROM - 1)
	return (LOOP_FROM - 1) + extra % span

static func loop_count(n: int) -> int:
	if n <= ROUNDS.size():
		return 0
	var extra := n - ROUNDS.size() - 1
	var span := ROUNDS.size() - (LOOP_FROM - 1)
	return 1 + extra / span

## Multiplicador de quantidade da onda n.
static func amount_scale(n: int) -> float:
	return 1.0 + LOOP_GROWTH * loop_count(n)

static func round_data(n: int) -> Dictionary:
	return ROUNDS[round_index(n)]

static func round_name(n: int) -> String:
	var d := round_data(n)
	var loops := loop_count(n)
	return d["nome"] if loops == 0 else "%s +%d" % [d["nome"], loops]

## Lista de inimigos da onda n, já embaralhada, mas com os grandes espalhados no meio.
static func build_queue(n: int) -> Array[Zombie.Kind]:
	var scale := amount_scale(n)
	var out: Array[Zombie.Kind] = []
	for g in round_data(n)["grupos"]:
		var kind: Zombie.Kind = g[0]
		var count := int(round(float(g[1]) * scale))
		for i in maxi(count, 1):
			out.append(kind)
	out.shuffle()
	return out

func _init() -> void:
	state = State.PREPARING
	break_left = FIRST_BREAK_TIME

## Quantos ainda faltam morrer nesta onda (os que não nasceram contam).
func remaining() -> int:
	return total - killed

func in_break() -> bool:
	return state == State.PREPARING

## Começa a próxima onda. Devolve o número dela.
func start_next() -> int:
	number += 1
	queue = build_queue(number)
	total = queue.size()
	killed = 0
	spawn_left = 0.0
	state = State.SPAWNING
	return number

## Marca uma morte; devolve true se a onda acabou agora.
func on_kill() -> bool:
	killed += 1
	if state == State.SPAWNING and queue.is_empty():
		state = State.CLEARING
	if state == State.CLEARING and killed >= total:
		state = State.PREPARING
		break_left = BREAK_TIME
		return true
	return false

## Avança o relógio. Devolve "comecar" quando a pausa termina, "nascer" quando é hora
## de um inimigo nascer, ou "" quando não há nada a fazer.
func tick(delta: float, alive: int) -> String:
	match state:
		State.PREPARING:
			break_left -= delta
			if break_left <= 0.0:
				return "comecar"
		State.SPAWNING:
			spawn_left -= delta
			if spawn_left <= 0.0 and not queue.is_empty() and alive < MAX_ALIVE:
				spawn_left = round_data(number)["intervalo"]
				return "nascer"
			if queue.is_empty():
				state = State.CLEARING
		_:
			pass
	return ""

## Tira o próximo da fila (só depois de tick() devolver "nascer").
func take() -> Zombie.Kind:
	return queue.pop_back()

## Rede de segurança: a onda acabou mas ninguém mais está vivo (um infectado sumiu,
## foi jogado para fora por granada ou ficou preso). Fecha a onda como se tivesse morrido.
## Devolve true se fechou agora.
func force_clear() -> bool:
	if state != State.CLEARING or killed >= total:
		return false
	killed = total
	state = State.PREPARING
	break_left = BREAK_TIME
	return true
