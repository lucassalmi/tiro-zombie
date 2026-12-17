class_name Campaign
extends RefCounted
## Andamento da campanha: fase atual, kills, quantos já foram chamados, loja, pausa entre fases e vitória.
## Não tem cena; o main.gd liga os eventos ao mundo.

const BREAK_TIME := 6.0

var phase := 1
var phase_kills := 0
var called := 0 # quantos da fase já saíram (vivos + fila + mortos)
var done_phase := 0 # fase que acabou de fechar (0 = nenhuma); a fita a mostra completa
var state := "fight" # "fight" | "shop" (espera e loja) | "break" | "won"
var break_t := 0.0
var time := 0.0

func start(n: int) -> void:
	phase = clampi(n, 1, Phases.count())
	phase_kills = 0
	called = 0
	done_phase = 0
	break_t = 0.0
	state = "fight"

func goal() -> int:
	return stats()["goal"]

func stats() -> Dictionary:
	return Phases.get_phase(phase)

func remaining() -> int:
	return maxi(0, goal() - phase_kills)

## Chama até n infectados do total da fase e devolve quantos vieram (0 quando o total já saiu).
func take(n: int) -> int:
	var k := clampi(goal() - called, 0, n)
	called += k
	return k

## Devolve "kill", "phase_done", "won" ou "" (mortes fora da luta não contam).
func on_kill() -> String:
	if state != "fight":
		return ""
	phase_kills += 1
	if phase_kills < goal():
		return "kill"
	if phase >= Phases.count():
		state = "won"
		return "won"
	done_phase = phase
	phase += 1
	phase_kills = 0
	called = 0
	enter_shop()
	return "phase_done"

func enter_shop() -> void:
	state = "shop"
	break_t = 0.0

## Fechada a loja, começa a contagem para a fase seguinte.
func leave_shop() -> void:
	if state != "shop":
		return
	state = "break"
	break_t = BREAK_TIME

## Devolve "fight" no instante em que a pausa acaba.
func tick(delta: float) -> String:
	if state == "won":
		return ""
	time += delta
	if state != "break":
		return ""
	break_t -= delta
	if break_t > 0.0:
		return ""
	break_t = 0.0
	state = "fight"
	done_phase = 0
	return "fight"
