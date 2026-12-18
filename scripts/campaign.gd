class_name Campaign
extends RefCounted
## Andamento da campanha: fase atual, kills, quantos já foram chamados, loja, pausa entre fases, resgate e fim.
## Não tem cena; o main.gd liga os eventos ao mundo.

const BREAK_TIME := 6.0

var phase := 1
var phase_kills := 0
var called := 0 # quantos da fase já saíram (vivos + fila + mortos)
var done_phase := 0 # fase que acabou de fechar (0 = nenhuma); a fita a mostra completa
var state := "fight" # "fight" | "boss" | "shop" (espera e loja) | "break" | "rescue" | "ending" (cena final) | "won"
var break_t := 0.0
var time := 0.0
var rescue_left := 0.0 # segundos até o helicóptero pousar
var rescue_called := 0 # quantos infectados o resgate já chamou
var landed := false # o helicóptero já pousou

func start(n: int) -> void:
	phase = clampi(n, 1, Phases.count())
	phase_kills = 0
	called = 0
	done_phase = 0
	break_t = 0.0
	rescue_left = 0.0
	rescue_called = 0
	landed = false
	state = "fight"

func goal() -> int:
	return stats()["goal"]

func stats() -> Dictionary:
	return Phases.get_phase(phase)

func remaining() -> int:
	return maxi(0, goal() - phase_kills)

## Chama até n infectados do total da fase e devolve quantos vieram (0 quando o total já saiu e na luta com o boss).
func take(n: int) -> int:
	if state == "boss" or state == "ending" or state == "won":
		return 0
	if state == "rescue":
		var r := clampi(RescueRules.TOTAL - rescue_called, 0, n)
		rescue_called += r
		return r
	var k := clampi(goal() - called, 0, n)
	called += k
	return k

## Devolve "kill", "boss", "phase_done", "rescue", "rescue_kill" ou "" (mortes fora da luta não contam).
## No resgate, cada morte só chama mais infectados: a fita fica em 250/250.
func on_kill() -> String:
	if state == "rescue":
		return "rescue_kill"
	if state != "fight":
		return ""
	phase_kills += 1
	if phase_kills < goal():
		return "kill"
	if Phases.boss_of(phase) != "":
		state = "boss"
		return "boss"
	return _close_phase()

## O boss caiu: agora a fase fecha. Devolve "phase_done", "rescue" ou "" (fora da luta com ele).
func on_boss_killed() -> String:
	if state != "boss":
		return ""
	return _close_phase()

## Para o teste "3b" do Jogar fase.bat: a fase com a horda já vencida, direto no boss.
func skip_to_boss() -> void:
	if Phases.boss_of(phase) == "":
		return
	phase_kills = goal()
	called = goal()
	state = "boss"

## Para o "7r" do Jogar fase.bat: a última fase com a horda já vencida, direto no resgate.
func skip_to_rescue() -> void:
	if phase < Phases.count():
		return
	phase_kills = goal()
	called = goal()
	_close_phase()

func _close_phase() -> String:
	if phase >= Phases.count():
		done_phase = phase
		state = "rescue"
		rescue_left = RescueRules.TIME
		rescue_called = 0
		landed = false
		return "rescue"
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

func land() -> void:
	landed = true

## A cena final começa: o soldado já chegou na porta.
func start_ending() -> void:
	state = "ending"

func finish() -> void:
	state = "won"

## Devolve "fight" no instante em que a pausa acaba.
func tick(delta: float) -> String:
	if state == "won":
		return ""
	time += delta
	if state == "rescue":
		rescue_left = maxf(0.0, rescue_left - delta)
		return ""
	if state != "break":
		return ""
	break_t -= delta
	if break_t > 0.0:
		return ""
	break_t = 0.0
	state = "fight"
	done_phase = 0
	return "fight"
