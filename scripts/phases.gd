class_name Phases
extends RefCounted
## Tabela das 7 fases da campanha. É o lugar para ajustar quantidade e força.
## goal: infectados da fase · start: quantos saem no começo (par, como o goal, para o +2 fechar)
## runner: chance de corredor · run_bonus / walk_bonus: somam na velocidade · alive: máximo de vivos
## reward: dinheiro ao passar da fase (a última não tem loja)
## boss: quem fecha a fase (sem a chave, fecha no último infectado)
## burster: chance de o infectado nascer estourador (no máximo Zombie.MAX_BURSTERS vivos)

const TABLE: Array[Dictionary] = [
	{"goal": 50, "burster": 0.0, "start": 2, "runner": 0.0, "run_bonus": 0.0, "walk_bonus": 0.0, "hp": 100.0, "alive": 40, "reward": 1000},
	{"goal": 70, "burster": 0.04, "start": 4, "runner": 0.3, "run_bonus": 0.1, "walk_bonus": 0.1, "hp": 110.0, "alive": 50, "reward": 2000},
	{"goal": 100, "burster": 0.05, "start": 4, "runner": 0.4, "run_bonus": 0.2, "walk_bonus": 0.15, "hp": 120.0, "alive": 60, "reward": 3000, "boss": "abominacao"},
	{"goal": 120, "burster": 0.06, "start": 6, "runner": 0.5, "run_bonus": 0.3, "walk_bonus": 0.25, "hp": 130.0, "alive": 70, "reward": 2000},
	{"goal": 170, "burster": 0.07, "start": 8, "runner": 0.6, "run_bonus": 0.4, "walk_bonus": 0.3, "hp": 140.0, "alive": 80, "reward": 2500},
	{"goal": 200, "burster": 0.08, "start": 10, "runner": 0.7, "run_bonus": 0.5, "walk_bonus": 0.4, "hp": 150.0, "alive": 90, "reward": 4000, "boss": "rei_dos_esporos"},
	{"goal": 250, "burster": 0.08, "start": 12, "runner": 0.8, "run_bonus": 0.6, "walk_bonus": 0.5, "hp": 160.0, "alive": 90, "reward": 0},
]

static func count() -> int:
	return TABLE.size()

## Linha da fase n (1 a 7).
static func get_phase(n: int) -> Dictionary:
	return TABLE[clampi(n, 1, count()) - 1]

## O boss que fecha a fase n ("" = fecha no último infectado).
static func boss_of(n: int) -> String:
	return TABLE[n - 1].get("boss", "") if n >= 1 and n <= count() else ""

static func total_reward() -> int:
	var total := 0
	for row in TABLE:
		total += row["reward"]
	return total

static func total_goal() -> int:
	var total := 0
	for row in TABLE:
		total += row["goal"]
	return total
