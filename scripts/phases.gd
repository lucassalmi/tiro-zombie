class_name Phases
extends RefCounted
## Tabela das 7 fases da campanha. É o lugar para ajustar quantidade e força.
## goal: infectados da fase · start: quantos saem no começo (par, como o goal, para o +2 fechar)
## runner: chance de corredor · run_bonus / walk_bonus: somam na velocidade · alive: máximo de vivos

const TABLE: Array[Dictionary] = [
	{"goal": 50, "start": 2, "runner": 0.0, "run_bonus": 0.0, "walk_bonus": 0.0, "hp": 100.0, "alive": 40},
	{"goal": 70, "start": 4, "runner": 0.3, "run_bonus": 0.1, "walk_bonus": 0.1, "hp": 110.0, "alive": 50},
	{"goal": 100, "start": 4, "runner": 0.4, "run_bonus": 0.2, "walk_bonus": 0.15, "hp": 120.0, "alive": 60},
	{"goal": 120, "start": 6, "runner": 0.5, "run_bonus": 0.3, "walk_bonus": 0.25, "hp": 130.0, "alive": 70},
	{"goal": 170, "start": 8, "runner": 0.6, "run_bonus": 0.4, "walk_bonus": 0.3, "hp": 140.0, "alive": 80},
	{"goal": 200, "start": 10, "runner": 0.7, "run_bonus": 0.5, "walk_bonus": 0.4, "hp": 150.0, "alive": 90},
	{"goal": 250, "start": 12, "runner": 0.8, "run_bonus": 0.6, "walk_bonus": 0.5, "hp": 160.0, "alive": 90},
]

static func count() -> int:
	return TABLE.size()

## Linha da fase n (1 a 7).
static func get_phase(n: int) -> Dictionary:
	return TABLE[clampi(n, 1, count()) - 1]

static func total_goal() -> int:
	var total := 0
	for row in TABLE:
		total += row["goal"]
	return total
