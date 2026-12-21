extends "res://tools/tests/test_base.gd"
## Testa a luz dos postes falhando quando um chefão (Parasite/Pumpkinhulk) chega perto,
## e voltando ao normal sozinha quando ele some.
## Rodar com: --fixed-fps 60

var main: Node

func _tick(n: int) -> void:
	for i in n:
		main.player.health = main.player.max_health
		await physics_frame

func _initialize() -> void:
	await process_frame
	main = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(main)
	for i in 10:
		await process_frame
	main.waves.break_left = 999.0 # sem ondas: o teste controla os infectados

	# --- as contas, sem cena ---
	var solo := BossLights.new()
	get_root().add_child(solo)
	check(solo.nervousness(Vector3.ZERO) == 0.0, "sem chefão a luz fica quieta")
	check(solo.factor(0, 0.0) == 1.0, "sem nervoso a luz fica na energia normal")
	solo._bosses = PackedVector3Array([Vector3(0, 0, 0)])
	check(solo.nervousness(Vector3(0, 0, BossLights.NEAR - 1.0)) == 1.0, "chefão colado: nervoso no máximo")
	check(solo.nervousness(Vector3(0, 0, BossLights.FAR + 1.0)) == 0.0, "chefão longe: nervoso zero")
	var meio := solo.nervousness(Vector3(0, 0, (BossLights.NEAR + BossLights.FAR) * 0.5))
	check(meio > 0.3 and meio < 0.7, "no meio do caminho o nervoso é parcial (%.2f)" % meio)
	var low := 2.0
	var high := 0.0
	for i in 400:
		solo._clock = float(i) * 0.016
		var f := solo.factor(0, 1.0)
		low = minf(low, f)
		high = maxf(high, f)
	check(low <= BossLights.LOW + 0.1, "a luz chega a quase apagar (mínimo %.2f)" % low)
	check(high > 0.9, "entre as falhas a luz volta a acender (máximo %.2f)" % high)
	check(high <= 1.1, "a luz não estoura acima do normal (%.2f)" % high)
	solo.queue_free()

	# --- na arena ---
	var lights: BossLights = main.arena.lighting.boss_lights
	check(lights != null and not lights._lights.is_empty(), "a arena tem postes sob o efeito")
	var post: OmniLight3D = lights._lights[0]
	var base: float = lights._base[0]
	check(base > 0.0, "a energia normal do poste foi guardada")
	await _tick(20)
	check(absf(post.light_energy - base) < 0.001, "sem chefão o poste fica na energia normal")

	# um Romero qualquer não mexe com a luz
	var romero := Zombie.new()
	romero.setup(main, main.player, 0.0, Zombie.Kind.ROMERO)
	romero.position = post.global_position
	main.zombies_node.add_child(romero)
	await _tick(30)
	check(absf(post.light_energy - base) < 0.001, "infectado comum não faz a luz piscar")
	romero.queue_free()

	# chefão colado no poste: a luz começa a falhar
	var boss := Zombie.new()
	boss.setup(main, main.player, 0.0, Zombie.Kind.PARASITE)
	boss.position = post.global_position + Vector3(1, 0, 1)
	main.zombies_node.add_child(boss)
	await _tick(20)
	var seen_low := false
	var seen_high := false
	for i in 240:
		await physics_frame
		main.player.health = main.player.max_health
		boss.global_position = post.global_position + Vector3(1, 0, 1) # fica parado junto do poste
		if post.light_energy < base * 0.5:
			seen_low = true
		if post.light_energy > base * 0.9:
			seen_high = true
	check(seen_low, "com o chefão perto a luz chega a apagar")
	check(seen_high, "com o chefão perto a luz também volta a acender (pisca)")

	# chefão some: a luz volta sozinha
	boss.queue_free()
	await _tick(40)
	check(absf(post.light_energy - base) < 0.001, "sem o chefão a luz volta ao normal")

	main.queue_free()
	await process_frame
	finish()
