extends "res://tools/tests/test_base.gd"
## Granadas na luta com os dois chefes: o soldado luta com exatamente 3, as que passam ficam guardadas e voltam
## quando o chefe morre (no máximo 6). A pega do chão no meio da luta vai para a mão até 3; com 3, vai para a guarda.
## Morrer não deixa sobra.
## Rodar com: --fixed-fps 60

const DT := 1.0 / 60.0
const MAIN := "res://scenes/main.tscn"
const TMP := "user://teste_granadas.txt" # nunca o recorde de verdade
const BACK := "SUAS GRANADAS VOLTARAM"
const STORED := "+1 GRANADA GUARDADA"

var main: Node
var p: Player

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	node_added.connect(_on_node_added)
	load("res://scripts/main.gd").set("intro_done", true)
	main = load(MAIN).instantiate()
	root.add_child(main)
	current_scene = main
	p = main.player
	await _frames(20)
	for n in [3, 6]:
		await _test_arrive_and_spend(n)
		await _test_pickup(n)
		await _test_in_the_air(n)
		await _test_fight_undone(n)
		await _test_shop_keeps_them(n)
		await _test_shortcuts(n)
	await _test_rei_with_extras()
	for n in [3, 6]:
		await _test_death_and_retry(n)
	DirAccess.remove_absolute(TMP)
	finish()

# ---------------- apoio ----------------

func _on_node_added(n: Node) -> void:
	if n.scene_file_path == MAIN:
		n.set("best_path", TMP)

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _until(cond: Callable, seconds: float) -> bool:
	for i in int(seconds / DT):
		if cond.call():
			return true
		await process_frame
	return false

func _revive() -> void:
	paused = false
	main.shop_open = false
	main._shop_wait = -1.0
	p.dead = false
	TestImmortal.set_on(p, true)
	p.health = p.max_health
	p.state = "aim"
	p.controls_locked = false
	p.global_position = Vector3.ZERO
	p.velocity = Vector3.ZERO
	main._cam_pos = Vector3.ZERO

func _message() -> String:
	return main.hud.logic.message if main.hud.logic.message_t > 0.0 else ""

## Começa a luta da fase n chegando com `have` granadas (sem esperar o chão estourar).
func _start(n: int, have: int) -> void:
	_revive()
	main.start_phase(n)
	main.campaign.skip_to_boss()
	main.pending = 0
	p.grenades = have
	main._start_boss()

## Espera o chefe sair do buraco e o deixa parado no jogo sem chamar nem cuspir.
func _arrive() -> Boss:
	await _until(func() -> bool: return main.boss_fight.boss != null, 4.0)
	var b: Boss = main.boss_fight.boss
	await _until(func() -> bool: return b.state != "rise", 8.0)
	if b is ReiDosEsporos:
		b.summon_cd = 9999.0
		b.spit_cd = 9999.0
		b._offscreen_summon_left = 9999.0
	return b

func _fight(n: int, have: int) -> Boss:
	_start(n, have)
	return await _arrive()

func _kill_boss(b: Boss) -> void:
	b.take_damage(99999.0, Vector3.FORWARD, b.global_position, 0.0)

## Gasta `n` granadas sem esperar o arremesso nem a explosão.
func _spend(n: int) -> void:
	p.grenades -= n

## Larga uma granada no pé do soldado e espera ele pegar.
func _pick_one() -> void:
	main.hud.clear_notice()
	main._drop("grenade", p.global_position)
	await _frames(3)

# ---------------- testes ----------------

func _test_arrive_and_spend(n: int) -> void:
	for have in [6, 4, 3, 1, 0]:
		for spent in [0, 2, 3]:
			var tag := "fase %d, chegou com %d, gastou %d" % [n, have, spent]
			var b := await _fight(n, have)
			check(p.grenades == 3, "%s: luta com exatamente 3 (%d)" % [tag, p.grenades])
			_spend(spent)
			var stored := maxi(0, have - 3)
			_kill_boss(b)
			check(p.grenades == 3 - spent + stored, "%s: fica com %d (%d)" % [tag, 3 - spent + stored, p.grenades])
			check(_message().contains(BACK) == (stored > 0), "%s: aviso só com guardadas (%s)" % [tag, _message()])
			if stored > 0: # sem atropelar o aviso do fim da luta
				var reward: int = main.shop_reward
				check(_message().begins_with(Shop.phase_done_text(n, reward)), "%s: o aviso da fase continua (%s)" % [tag, _message()])
			var after := p.grenades
			main.start_phase(n)
			check(p.grenades == after, "%s: trocar de fase não devolve em dobro (%d)" % [tag, p.grenades])

func _test_pickup(n: int) -> void:
	# com menos de 3 vai direto para a mão; a quarta vai para a guarda
	var b := await _fight(n, 4)
	_spend(2)
	for hand in [2, 3]:
		await _pick_one()
		check(p.grenades == hand, "fase %d: a pega na luta vai para a mão (%d)" % [n, p.grenades])
		check(_message() == "+1 GRANADA", "fase %d: aviso de sempre (%s)" % [n, _message()])
	await _pick_one()
	check(p.grenades == 3, "fase %d: na luta a mão nunca passa de 3 (%d)" % [n, p.grenades])
	check(_message() == STORED, "fase %d: aviso próprio (%s)" % [n, _message()])
	_kill_boss(b)
	check(p.grenades == 5, "fase %d: 3 na mão + 2 guardadas (%d)" % [n, p.grenades])
	# chegou com 0: só a pega do chão é guardada
	b = await _fight(n, 0)
	await _pick_one()
	check(p.grenades == 3, "fase %d: com 3 na mão a pega é guardada (%d)" % [n, p.grenades])
	_kill_boss(b)
	check(p.grenades == 4 and _message().contains(BACK), "fase %d: volta a pega do chão (%d, %s)" % [n, p.grenades, _message()])
	# sem espaço: 3 na mão e 3 guardadas
	b = await _fight(n, 6)
	await _pick_one()
	check(_message() == "GRANADAS CHEIAS", "fase %d: sem espaço não diz que guardou (%s)" % [n, _message()])
	_spend(3)
	_kill_boss(b)
	check(p.grenades == 3, "fase %d: sem espaço a guarda não passa de 6 no total (%d)" % [n, p.grenades])
	# depois da luta a pega volta a ir para a mão
	await _pick_one()
	check(p.grenades == 4, "fase %d: chefe morto, a pega vai para a mão (%d)" % [n, p.grenades])

func _test_in_the_air(n: int) -> void:
	# no ar quando o chão estoura
	_start(n, 5)
	await _until(func() -> bool: return main.boss_fight.ground != null, 3.0)
	p._release_grenade()
	var b := await _arrive()
	check(p.grenades == 3, "fase %d: granada no ar no estouro, luta com 3 (%d)" % [n, p.grenades])
	# no ar quando o chefe cai: é ela que mata
	await _frames(int(2.0 / DT))
	b.hp = 1.0
	p.grenades = 3
	p.aim_point = b.global_position
	main.auto_aim = b.global_position
	p._release_grenade()
	check(p.grenades == 2, "fase %d: jogou uma (%d)" % [n, p.grenades])
	main.spawn_grenade(b.global_position + Vector3(0, 0.5, 0), Vector3.ZERO)
	var killed := await _until(func() -> bool: return b.hp <= 0.0, 4.0)
	check(killed, "fase %d: a granada matou o chefe" % n)
	main.auto_aim = null
	var stored := 1 # chegou com 4 depois da que jogou antes do estouro
	check(p.grenades == 2 + stored, "fase %d: a do ar não volta (%d)" % [n, p.grenades])

func _test_fight_undone(n: int) -> void:
	await _fight(n, 6)
	_spend(1)
	main._end_boss_fight()
	check(p.grenades == 5, "fase %d: luta desfeita devolve as guardadas (%d)" % [n, p.grenades])
	main._end_boss_fight()
	check(p.grenades == 5, "fase %d: uma vez só (%d)" % [n, p.grenades])
	await _fight(n, 6)
	_start(n, 2) # começar outra luta desfaz a anterior antes
	check(p.grenades == 2, "fase %d: nada vaza para a luta seguinte (%d)" % [n, p.grenades])
	var b := await _arrive()
	_kill_boss(b)
	check(p.grenades == 3, "fase %d: sem sobra da luta anterior (%d)" % [n, p.grenades])

func _test_shop_keeps_them(n: int) -> void:
	var b := await _fight(n, 6)
	_spend(1)
	_kill_boss(b)
	var opened := await _until(func() -> bool: return main.shop_open, 12.0)
	check(opened, "fase %d: a loja abre depois do chefe" % n)
	check(p.grenades == 5 and Checkpoint._saved[n + 1]["grenades"] == 5, "fase %d: a loja guarda o número devolvido (%d)" % [n, p.grenades])
	main.close_shop()

func _test_shortcuts(n: int) -> void:
	for two in [false, true]:
		var tag := "%db%s" % [n, "2" if two else ""]
		_revive()
		p.grenades = 6
		main.start_boss_test(n, two)
		var b := await _arrive()
		check(p.grenades == 3, "%s: luta com 3 (%d)" % [tag, p.grenades])
		_kill_boss(b)
		check(p.grenades == 6, "%s: sem jogar nenhuma volta a 6 (%d)" % [tag, p.grenades])

func _test_rei_with_extras() -> void:
	var b := await _fight(6, 6)
	_spend(3)
	var extras: Array[Zombie] = []
	for i in 2:
		extras.append(main.spawn_extra(Vector3(12.0 - 24.0 * i, 0.0, 0.0)))
	_kill_boss(b)
	check(p.grenades == 3 and not main.boss_fight.is_over(), "Rei com extras vivos: voltam quando ele cai (%d)" % p.grenades)
	check(_message().begins_with("O REI DOS ESPOROS CAIU") and _message().contains(BACK), "e o aviso vai junto do CAIU (%s)" % _message())
	var remain := await _until(func() -> bool: return _message() == "RESTAM 2 INFECTADOS", 2.2)
	check(remain, "o RESTAM vem na hora de sempre (%s)" % _message())
	await _pick_one()
	check(p.grenades == 4, "com o Rei caído a pega vai para a mão (%d)" % p.grenades)
	for z in extras:
		z.take_damage(9999.0, Vector3.FORWARD, z.global_position, 0.0)
	check(main.boss_fight.is_over() and p.grenades == 4, "o último extra não devolve de novo (%d)" % p.grenades)

## Morre na luta, Enter: vale o que se tinha na loja, sem guardadas sobrando.
func _test_death_and_retry(n: int) -> void:
	_revive()
	main.start_phase(n)
	p.grenades = 5
	Checkpoint.save(Checkpoint.retry_phase(n), main)
	await _fight(n, 6)
	TestImmortal.set_on(p, false)
	p.take_damage(10000.0)
	await _frames(3)
	var old := main
	Input.action_press("restart")
	await _frames(2)
	Input.action_release("restart")
	for i in 60:
		if current_scene != null and current_scene != old:
			break
		await process_frame
	main = current_scene
	p = main.player
	await _frames(20)
	check(main != old and p.grenades == 5, "fase %d: recomeço com as da loja (%d)" % [n, p.grenades])
	var b := await _fight(n, 1)
	_kill_boss(b)
	check(p.grenades == 3, "fase %d: nada da partida anterior volta (%d)" % [n, p.grenades])
