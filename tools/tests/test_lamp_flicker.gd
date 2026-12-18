extends "res://tools/tests/test_base.gd"
## Testa a falha da lâmpada (LampFlicker), a mesma do poste da arena e do túnel: sem cena, só a conta do tempo.

const DT := 1.0 / 60.0
const GAP_MIN := 3.0
const GAP_MAX := 9.0
const BURST_MIN := 0.06
const BURST_MAX := 0.4
const LOW_MAX := 0.25
const SECONDS := 600.0

func _initialize() -> void:
	_test_run()
	_test_every_instance_is_its_own()
	finish()

func _test_run() -> void:
	var lamp := LampFlicker.new(GAP_MIN, GAP_MAX, BURST_MIN, BURST_MAX, LOW_MAX)
	var t := 0.0
	var first_failure := -1.0
	var bad_outside := 0
	var bad_inside := 0
	var burst := 0
	var shortest := 99.0
	var longest := 0.0
	var inside_value := -1.0
	var wobbly := 0
	while t < SECONDS:
		var f := lamp.step(DT)
		t += DT
		if f < 1.0:
			if first_failure < 0.0:
				first_failure = t
			burst += 1
			bad_inside += 0 if f >= 0.0 and f <= LOW_MAX else 1
			if burst > 1 and not is_equal_approx(f, inside_value):
				wobbly += 1 # o valor tem que ser o mesmo a falha toda
			inside_value = f
		else:
			if burst > 0:
				shortest = minf(shortest, burst * DT)
				longest = maxf(longest, burst * DT)
			burst = 0
			bad_outside += 0 if f == 1.0 else 1
	check(first_failure >= GAP_MIN - DT, "nenhuma falha antes de %.1f s (a primeira veio com %.2f s)" % [GAP_MIN, first_failure])
	check(lamp.failures >= 50 and lamp.failures <= 210, "umas 100 falhas em 600 s (%d)" % lamp.failures)
	check(bad_outside == 0, "fora das falhas a lâmpada está sempre em 1,0")
	check(bad_inside == 0, "durante a falha o valor fica de 0 a %.2f" % LOW_MAX)
	check(wobbly == 0, "o mesmo valor a falha toda (%d mudanças)" % wobbly)
	check(shortest >= BURST_MIN - DT and longest <= BURST_MAX + DT, "cada falha dura de %.2f a %.2f s (viu de %.2f a %.2f)" % [BURST_MIN, BURST_MAX, shortest, longest])

## Duas lâmpadas não dividem o relógio nem a sorte: cada uma conta o seu.
func _test_every_instance_is_its_own() -> void:
	var a := LampFlicker.new(GAP_MIN, GAP_MAX, BURST_MIN, BURST_MAX, LOW_MAX)
	var b := LampFlicker.new(GAP_MIN, GAP_MAX, BURST_MIN, BURST_MAX, LOW_MAX)
	for i in 1200:
		a.step(DT)
	check(b.failures == 0, "a outra lâmpada não anda junto (%d falhas)" % b.failures)
	check(a.failures > 0, "a primeira já falhou em 20 s (%d)" % a.failures)
